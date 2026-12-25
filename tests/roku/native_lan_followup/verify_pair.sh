#!/usr/bin/env bash
set -euo pipefail
root="$1"
ffmpeg -version | sed -n '1p'
for name in original paired; do
  case "$name" in original) m="$root/tests/roku/native_lan/media";; paired) m="$PWD/media";; esac
  cmp "$m/video/index.m3u8" "$m/av/index.m3u8"
  for i in {00..03}; do
    for v in video av; do
      p="$m/$v/seg$i.ts"
      printf '%s %s %s bytes=' "$name" "$v" "$i"
      wc -c < "$p"
      ffprobe -v error -show_entries 'format=start_time,duration,bit_rate:program=program_id,pmt_pid,pcr_pid:stream=codec_name,profile,id,start_time,duration,time_base,r_frame_rate,width,height,level,sample_rate,channels' -of compact "$p"
      ffmpeg -v error -i "$p" -map 0:v:0 -c:v copy -f h264 - | sha256sum
    done
    if [[ "$name" = paired ]]; then
      cmp <(ffprobe -v error -select_streams v:0 -show_packets -show_entries packet=pts,dts,duration,size,flags -of compact "$m/video/seg$i.ts") <(ffprobe -v error -select_streams v:0 -show_packets -show_entries packet=pts,dts,duration,size,flags -of compact "$m/av/seg$i.ts")
      cmp <(ffmpeg -v error -i "$m/video/seg$i.ts" -map 0:v:0 -c:v copy -f h264 -) <(ffmpeg -v error -i "$m/av/seg$i.ts" -map 0:v:0 -c:v copy -f h264 -)
    fi
  done
  for v in video av; do
    ffmpeg -nostdin -v error -xerror -i "$m/$v/index.m3u8" -map 0:v -map '0:a?' -f null -
    echo "PASS decode $name $v"
  done
done
