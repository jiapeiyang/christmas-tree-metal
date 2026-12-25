#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
width=${2:-540}
./film "$width" "$1" "$(($1+1))" | ffmpeg -v error -y -f rawvideo -pix_fmt bgra -s "${width}x$((width*16/9))" -i - -frames:v 1 "../预览/$1.png"
