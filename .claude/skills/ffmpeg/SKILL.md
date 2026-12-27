---
name: ffmpeg
description: Cut, join, resize, reframe, convert, compress, grade, subtitle and mix video or audio files with FFmpeg, and inspect them with ffprobe. Use for any direct edit of an existing media file (trim, concat, 9:16 crop, burn-in captions, loudness, GIF, thumbnails, extract audio) or a final export for YouTube, TikTok or Reels.
---

# FFmpeg

Source: https://github.com/FFmpeg/FFmpeg. If `ffmpeg -version` is missing or older than 8, run `bash scripts/setup-video-tools.sh ffmpeg` (on Windows: `powershell -ExecutionPolicy Bypass -File scripts/setup-video-tools.ps1 -Only ffmpeg`).

## Workflow

1. Inspect first: `ffprobe -v error -show_entries stream=codec_type,codec_name,width,height,r_frame_rate,pix_fmt:format=duration -of json in.mp4`
2. Write to a new file. Never overwrite the user's source.
3. Do all filtering in one pass where possible; every re-encode loses quality.
4. Verify: ffprobe the output (duration, size, audio present), then extract a frame and look at it.

## Recipes

```bash
# Frame-accurate trim (re-encodes). For a fast keyframe-only cut use: -c copy
ffmpeg -ss 00:00:05 -to 00:00:12 -i in.mp4 -c:v libx264 -crf 18 -c:a aac -b:a 192k out.mp4

# Join clips with the same codec, size and frame rate. list.txt lines: file 'a.mp4'
ffmpeg -f concat -safe 0 -i list.txt -c copy out.mp4

# Crossfade: offset = duration of the first clip - fade duration
ffmpeg -i a.mp4 -i b.mp4 -filter_complex "[0:v][1:v]xfade=transition=fade:duration=0.5:offset=4.5[v];[0:a][1:a]acrossfade=d=0.5[a]" -map "[v]" -map "[a]" out.mp4

# Landscape to 9:16, centre crop
ffmpeg -i in.mp4 -vf "crop=ih*9/16:ih,scale=1080:1920,setsar=1" -c:a copy out.mp4

# Landscape to 9:16, blurred background
ffmpeg -i in.mp4 -filter_complex "[0:v]split[a][b];[a]scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,gblur=sigma=30[bg];[b]scale=1080:-2[fg];[bg][fg]overlay=(W-w)/2:(H-h)/2" -c:a copy out.mp4

# Burn in subtitles
ffmpeg -i in.mp4 -vf "subtitles=in.srt:force_style='FontSize=18,Outline=2,MarginV=40'" -c:a copy out.mp4

# Music under a voice, ducked while the voice speaks
ffmpeg -i voice.mp4 -i music.mp3 -filter_complex "[0:a]asplit[v1][v2];[1:a]volume=0.4[m];[m][v1]sidechaincompress=threshold=0.03:ratio=8:release=400[d];[v2][d]amix=inputs=2:duration=first:normalize=0[a]" -map 0:v -map "[a]" -c:v copy out.mp4

# Loudness for social platforms
ffmpeg -i in.mp4 -af loudnorm=I=-14:TP=-1.5:LRA=11 -ar 48000 -c:v copy out.mp4

# 2x speed
ffmpeg -i in.mp4 -filter_complex "[0:v]setpts=PTS/2[v];[0:a]atempo=2[a]" -map "[v]" -map "[a]" out.mp4

# Audio for transcription; one still; find silences to cut
ffmpeg -i in.mp4 -vn -ac 1 -ar 16000 audio.wav
ffmpeg -ss 3 -i in.mp4 -frames:v 1 frame.png
ffmpeg -i in.mp4 -af silencedetect=noise=-35dB:d=0.6 -f null -
```

## Final export

`-c:v libx264 -crf 18 -preset slow -pix_fmt yuv420p -movflags +faststart -c:a aac -b:a 192k`

`yuv420p` and `faststart` are needed for playback on phones and the web. H.264 needs even dimensions (`scale=1080:-2`). If clips differ in size or frame rate, normalise each with `scale`, `fps`, `setsar=1` before joining.
