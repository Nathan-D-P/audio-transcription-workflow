# Audio Transcription Workflow

Transcribe audio files using **Groq Whisper API** (free) or Google Cloud Speech-to-Text.

## Prerequisites

- [ffmpeg](https://ffmpeg.org/) - install via `winget install Gyan.FFmpeg`
- [Groq API key](https://console.groq.com) (free) - or Google Cloud SDK for paid option

## Folder Structure

```
Transcription/
├── input/       # Drop audio files here (.m4a, .mp3, .wav, etc.)
├── converted/   # FLAC files after conversion
├── transcripts/ # Raw text transcripts
├── summaries/   # Team-ready summaries
└── archive/     # Completed original recordings
```

## Usage

### With Claude Code

Just say:
> "Transcribe the files in input folder"

Claude will handle the entire workflow automatically.

### Manual Steps (Groq - FREE)

1. **Get your Groq API key** at https://console.groq.com (free)

2. **Convert audio to FLAC**
   ```bash
   ffmpeg -i input.m4a -ar 16000 -ac 1 output.flac
   ```

3. **Transcribe with Groq**
   ```bash
   curl -X POST "https://api.groq.com/openai/v1/audio/transcriptions" \
     -H "Authorization: Bearer YOUR_GROQ_API_KEY" \
     -F "file=@output.flac" \
     -F "model=whisper-large-v3-turbo" \
     -F "response_format=text"
   ```

### Alternative: Google Cloud (Paid)

See [GOOGLE_CLOUD.md](GOOGLE_CLOUD.md) for the paid Google Cloud Speech-to-Text workflow.

## Supported Audio Formats

- Samsung Voice Recorder (.m4a)
- iPhone Voice Memos (.m4a)
- MP3, WAV, OGG, FLAC, AAC

## Cost Comparison

| Service | Cost | Limit |
|---------|------|-------|
| **Groq** | FREE | ~4 hours/day |
| Google Cloud | $0.024/min | Pay as you go |

## Setup

1. Clone this repo
2. Copy the `Transcription/` folder to your working directory
3. Get a free Groq API key at https://console.groq.com
4. Set your API key:
   ```bash
   export GROQ_API_KEY="your_key_here"
   ```

## License

MIT
