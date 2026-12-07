#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE"
command -v ffmpeg >/dev/null || { echo "install ffmpeg first (brew install ffmpeg / apt install ffmpeg)" >&2; exit 1; }
python3 -m venv .venv
.venv/bin/pip install -q -r requirements.txt
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64)  T=aarch64-apple-darwin ;;
  Darwin-x86_64) T=x86_64-apple-darwin ;;
  Linux-x86_64)  T=x86_64-unknown-linux-musl ;;
  Linux-aarch64) T=aarch64-unknown-linux-gnu ;;
  *) echo "unsupported platform; get deep-filter from github.com/Rikorose/DeepFilterNet/releases into bin/" >&2; exit 1 ;;
esac
mkdir -p bin models
curl -fsSL -o bin/deep-filter "https://github.com/Rikorose/DeepFilterNet/releases/download/v0.5.6/deep-filter-0.5.6-$T"
chmod +x bin/deep-filter
echo "ready. models download on first run into ./models"
