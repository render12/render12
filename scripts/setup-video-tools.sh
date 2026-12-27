#!/usr/bin/env bash
# Installs or updates the video tools used by the skills in .claude/skills.
# For Ubuntu/Debian, as root (or with sudo). Safe to run again.
# Usage: bash scripts/setup-video-tools.sh [all|ffmpeg|whisperx|manim|yt-dlp|hyperframes ...]
set -euo pipefail

FFMPEG_TAG="${FFMPEG_TAG:-n9.1}"
SUDO=""; [ "$(id -u)" -eq 0 ] || SUDO="sudo"
apt_install() { $SUDO apt-get update -qq; DEBIAN_FRONTEND=noninteractive $SUDO apt-get install -y -qq --no-install-recommends "$@" >/dev/null; }
need_uv() { command -v uv >/dev/null || { echo "uv is required: https://docs.astral.sh/uv/" >&2; exit 1; }; }

install_ffmpeg() {
  if [ "$(/opt/ffmpeg/bin/ffmpeg -version 2>/dev/null | awk 'NR==1{print $3}')" != "$FFMPEG_TAG" ]; then
    apt_install git build-essential nasm pkg-config libx264-dev libx265-dev libvpx-dev libopus-dev \
      libmp3lame-dev libvorbis-dev libass-dev libfreetype-dev libfontconfig-dev libharfbuzz-dev \
      libfribidi-dev libsvtav1enc-dev libdav1d-dev libwebp-dev libvidstab-dev libzimg-dev \
      libsoxr-dev librubberband-dev libgnutls28-dev
    local dir; dir="$(mktemp -d)"
    git clone -q --depth 1 -b "$FFMPEG_TAG" https://github.com/FFmpeg/FFmpeg.git "$dir/ffmpeg"
    ( cd "$dir/ffmpeg"
      ./configure --prefix=/opt/ffmpeg --enable-gpl --enable-version3 --disable-doc --disable-debug \
        --disable-ffplay --enable-gnutls --enable-libx264 --enable-libx265 --enable-libvpx \
        --enable-libopus --enable-libmp3lame --enable-libvorbis --enable-libass --enable-libfreetype \
        --enable-libfontconfig --enable-libharfbuzz --enable-libfribidi --enable-libsvtav1 \
        --enable-libdav1d --enable-libwebp --enable-libvidstab --enable-libzimg --enable-libsoxr \
        --enable-librubberband >/dev/null
      make -j"$(nproc)" >/dev/null 2>&1
      $SUDO make install >/dev/null )
    rm -rf "$dir"
  fi
  # ~/.local/bin comes before the system ffmpeg on PATH; the system copy stays,
  # because WhisperX (torchcodec) loads its shared libraries.
  mkdir -p "$HOME/.local/bin"
  ln -sf /opt/ffmpeg/bin/ffmpeg /opt/ffmpeg/bin/ffprobe "$HOME/.local/bin/"
}

install_whisperx() {
  need_uv
  [ -x /usr/bin/ffmpeg ] || apt_install ffmpeg
  uv tool install -q --upgrade whisperx
  # Sentence splitter data. NLTK refuses to download it itself behind a proxy.
  local d="$HOME/nltk_data/tokenizers"
  if [ ! -d "$d/punkt_tab" ]; then
    mkdir -p "$d"
    curl -fsSL -o "$d/punkt_tab.zip" https://raw.githubusercontent.com/nltk/nltk_data/gh-pages/packages/tokenizers/punkt_tab.zip
    python3 -m zipfile -e "$d/punkt_tab.zip" "$d"
  fi
}

install_manim() {
  need_uv
  apt_install build-essential pkg-config python3-dev libcairo2-dev libpango1.0-dev \
    texlive-latex-extra texlive-science dvisvgm cm-super
  uv tool install -q --upgrade manim
}

install_yt_dlp() {
  need_uv
  uv tool install -q --upgrade "yt-dlp[default]"
  local conf="$HOME/.config/yt-dlp/config"
  mkdir -p "$(dirname "$conf")"
  grep -qs -- '--js-runtimes' "$conf" || echo '--js-runtimes node' >>"$conf"
}

install_hyperframes() { npm install -g --silent hyperframes@latest; }

[ $# -gt 0 ] || set -- all
for t in "$@"; do
  case "$t" in
    all) install_ffmpeg; install_whisperx; install_manim; install_yt_dlp; install_hyperframes ;;
    ffmpeg|whisperx|manim|hyperframes) "install_$t" ;;
    yt-dlp) install_yt_dlp ;;
    *) echo "Unknown tool: $t" >&2; exit 2 ;;
  esac
done
echo "Done."
