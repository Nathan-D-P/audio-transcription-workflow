# Audio Transcription Workflow

Automated audio transcription with AI summaries and Confluence integration.

## Features

- **Free transcription** via Groq Whisper API (~4 hours/day free)
- **AI-generated summaries** with key points, action items, and equipment lists
- **Confluence integration** - auto-publish summaries to your personal space
- **Batch processing** - process multiple audio files at once

## Prerequisites

Install via winget (Windows):
```bash
winget install Gyan.FFmpeg
winget install jqlang.jq
```

Get free API keys:
- [Groq API key](https://console.groq.com) - for transcription & AI summaries
- [Confluence API token](https://id.atlassian.com/manage-profile/security/api-tokens) - for publishing (optional)

## Folder Structure

```
Transcription/
├── input/           # Drop audio files here
├── converted/       # FLAC files (temporary)
├── transcripts/     # Raw transcripts
├── summaries/       # AI-generated summaries
├── archive/         # Processed originals
└── transcribe-all.sh  # Main script
```

## Quick Start

### Option 1: With Claude Code
```
> Transcribe the files in input folder
```

### Option 2: Run the script directly
```bash
cd Transcription
./transcribe-all.sh
```

## What it does

1. **Converts** audio to FLAC format
2. **Transcribes** using Groq Whisper (free)
3. **Generates AI summary** with:
   - Key points
   - Action items
   - Equipment/systems mentioned
4. **Publishes to Confluence** (if configured)
5. **Archives** original files

## Configuration

Set environment variables in `~/.bashrc`:

```bash
# Required
export GROQ_API_KEY="your_groq_key"

# Optional - for Confluence integration
export CONFLUENCE_DOMAIN="yourcompany.atlassian.net"
export CONFLUENCE_EMAIL="you@company.com"
export CONFLUENCE_TOKEN="your_api_token"
```

## Supported Audio Formats

- Samsung Voice Recorder (.m4a)
- iPhone Voice Memos (.m4a)
- MP3, WAV, OGG, FLAC, AAC

## Cost

| Service | Cost | Daily Limit |
|---------|------|-------------|
| **Groq Whisper** | FREE | ~4 hours |
| **Groq LLM (summaries)** | FREE | Generous |
| Google Cloud (backup) | $0.024/min | Unlimited |

## Example Output

### Summary (summaries/Coleman_summary.md)
```markdown
## Site Visit Summary - Coleman

**Date:** 2026-03-25

### Key Points
- Discussion of network setup at temporary plant
- New plant being built, replacing this one in 2-3 years
- Control room and electric room visited

### Action Items
- Visit control room to learn more about setup
- Follow up on sensor installation

### Equipment/Systems Discussed
- Ethernet cables, WiFi
- Cisco switches, fiber optic
- Gearbox sensors
```

## License

MIT
