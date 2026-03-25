#!/bin/bash
# Audio Transcription Workflow with Confluence Integration
# Processes all audio files in input/, transcribes, summarizes, and publishes to Confluence

set -e

# Configuration
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
INPUT_DIR="$SCRIPT_DIR/input"
CONVERTED_DIR="$SCRIPT_DIR/converted"
TRANSCRIPTS_DIR="$SCRIPT_DIR/transcripts"
SUMMARIES_DIR="$SCRIPT_DIR/summaries"
ARCHIVE_DIR="$SCRIPT_DIR/archive"

# API Keys (set these in your ~/.bashrc or export before running)
GROQ_API_KEY="${GROQ_API_KEY:?Error: GROQ_API_KEY not set. Get one free at https://console.groq.com}"

# Optional Confluence settings
CONFLUENCE_DOMAIN="${CONFLUENCE_DOMAIN:-}"
CONFLUENCE_EMAIL="${CONFLUENCE_EMAIL:-}"
CONFLUENCE_TOKEN="${CONFLUENCE_TOKEN:-}"
CONFLUENCE_SPACE_KEY="${CONFLUENCE_SPACE_KEY:-}"

# Check for required tools
command -v ffmpeg >/dev/null 2>&1 || { echo "Error: ffmpeg not found. Install with: winget install Gyan.FFmpeg"; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "Error: jq not found. Install with: winget install jqlang.jq"; exit 1; }
command -v curl >/dev/null 2>&1 || { echo "Error: curl not found."; exit 1; }

# Find audio files
shopt -s nullglob
AUDIO_FILES=("$INPUT_DIR"/*.{m4a,mp3,wav,flac,ogg,aac,M4A,MP3,WAV})
shopt -u nullglob

if [ ${#AUDIO_FILES[@]} -eq 0 ]; then
    echo "No audio files found in $INPUT_DIR"
    exit 0
fi

echo "Found ${#AUDIO_FILES[@]} audio file(s) to process"
echo "---"

for AUDIO_FILE in "${AUDIO_FILES[@]}"; do
    BASENAME=$(basename "$AUDIO_FILE")
    FILENAME="${BASENAME%.*}"
    DATE=$(date +%Y-%m-%d)

    echo "Processing: $BASENAME"

    # Step 1: Convert to FLAC
    echo "  [1/5] Converting to FLAC..."
    FLAC_FILE="$CONVERTED_DIR/${FILENAME}.flac"
    ffmpeg -i "$AUDIO_FILE" -ar 16000 -ac 1 "$FLAC_FILE" -y 2>/dev/null

    # Step 2: Transcribe with Groq Whisper
    echo "  [2/5] Transcribing..."
    TRANSCRIPT=$(curl --ssl-no-revoke -s -X POST "https://api.groq.com/openai/v1/audio/transcriptions" \
      -H "Authorization: Bearer $GROQ_API_KEY" \
      -F "file=@$FLAC_FILE" \
      -F "model=whisper-large-v3-turbo" \
      -F "response_format=text")

    # Save transcript
    TRANSCRIPT_FILE="$TRANSCRIPTS_DIR/${FILENAME}_transcript.txt"
    echo "$TRANSCRIPT" > "$TRANSCRIPT_FILE"

    # Step 3: Generate AI Summary with Groq LLM
    echo "  [3/5] Generating summary..."
    SUMMARY_PROMPT="You are analyzing a transcript from a site visit recording. Create a structured summary with the following sections:

## Site Visit Summary - $FILENAME

**Date:** $DATE

### Key Points
- List the main topics discussed

### Action Items
- List any tasks or follow-ups mentioned

### Equipment/Systems Discussed
- List any equipment, systems, or technical items mentioned

### Notes
- Any other important observations

Here is the transcript:

$TRANSCRIPT"

    SUMMARY=$(curl --ssl-no-revoke -s -X POST "https://api.groq.com/openai/v1/chat/completions" \
      -H "Authorization: Bearer $GROQ_API_KEY" \
      -H "Content-Type: application/json" \
      -d "{
        \"model\": \"llama-3.3-70b-versatile\",
        \"messages\": [{\"role\": \"user\", \"content\": $(echo "$SUMMARY_PROMPT" | jq -Rs .)}],
        \"temperature\": 0.3,
        \"max_tokens\": 2000
      }" | jq -r '.choices[0].message.content // "Error generating summary"')

    # Save summary
    SUMMARY_FILE="$SUMMARIES_DIR/${FILENAME}_summary.md"
    echo "$SUMMARY" > "$SUMMARY_FILE"

    # Step 4: Publish to Confluence (if configured)
    if [ -n "$CONFLUENCE_DOMAIN" ] && [ -n "$CONFLUENCE_TOKEN" ] && [ -n "$CONFLUENCE_SPACE_KEY" ]; then
        echo "  [4/5] Publishing to Confluence..."

        # Convert markdown to Confluence storage format
        CONFLUENCE_BODY=$(echo "$SUMMARY" | sed 's/^## /\n<h2>/g; s/^### /\n<h3>/g; s/$/<\/p>/g' | sed 's/<\/p><\/p>/<\/p>/g')
        CONFLUENCE_BODY="$CONFLUENCE_BODY<hr/><h3>Full Transcript</h3><ac:structured-macro ac:name=\"expand\"><ac:parameter ac:name=\"title\">Click to expand transcript</ac:parameter><ac:rich-text-body><p>$(echo "$TRANSCRIPT" | sed 's/$/\<br\/\>/g')</p></ac:rich-text-body></ac:structured-macro>"

        CONFLUENCE_BODY_ESCAPED=$(echo "$CONFLUENCE_BODY" | jq -Rs .)
        PAGE_TITLE="Site Visit - $FILENAME - $DATE"

        curl --ssl-no-revoke -s -X POST \
          -u "$CONFLUENCE_EMAIL:$CONFLUENCE_TOKEN" \
          -H "Content-Type: application/json" \
          "https://$CONFLUENCE_DOMAIN/wiki/rest/api/content" \
          -d "{
            \"type\": \"page\",
            \"title\": \"$PAGE_TITLE\",
            \"space\": {\"key\": \"$CONFLUENCE_SPACE_KEY\"},
            \"body\": {
              \"storage\": {
                \"value\": $CONFLUENCE_BODY_ESCAPED,
                \"representation\": \"storage\"
              }
            }
          }" > /dev/null

        echo "  Published: https://$CONFLUENCE_DOMAIN/wiki/spaces/$CONFLUENCE_SPACE_KEY"
    else
        echo "  [4/5] Skipping Confluence (not configured)"
    fi

    # Step 5: Archive original
    echo "  [5/5] Archiving original..."
    mv "$AUDIO_FILE" "$ARCHIVE_DIR/"

    echo "  Done! Summary: $SUMMARY_FILE"
    echo "---"
done

echo "All files processed!"
