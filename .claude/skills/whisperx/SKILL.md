---
name: whisperx
description: Transcribe speech in a video or audio file to text with word-level timestamps using WhisperX, and make SRT, VTT or JSON captions. Use for subtitles, karaoke or word-by-word captions, finding where something is said, cutting by transcript, or labelling speakers.
---

# WhisperX

Source: https://github.com/m-bain/whisperX. If `whisperx` is missing, run `bash scripts/setup-video-tools.sh whisperx` (on Windows: `powershell -ExecutionPolicy Bypass -File scripts/setup-video-tools.ps1 -Only whisperx`).

```bash
# CPU (no GPU). Indonesian speech, all output formats
whisperx in.mp4 --language id --model small --device cpu --compute_type int8 --batch_size 4 --output_format all --output_dir transcripts

# NVIDIA GPU
whisperx in.mp4 --language id --model large-v3 --device cuda --compute_type float16 --output_dir transcripts
```

- Always pass `--language` when it is known; detection only uses the first 30 seconds.
- Models: `tiny`, `base`, `small`, `medium`, `large-v3`, `large-v3-turbo`. Larger is more accurate and slower; on CPU start with `small`.
- Word timings are in the JSON: `segments[].words[]` with `word`, `start`, `end`, `score`. Numbers and symbols may have no `start`/`end`: fill from the neighbouring words.
- Shorter captions: `--max_line_width 32 --max_line_count 2`. Karaoke underline: `--highlight_words True`.
- Speakers: `--diarize --hf_token "$HF_TOKEN"`. Needs a Hugging Face token whose owner accepted the terms of the pyannote model. Never write the token to a file.
- Proofread names and terms before burning captions in, then use the `ffmpeg` skill, or `remotion-captions` / `hyperframes` for animated captions.

## Network

The first run downloads model weights from huggingface.co (and, for some alignment languages, download.pytorch.org). In a restricted cloud environment, allow `huggingface.co`, `us.aws.cdn.hf.co` and `download.pytorch.org`, and set `HF_HUB_DISABLE_XET=1`; without it the download hangs on another host. If the hosts are blocked, say so; do not make up a transcript.

English alignment defaults to a model on a PyTorch host that may be blocked; use the same model from Hugging Face: `--align_model facebook/wav2vec2-base-960h`. Indonesian already uses Hugging Face. `PYANNOTE_METRICS_ENABLED=0` turns off pyannote telemetry.
