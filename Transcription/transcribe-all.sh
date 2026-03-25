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

# API Keys (set in ~/.bashrc or export before running)
GROQ_API_KEY="${GROQ_API_KEY:?Error: GROQ_API_KEY not set}"

# Optional Confluence settings
CONFLUENCE_DOMAIN="${CONFLUENCE_DOMAIN:-}"
CONFLUENCE_EMAIL="${CONFLUENCE_EMAIL:-}"
CONFLUENCE_TOKEN="${CONFLUENCE_TOKEN:-}"
CONFLUENCE_SPACE_KEY="${CONFLUENCE_SPACE_KEY:-}"

# Check for required tools
command -v ffmpeg >/dev/null 2>&1 || { echo "Error: ffmpeg not found. Install: winget install Gyan.FFmpeg"; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "Error: jq not found. Install: winget install jqlang.jq"; exit 1; }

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
    "ffmpeg" -i "$AUDIO_FILE" -ar 16000 -ac 1 "$FLAC_FILE" -y 2>/dev/null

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
    SUMMARY_PROMPT="Analyze this site visit transcript and create a summary. Output ONLY valid JSON with these exact keys (no markdown, no extra text):

{
  \"executive_summary\": \"2-3 sentence overview of the visit\",
  \"key_points\": [\"point 1\", \"point 2\"],
  \"action_items\": [\"action 1\", \"action 2\"],
  \"equipment\": [\"equipment 1\", \"equipment 2\"],
  \"notes\": [\"note 1\", \"note 2\"]
}

Transcript:
$TRANSCRIPT"

    SUMMARY_JSON=$(curl --ssl-no-revoke -s -X POST "https://api.groq.com/openai/v1/chat/completions" \
      -H "Authorization: Bearer $GROQ_API_KEY" \
      -H "Content-Type: application/json" \
      -d "{
        \"model\": \"llama-3.3-70b-versatile\",
        \"messages\": [{\"role\": \"user\", \"content\": $(echo "$SUMMARY_PROMPT" | "jq" -Rs .)}],
        \"temperature\": 0.2,
        \"max_tokens\": 2000
      }" | "jq" -r '.choices[0].message.content // "{}"')

    # Parse JSON summary
    EXEC_SUMMARY=$(echo "$SUMMARY_JSON" | "jq" -r '.executive_summary // "No summary available"')
    KEY_POINTS=$(echo "$SUMMARY_JSON" | "jq" -r '.key_points // [] | map("<li>" + . + "</li>") | join("")')
    ACTION_ITEMS=$(echo "$SUMMARY_JSON" | "jq" -r '.action_items // [] | map("<li>" + . + "</li>") | join("")')
    EQUIPMENT=$(echo "$SUMMARY_JSON" | "jq" -r '.equipment // [] | map("<li>" + . + "</li>") | join("")')
    NOTES=$(echo "$SUMMARY_JSON" | "jq" -r '.notes // [] | map("<li>" + . + "</li>") | join("")')

    # Save markdown summary
    SUMMARY_FILE="$SUMMARIES_DIR/${FILENAME}_summary.md"
    cat > "$SUMMARY_FILE" << SUMMARYEOF
# Site Visit Summary - $FILENAME

**Date:** $DATE

## Executive Summary
$EXEC_SUMMARY

## Key Points
$(echo "$SUMMARY_JSON" | "jq" -r '.key_points // [] | map("- " + .) | join("\n")')

## Action Items
$(echo "$SUMMARY_JSON" | "jq" -r '.action_items // [] | map("- [ ] " + .) | join("\n")')

## Equipment/Systems
$(echo "$SUMMARY_JSON" | "jq" -r '.equipment // [] | map("- " + .) | join("\n")')

## Notes
$(echo "$SUMMARY_JSON" | "jq" -r '.notes // [] | map("- " + .) | join("\n")')
SUMMARYEOF

    # Step 4: Publish to Confluence (if configured)
    if [ -n "$CONFLUENCE_DOMAIN" ] && [ -n "$CONFLUENCE_TOKEN" ] && [ -n "$CONFLUENCE_SPACE_KEY" ]; then
        echo "  [4/5] Publishing to Confluence..."

        AUTHOR="${CONFLUENCE_AUTHOR:-$(whoami)}"

        # Build proper Confluence HTML
        CONFLUENCE_BODY="<ac:layout><ac:layout-section ac:type=\"single\"><ac:layout-cell>
<p><strong>Site:</strong> $FILENAME &nbsp; | &nbsp; <strong>Date:</strong> $DATE &nbsp; | &nbsp; <strong>Author:</strong> $AUTHOR</p>
<hr/>
<h2>Executive Summary</h2>
<p>$EXEC_SUMMARY</p>
</ac:layout-cell></ac:layout-section>
<ac:layout-section ac:type=\"two_equal\"><ac:layout-cell>
<h3>Key Points</h3>
<ul>$KEY_POINTS</ul>
<h3>Equipment/Systems</h3>
<ul>$EQUIPMENT</ul>
</ac:layout-cell><ac:layout-cell>
<h3>Action Items</h3>
<ul>$ACTION_ITEMS</ul>
<h3>Notes</h3>
<ul>$NOTES</ul>
</ac:layout-cell></ac:layout-section>
<ac:layout-section ac:type=\"single\"><ac:layout-cell>
<hr/>
<ac:structured-macro ac:name=\"expand\"><ac:parameter ac:name=\"title\">Full Transcript</ac:parameter><ac:rich-text-body>
<p>$(echo "$TRANSCRIPT" | sed 's/$/\<br\/\>/g')</p>
</ac:rich-text-body></ac:structured-macro>
</ac:layout-cell></ac:layout-section></ac:layout>"

    # Escape for JSON
    CONFLUENCE_BODY_ESCAPED=$(echo "$CONFLUENCE_BODY" | "jq" -Rs .)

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

        echo "  Published to Confluence"
    else
        echo "  [4/5] Skipping Confluence (not configured)"
    fi

    # Step 5: Archive original
    echo "  [5/5] Archiving original..."
    mv "$AUDIO_FILE" "$ARCHIVE_DIR/"

    echo "  Done! Summary: $SUMMARY_FILE"
    echo "  Confluence: https://$CONFLUENCE_DOMAIN/wiki/spaces/$CONFLUENCE_SPACE_KEY"
    echo "---"
done

echo "All files processed!"
