# Audio Transcription Workflow

Transcribe audio files using Google Cloud Speech-to-Text with Claude Code.

## Prerequisites

- [Google Cloud SDK](https://cloud.google.com/sdk/docs/install) (`gcloud` CLI)
- [ffmpeg](https://ffmpeg.org/) - install via `winget install Gyan.FFmpeg`
- GCP project with Speech-to-Text API enabled
- GCS bucket for temporary storage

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

### Manual Steps

1. **Convert audio to FLAC**
   ```bash
   ffmpeg -i input.m4a -ar 16000 -ac 1 output.flac
   ```

2. **Upload to GCS**
   ```bash
   gcloud storage cp output.flac gs://YOUR_BUCKET/transcription/
   ```

3. **Start transcription**
   ```bash
   gcloud ml speech recognize-long-running \
     "gs://YOUR_BUCKET/transcription/output.flac" \
     --language-code=en-US \
     --encoding=FLAC \
     --sample-rate=16000 \
     --async
   ```
   Returns an operation ID.

4. **Wait for completion**
   ```bash
   gcloud ml speech operations wait OPERATION_ID
   ```

5. **Clean up GCS**
   ```bash
   gcloud storage rm "gs://YOUR_BUCKET/transcription/*"
   ```

## Supported Audio Formats

- Samsung Voice Recorder (.m4a)
- iPhone Voice Memos (.m4a)
- MP3, WAV, OGG, FLAC, AAC

## Cost

Google Cloud Speech-to-Text: ~$0.024 per minute (~$1.44 per hour)

## Setup

1. Clone this repo
2. Copy the `Transcription/` folder to your working directory
3. Configure your GCS bucket in the workflow
4. Enable Speech-to-Text API:
   ```bash
   gcloud services enable speech.googleapis.com
   ```

## License

MIT
