#!/bin/zsh
set -euo pipefail
cd "${0:A:h}/.."
master='今夜，星光为你而亮-4K60.mp4'
ffmpeg -hide_banner -loglevel error -nostdin -n -i "$master" -vf 'scale=1080:1920:flags=lanczos,format=yuv420p' -c:v libx264 -preset fast -crf 16 -maxrate 18M -bufsize 36M -g 120 -color_primaries bt709 -color_trc bt709 -colorspace bt709 -movflags +faststart -an '今夜，星光为你而亮-手机分享版.mp4'
ffmpeg -hide_banner -loglevel error -nostdin -n -ss 28.6 -i "$master" -frames:v 1 -q:v 1 -pix_fmt yuvj444p '圣诞封面.jpg'
