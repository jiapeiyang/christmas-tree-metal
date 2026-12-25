#!/bin/zsh
set -eu -o pipefail
cd "${0:A:h}"
./build.sh
./film 2160 0 1800 | ffmpeg -hide_banner -loglevel warning -nostdin -n -f rawvideo -pix_fmt bgra -s 2160x3840 -framerate 60 -i pipe:0 -an -vf 'scale=out_color_matrix=bt709:out_range=tv,format=yuv420p' -c:v hevc_videotoolbox -b:v 62M -maxrate 85M -g 120 -tag:v hvc1 -color_primaries bt709 -color_trc bt709 -colorspace bt709 -movflags +faststart '../今夜，星光为你而亮-4K60.mp4'
