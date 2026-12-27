---
name: yt-dlp
description: Download video, audio, subtitles, thumbnails or metadata from a URL (YouTube, TikTok, Instagram, Vimeo and many more) with yt-dlp, for use as editing material. Use when the user gives a link to footage or asks for a clip, the audio or the captions of an online video.
---

# yt-dlp

Source: https://github.com/yt-dlp/yt-dlp. If `yt-dlp` is missing, run `bash scripts/setup-video-tools.sh yt-dlp` (on Windows: `powershell -ExecutionPolicy Bypass -File scripts/setup-video-tools.ps1 -Only yt-dlp`). Sites change often: on an extraction error, first run `uv tool upgrade yt-dlp`.

```bash
yt-dlp -F URL                                   # list formats
# Up to 1080p, H.264 + AAC preferred, easy to edit
yt-dlp -f "bv*[height<=1080]+ba/b" -S "vcodec:h264,acodec:aac" --merge-output-format mp4 -o "downloads/%(title).80s [%(id)s].%(ext)s" URL
yt-dlp --download-sections "*00:01:00-00:01:30" --force-keyframes-at-cuts URL   # one section
yt-dlp -x --audio-format mp3 URL                # audio only
yt-dlp --skip-download --write-subs --write-auto-subs --sub-langs "id,en" --convert-subs srt URL
yt-dlp --skip-download --print "%(title)s | %(duration_string)s | %(license)s" URL
```

- Add `--no-playlist` when a link carries a playlist but one video is wanted.
- YouTube needs a JavaScript runtime: `--js-runtimes node` (the setup script puts this in the config).
- Download what the user owns, has permission for, or is licensed to reuse. If the rights to third-party footage are unclear, mention it before it goes into a published video. Do not bypass DRM.
- Do not ask for the user's cookies or passwords in chat.
- In a cloud session the site's host may be blocked by the network settings. YouTube also needs `*.googlevideo.com` for the video data itself, a wildcard that the user adds in the environment settings. Report that, and suggest the user allow it or supply the file.
