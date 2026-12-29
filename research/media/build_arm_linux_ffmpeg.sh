#!/bin/sh
set -eu
# Compilación mínima de laboratorios Linux; no produce un paquete de Roku.
[ "$#" -eq 5 ] || {
    echo "Usage: sh build_arm_linux_ffmpeg.sh TOOL_ROOT FFMPEG_SOURCE X264_SOURCE EMPTY_OUTPUT TARGET" >&2
    exit 2
}
r=$1; ffsource=$2; xsource=$3; b=$4; trip=$5
for path in "$r" "$ffsource" "$xsource" "$b"; do
    case "$path" in /*) ;; *) exit 2 ;; esac
done
case "$trip" in arm-linux-gnueabihf|aarch64-linux-gnu) ;; *) exit 2 ;; esac
[ -f "$ffsource/configure" ] && [ -f "$xsource/configure" ] || exit 2
mkdir "$b"
export LD_LIBRARY_PATH="$r/usr/lib/x86_64-linux-gnu"
export PATH="$r/usr/bin:$PATH"
cc="$r/usr/bin/$trip-gcc-14"
printf '#!/bin/sh\nexec "%s" --sysroot="%s" -B"%s" "$@"\n' "$cc" "$r" "$r/usr/$trip/bin/" >"$b/cc"
chmod u+x "$b/cc"
prefix="$b/install"
cp -R "$xsource" "$b/x264"
cd "$b/x264"
CC="$b/cc" ./configure --host="$trip" --cross-prefix="$r/usr/bin/$trip-" --prefix="$prefix" --disable-asm --disable-cli --enable-static >"$b/x264-config.log" 2>&1
make -j4 >"$b/x264-make.log" 2>&1
make install >"$b/x264-install.log" 2>&1
mkdir "$b/ffmpeg"
cd "$b/ffmpeg"
arch=arm; [ "$trip" != aarch64-linux-gnu ] || arch=aarch64
PKG_CONFIG_PATH= PKG_CONFIG_SYSROOT_DIR= PKG_CONFIG_LIBDIR="$prefix/lib/pkgconfig" "$ffsource/configure" --prefix="$prefix" --arch="$arch" --target-os=linux --enable-cross-compile --cross-prefix="$r/usr/bin/$trip-" --cc="$b/cc" --disable-everything --disable-autodetect --disable-network --disable-asm --disable-ffplay --disable-doc --disable-debug --enable-small --enable-gpl --enable-libx264 --enable-encoder=libx264 --enable-decoder=hevc,h264 --enable-demuxer=mov --enable-muxer=mp4 --enable-protocol=file --enable-parser=hevc,h264 --enable-filter=scale,format,trim,null,buffer,buffersink --pkg-config="$(command -v pkg-config)" --pkg-config-flags=--static >"$b/ffmpeg-config.log" 2>&1
make -j4 ffmpeg ffprobe >"$b/ffmpeg-make.log" 2>&1
readelf -h "$b/ffmpeg/ffmpeg" | grep 'Machine:'
q=qemu-arm; [ "$trip" != aarch64-linux-gnu ] || q=qemu-aarch64
"$r/usr/bin/$q" -L "$r/usr/$trip" "$b/ffmpeg/ffmpeg" -version | sed -n '1p'
"$r/usr/bin/$q" -L "$r/usr/$trip" "$b/ffmpeg/ffprobe" -version | sed -n '1p'
