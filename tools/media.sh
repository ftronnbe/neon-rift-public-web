#!/bin/zsh
# The site's films, from the raw recordings of tools/capture.sh (raw/*.avi, not tracked).   tools/media.sh [hero] [preview]
# Every film comes twice: HEVC (*.hevc.mp4, what Safari picks, about half the size) and H.264 for everything else, plus a WebP still.
set -euo pipefail
cd ${0:A:h}/..
V=assets/video; mkdir -p $V
enc() {   # enc IN OUT_BASE crf264 crf265 [audio flags...]
  local in=$1 out=$2 c4=$3 c5=$4; shift 4
  ffmpeg -y -loglevel error -i $in -c:v libx264 -pix_fmt yuv420p -preset slow -crf $c4 -movflags +faststart "$@" $out.mp4
  ffmpeg -y -loglevel error -i $in -c:v libx265 -tag:v hvc1 -pix_fmt yuv420p -preset slow -crf $c5 -movflags +faststart "$@" $out.hevc.mp4
}
# A seamless loop: the last second fades into the first. loop IN START SECONDS FILTER OUT.mkv
loop() {
  local n=$(( $3 - 1 ))
  ffmpeg -y -loglevel error -ss $2 -t $(( $3 + 1 )) -i $1 -an -filter_complex \
    "[0:v]$4,fps=30,split[a][b];[a]trim=start=1:end=$(( $3 + 1 )),setpts=PTS-STARTPTS[m];[b]trim=start=0:end=1,setpts=PTS-STARTPTS[h];[m][h]xfade=transition=fade:duration=1:offset=${n}[v]" \
    -map "[v]" -c:v ffv1 $5
}
if [[ $# == 0 || " $* " == *" hero "* ]]; then
  # the title screen's own scene (--film). Wide: the middle of a 3072x1318 recording; tall: a 1532x1800 recording, whole.
  loop raw/hero_wide.avi 5 16 "crop=1920:824:576:230" raw/hero_wide.mkv
  loop raw/hero_tall.avi 5 16 "scale=720:846:flags=lanczos" raw/hero_tall.mkv
  enc raw/hero_wide.mkv $V/film-wide 27 30 -an
  enc raw/hero_tall.mkv $V/film-tall 26 29 -an
  for k in wide tall; do
    ffmpeg -y -loglevel error -i raw/hero_$k.mkv -frames:v 1 raw/hero_$k.png
    cwebp -quiet -q 80 raw/hero_$k.png -o $V/film-$k.webp
  done
  cp raw/hero_wide.png raw/og_frame.png
fi
if [[ $# == 0 || " $* " == *" preview "* ]]; then
  # the gameplay in the phone: three cuts with short fades, 600 px wide, with the game's sound. The cut list is in raw/preview.txt:
  # one line per cut, "file start seconds [w:h:x:y]": the last is a part of the picture to show instead of all of it.
  i=0; ins=(); vf=""; af=""; last=""; off=0
  while read -r f s d crop; do
    ins+=(-ss $s -t $d -i raw/$f)
    vf+="[${i}:v]${crop:+crop=$crop,}scale=600:1300:flags=lanczos,fps=30,setsar=1[v${i}];"; af+="[${i}:a]aresample=48000[a${i}];"
    if [[ -z $last ]]; then last=v0; lasta=a0; off=$(( d - 0.5 ))
    else vf+="[${last}][v${i}]xfade=transition=fade:duration=0.5:offset=${off}[x${i}];"; af+="[${lasta}][a${i}]acrossfade=d=0.5[y${i}];"; last=x${i}; lasta=y${i}; off=$(( off + d - 0.5 )); fi
    i=$(( i + 1 ))
  done < raw/preview.txt
  ffmpeg -y -loglevel error $ins -filter_complex "${vf}${af}[${last}]format=yuv420p[v];[${lasta}]afade=t=in:d=0.4,loudnorm=I=-19:TP=-3[a]" -map "[v]" -map "[a]" -c:v ffv1 -c:a pcm_s16le raw/preview.mkv
  enc raw/preview.mkv $V/preview 27 32 -c:a aac -b:a 80k
  ffmpeg -y -loglevel error -ss 1 -i raw/preview.mkv -frames:v 1 raw/preview.png
  cwebp -quiet -q 80 raw/preview.png -o $V/preview.webp
fi
ls -la $V
