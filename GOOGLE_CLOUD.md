# Google Cloud Speech-to-Text Workflow (Paid)

Alternative workflow using Google Cloud Speech-to-Text (~$0.024/min).

## Prerequisites

- [Google Cloud SDK](https://cloud.google.com/sdk/docs/install)
- GCP project with billing enabled
- GCS bucket for temporary storage

## Setup

```bash
# Enable Speech-to-Text API
gcloud services enable speech.googleapis.com

# Create a bucket (or use existing)
gcloud storage buckets create gs://YOUR_BUCKET_NAME
```

## Workflow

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

5. **Clean up**
   ```bash
   gcloud storage rm "gs://YOUR_BUCKET/transcription/*"
   ```

## Cost

~$0.024 per minute (~$1.44 per hour)
