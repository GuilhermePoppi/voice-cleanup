#!/usr/bin/env bash
# usage: clean.sh [--treat-only] FILE...
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
PY="$HERE/.venv/bin/python"
SEP="$HERE/.venv/bin/audio-separator"
DF="$HERE/bin/deep-filter"
MODELS="${MODELS_DIR:-$HERE/models}"
VOCALS_MODEL="model_bs_roformer_ep_368_sdr_12.9628.ckpt"
DENOISE_MODEL="denoise_mel_band_roformer_aufr33_sdr_27.9959.ckpt"

PRE="highpass=f=80,equalizer=f=250:t=q:w=1:g=-2,acompressor=threshold=-22dB:ratio=2.5:attack=15:release=150:makeup=2"
POST="alimiter=limit=0.8,loudnorm=I=-16:TP=-2:LRA=9"

[ -x "$PY" ] || { echo "run ./setup.sh first" >&2; exit 1; }

treat() {  # in out
  ffmpeg -v error -y -i "$1" -vn -ac 1 -af "$PRE" -ar 48000 "$W/pre.wav"
  "$PY" "$HERE/deess.py" "$W/pre.wav" "$W/ds.wav" --limit-db -16 --passes 2
  ffmpeg -v error -y -i "$W/ds.wav" -af "$POST" -ar 48000 "$2"
}

TREAT_ONLY=0
[ "${1:-}" = "--treat-only" ] && { TREAT_ONLY=1; shift; }
[ $# -gt 0 ] || { sed -n 2p "$0"; exit 1; }

for IN in "$@"; do
  DIR="$(dirname "$IN")"; BASE="$(basename "$IN")"; NAME="${BASE%.*}"
  W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
  if [ $TREAT_ONLY = 1 ]; then
    echo "[$NAME] treating voice"
    treat "$IN" "$DIR/${NAME}_treated.wav"
    rm -rf "$W"; continue
  fi
  OUT="$DIR/${NAME}_clean"; mkdir -p "$OUT"
  echo "[$NAME] 1/4 separating voice from music"
  ffmpeg -v error -y -i "$IN" -vn -ar 44100 -ac 2 "$W/in.wav"
  "$SEP" "$W/in.wav" -m "$VOCALS_MODEL" --model_file_dir "$MODELS" \
    --output_dir "$W" --single_stem Vocals --output_format WAV >/dev/null 2>&1
  mv "$W"/in_\(Vocals\)*.wav "$W/voice.wav"
  echo "[$NAME] 2/4 removing noise"
  "$SEP" "$W/voice.wav" -m "$DENOISE_MODEL" --model_file_dir "$MODELS" \
    --output_dir "$W" --output_format WAV >/dev/null 2>&1
  mv "$W"/voice_\(dry\)*.wav "$W/dry.wav"
  echo "[$NAME] 3/4 refining (DeepFilterNet)"
  ffmpeg -v error -y -i "$W/dry.wav" -ac 1 -ar 48000 "$W/d.wav"
  "$DF" -D -a 10 -o "$W/df" "$W/d.wav" >/dev/null 2>&1
  echo "[$NAME] 4/4 de-essing, compressing, loudness -16 LUFS"
  treat "$W/voice.wav" "$OUT/${NAME}_faithful.wav"
  treat "$W/df/d.wav" "$OUT/${NAME}_clean.wav"
  rm -rf "$W"
  echo "$OUT"
done
