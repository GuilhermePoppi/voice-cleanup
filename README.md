# voice-cleanup

One command to turn a phone-recorded voice track into broadcast-ready dialogue: pulls the voice out of background music, removes room noise, tames sibilance and lands at -16 LUFS.

Built for editors who get UGC, interviews and selfie videos recorded in noisy rooms and need clean dialogue fast, without a paid plugin.

<!-- before/after: add audio/before.mp4 and audio/after.mp4 -->

## Pipeline

```
input (video or audio)
  1. voice / music separation    BS-RoFormer (audio-separator)
  2. denoise                     Mel-Band RoFormer denoise
  3. refine                      DeepFilterNet 3
  4. treatment                   high-pass 80 Hz, -2 dB at 250 Hz, gentle compression,
                                 spectral de-esser (2 passes), limiter, loudnorm -16 LUFS / -2 dBTP
```

You get two versions so you can pick by ear:

- `NAME_faithful.wav`: separated voice + treatment. Most natural.
- `NAME_clean.wav`: full denoise chain. Cleanest, slightly more processed.

## Install

Needs Python 3.10+, `ffmpeg` and `curl`. macOS or Linux.

```bash
git clone https://github.com/GuilhermePoppi/voice-cleanup
cd voice-cleanup
./setup.sh
```

Models (~500 MB) download on the first run into `./models` (or set `MODELS_DIR`).

## Use

```bash
./clean.sh interview.mp4 take2.mov          # full pipeline, one folder per file
./clean.sh --treat-only already_clean.wav   # only EQ, de-ess, compression, loudness
```

The de-esser also works alone:

```bash
.venv/bin/python deess.py in.wav out.wav --limit-db -14 --passes 1
```

## Credits

[python-audio-separator](https://github.com/nomadkaraoke/python-audio-separator) · [DeepFilterNet](https://github.com/Rikorose/DeepFilterNet) · RoFormer models by their respective authors · [FFmpeg](https://ffmpeg.org)

## License

MIT
