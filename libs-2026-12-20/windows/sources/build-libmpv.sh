#!/usr/bin/env bash
# Builds an LGPL libmpv for Windows x64 in an MSYS2 UCRT64 shell (see .github/workflows/windows.yml).
#
# Why: the libmpv-2.dll that ready-made Windows mpv builds ship is built with --enable-gpl, x264, x265 and
# rubberband, which would put the whole of SyncStream under the GPL. This script builds:
#   * FFmpeg without --enable-gpl / --enable-nonfree (licence: LGPL 2.1 or later; TLS through Windows SChannel),
#   * mpv with -Dgpl=false (LGPL 2.1 or later) and no GPL-only dependencies,
# both as separate DLLs that a user can swap for their own build, as the LGPL requires.
#
# Output: the install prefix _libmpv-build/prefix, with FFmpeg's and mpv's licences, source archives and build
# settings under prefix/share/syncstream. CI caches it; packaging/windows/bundle-libmpv.sh then collects the DLLs.
set -euo pipefail

FFMPEG_VERSION=${FFMPEG_VERSION:-9.1}
MPV_VERSION=${MPV_VERSION:-0.42.0}

root=$(pwd)
work=$root/_libmpv-build
prefix=$work/prefix
meta=$prefix/share/syncstream
mkdir -p "$work" "$prefix" "$meta/licenses" "$meta/sources"

# MSYS2's own ffmpeg package is a GPL build; make sure nothing pulled it in.
if pacman -Q "${MINGW_PACKAGE_PREFIX}-ffmpeg" >/dev/null 2>&1; then
  echo "MSYS2's GPL ffmpeg package is installed; remove it before building." >&2
  exit 1
fi

cd "$work"
[ -d ffmpeg ] || git clone --depth 1 --branch "n$FFMPEG_VERSION" https://github.com/FFmpeg/FFmpeg.git ffmpeg
[ -d mpv ] || git clone --depth 1 --branch "v$MPV_VERSION" https://github.com/mpv-player/mpv.git mpv

# Vulkan headers 1.4.370 (MSYS2, December 2026) dropped VK_KHR_PORTABILITY_SUBSET_EXTENSION_NAME, which FFmpeg 9.1
# still uses. Use the extension's name string instead, as FFmpeg's master branch does. The change is shipped as
# sources/ffmpeg-*.patch and is included in the FFmpeg source archive.
sed -i 's/{ VK_KHR_PORTABILITY_SUBSET_EXTENSION_NAME, /{ "VK_KHR_portability_subset",              /' ffmpeg/libavutil/hwcontext_vulkan.c
if grep -q 'VK_KHR_PORTABILITY_SUBSET_EXTENSION_NAME' ffmpeg/libavutil/hwcontext_vulkan.c; then echo 'Vulkan fix did not apply' >&2; exit 1; fi

# ---- FFmpeg (LGPL) -------------------------------------------------------------------------------------------
ffmpeg_flags=(
  --prefix="$prefix"
  --enable-shared --disable-static
  --disable-programs --disable-doc --disable-debug
  # No --enable-gpl, no --enable-version3, no --enable-nonfree: the result is LGPL 2.1 or later.
  --enable-libdav1d            # AV1 decoding (BSD)
  --enable-schannel            # https:// through Windows' own TLS, no extra library
  --enable-d3d11va --enable-dxva2
  --disable-sdl2
  --disable-encoders --disable-muxers --disable-devices
  --enable-encoder=png,mjpeg   # mpv's screenshots
  --enable-muxer=image2
)
mkdir -p ffmpeg/_build
( cd ffmpeg/_build && ../configure "${ffmpeg_flags[@]}" && make -j"$(nproc)" && make install )

# ---- mpv (-Dgpl=false) -----------------------------------------------------------------------------------------
export PKG_CONFIG_PATH="$prefix/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
mpv_flags=(
  --prefix="$prefix" --buildtype=release -Ddefault_library=shared
  -Dgpl=false -Dlibmpv=true -Dcplayer=false -Dtests=false
  # GPL libraries mpv would otherwise pick up if present:
  -Drubberband=disabled -Ddvdnav=disabled -Dcdda=disabled
  # Not needed by an embedded player:
  -Dlua=disabled -Djavascript=disabled -Dlibcurl=disabled -Dlibarchive=disabled -Dlibbluray=disabled -Duchardet=disabled
  -Dvapoursynth=disabled -Dsdl2-audio=disabled -Dsdl2-video=disabled -Dsdl2-gamepad=disabled -Dopenal=disabled
  -Dmanpage-build=disabled -Dhtml-build=disabled -Dpdf-build=disabled
  -Dd3d11=enabled -Dd3d-hwaccel=enabled
)
( cd mpv && meson setup _build "${mpv_flags[@]}" && meson compile -C _build && meson install -C _build )

# ---- Licences, sources and build settings of FFmpeg and mpv -----------------------------------------------------
cp ffmpeg/COPYING.LGPLv2.1 "$meta/licenses/FFmpeg-COPYING.LGPLv2.1.txt"
cp ffmpeg/LICENSE.md "$meta/licenses/FFmpeg-LICENSE.md"
cp mpv/LICENSE.LGPL "$meta/licenses/mpv-LICENSE.LGPL.txt"
cp mpv/Copyright "$meta/licenses/mpv-Copyright.txt"
# The archive holds the source as built, our changes included (git stash create makes a commit of the working tree).
ffmpeg_tree=$(git -C ffmpeg stash create)
git -C ffmpeg archive --format=tar.gz --prefix="ffmpeg-$FFMPEG_VERSION/" -o "$meta/sources/ffmpeg-$FFMPEG_VERSION.tar.gz" "${ffmpeg_tree:-HEAD}"
git -C ffmpeg diff > "$meta/sources/ffmpeg-$FFMPEG_VERSION-changes.patch"
git -C mpv archive --format=tar.gz --prefix="mpv-$MPV_VERSION/" -o "$meta/sources/mpv-$MPV_VERSION.tar.gz" HEAD
cp "$root/packaging/windows/build-libmpv.sh" "$meta/sources/"
{
  echo "FFmpeg $FFMPEG_VERSION  https://github.com/FFmpeg/FFmpeg/tree/n$FFMPEG_VERSION"
  echo "  configure ${ffmpeg_flags[*]}"
  echo
  echo "mpv $MPV_VERSION  https://github.com/mpv-player/mpv/tree/v$MPV_VERSION"
  echo "  meson setup ${mpv_flags[*]}"
} > "$meta/build-settings.txt"
echo "Built into $prefix"
