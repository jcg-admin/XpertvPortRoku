#!/bin/sh
set -eu
# Compilación mínima de laboratorios Linux; no produce un paquete de Roku.
[ "$#" -eq 5 ] || [ "$#" -eq 6 ] || {
    echo "Usage: sh build_arm_linux_ffmpeg.sh TOOL_ROOT FFMPEG_SOURCE X264_SOURCE EMPTY_OUTPUT TARGET [--static]" >&2
    exit 2
}
r=$1; ffsource=$2; xsource=$3; b=$4; trip=$5
mode=dynamic; jobs=4; static_result=NOT_RUN
if [ "$#" -eq 6 ]; then
    [ "$6" = --static ] || exit 2
    mode=static; jobs=2; static_result=PASS
fi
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
set --
if [ "$mode" = static ]; then set -- --disable-opencl; fi
CC="$b/cc" ./configure --host="$trip" --cross-prefix="$r/usr/bin/$trip-" --prefix="$prefix" --disable-asm --disable-cli --enable-static "$@" >"$b/x264-config.log" 2>&1
make -j"$jobs" >"$b/x264-make.log" 2>&1
make install >"$b/x264-install.log" 2>&1
mkdir "$b/ffmpeg"
cd "$b/ffmpeg"
arch=arm; [ "$trip" != aarch64-linux-gnu ] || arch=aarch64
set --
if [ "$mode" = static ]; then set -- --extra-ldflags=-static; fi
PKG_CONFIG_PATH= PKG_CONFIG_SYSROOT_DIR= PKG_CONFIG_LIBDIR="$prefix/lib/pkgconfig" "$ffsource/configure" --prefix="$prefix" --arch="$arch" --target-os=linux --enable-cross-compile --cross-prefix="$r/usr/bin/$trip-" --cc="$b/cc" --disable-everything --disable-autodetect --disable-network --disable-asm --disable-ffplay --disable-doc --disable-debug --enable-small --enable-gpl --enable-libx264 --enable-encoder=libx264 --enable-decoder=hevc,h264 --enable-demuxer=mov --enable-muxer=mp4 --enable-protocol=file --enable-parser=hevc,h264 --enable-filter=scale,format,trim,null,buffer,buffersink --pkg-config="$(command -v pkg-config)" --pkg-config-flags=--static "$@" >"$b/ffmpeg-config.log" 2>&1
make -j"$jobs" ffmpeg ffprobe >"$b/ffmpeg-make.log" 2>&1
# LC_ALL fija los rótulos de ELF para la comparación, sin ejecutar ldd.
export LC_ALL=C
case "$trip" in
    arm-linux-gnueabihf)
        q=qemu-arm; class=ELF32; machine=ARM; loader=/lib/ld-linux-armhf.so.3 ;;
    aarch64-linux-gnu)
        q=qemu-aarch64; class=ELF64; machine=AArch64; loader=/lib/ld-linux-aarch64.so.1 ;;
esac
for tool in ffmpeg ffprobe; do
    elf="$b/ffmpeg/$tool"
    header=$(readelf -hW "$elf")
    programs=$(readelf -lW "$elf")
    dynamic=$(readelf -dW "$elf")
    observed_class=$(printf '%s\n' "$header" | sed -n 's/^[[:space:]]*Class:[[:space:]]*//p')
    observed_machine=$(printf '%s\n' "$header" | sed -n 's/^[[:space:]]*Machine:[[:space:]]*//p')
    observed_loader=$(printf '%s\n' "$programs" | sed -n 's/^.*\[Requesting program interpreter: \(.*\)\].*$/\1/p')
    if [ "$observed_class" != "$class" ] || [ "$observed_machine" != "$machine" ] ||
       { [ "$class" = ELF32 ] && ! printf '%s\n' "$header" | grep -q 'Flags:.*Version5 EABI, hard-float ABI'; }; then
        printf 'Linux ELF ABI differs for %s (%s)\n' "$tool" "$trip" >&2
        exit 1
    fi
    if [ "$mode" = static ]; then
        if [ -n "$observed_loader" ] || printf '%s\n' "$programs" | grep -q '^[[:space:]]*INTERP[[:space:]]' ||
           printf '%s\n' "$dynamic" | grep -q '(NEEDED)'; then
            printf 'Linux static ELF has dynamic linkage for %s (%s)\n' "$tool" "$trip" >&2
            exit 1
        fi
        unset QEMU_LD_PREFIX
        elf_loader=none
        set -- "$r/usr/bin/$q" "$elf" -version
    else
        if [ "$observed_loader" != "$loader" ]; then
            printf 'Linux ELF ABI differs for %s (%s)\n' "$tool" "$trip" >&2
            exit 1
        fi
        elf_loader=$loader
        set -- "$r/usr/bin/$q" -L "$r/usr/$trip" "$elf" -version
    fi
    if ! version=$("$@"); then
        printf 'QEMU execution failed for %s (%s)\n' "$tool" "$trip" >&2
        exit 1
    fi
    first=$(printf '%s\n' "$version" | sed -n '1p')
    case "$first" in
        "$tool version "?*) ;;
        *) printf 'Missing QEMU version marker for %s\n' "$tool" >&2; exit 1 ;;
    esac
    bytes=$(wc -c < "$elf")
    checksum=$(sha256sum < "$elf")
    checksum=${checksum%% *}
    printf 'binary=%s target=%s bytes=%s sha256=%s class=%s machine=%s interpreter=%s\n' \
        "$tool" "$trip" "$bytes" "$checksum" "$class" "$machine" "$elf_loader"
    printf '%s\n' "$dynamic" | sed -n "s/^.*(NEEDED).*\\[\\([^]]*\\)\\].*$/binary=$tool needed=\\1/p"
    printf '%s\n' "$first"
done
printf 'scope=generic_linux_user_emulation full_static=%s hardware=NOT_RUN\n' "$static_result"
