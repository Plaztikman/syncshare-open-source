#!/usr/bin/env bash
# Builds an LGPL libmpv for Android (arm64-v8a and x86_64) on an Ubuntu GitHub runner
# (see .github/workflows/android.yml).
#
# Why: the libmpv-android AAR on Maven Central (dev.jdtech.mpv:libmpv) is built with FFmpeg --enable-gpl and
# mpv's gpl feature, which would put the whole of SyncStream under the GPL. We use the same build scripts at the
# same release, changed in two places:
#   * FFmpeg: no --enable-gpl. --enable-version3 stays because https:// uses mbedTLS (Apache 2.0), so FFmpeg is
#     "LGPL version 3 or later".
#   * mpv: -Dgpl=false, so mpv is LGPL 2.1 or later.
# Every library stays a separate .so file inside the APK, so a user can replace it, as the LGPL requires.
#
# Output (in $OUT, default ./libmpv-android-lgpl):
#   jni/<abi>/*.so    libmpv.so, the FFmpeg libraries and libc++_shared.so
#   licenses/         licence files of every component
#   BUILD-INFO.txt    versions and the exact changes made
#   sources/          source archives of every component (for the LGPL "source offer")
set -euo pipefail

LIBMPV_ANDROID_REF=${LIBMPV_ANDROID_REF:-v1.1.0}
ARCHS=(arm64 x86_64)

root=$(pwd)
OUT=${OUT:-$root/libmpv-android-lgpl}
work=$root/_libmpv-android
mkdir -p "$OUT/jni" "$OUT/licenses" "$OUT/sources"

[ -d "$work" ] || git clone --depth 1 --branch "$LIBMPV_ANDROID_REF" https://github.com/jarnedemeulemeester/libmpv-android.git "$work"
cd "$work/buildscripts"

# ---- Make the build LGPL -----------------------------------------------------------------------------------------
sed -i 's/--enable-{gpl,version3}/--enable-version3/' scripts/ffmpeg.sh
if grep -q -E 'enable-.*gpl|enable-nonfree' scripts/ffmpeg.sh; then echo "ffmpeg.sh still enables GPL code" >&2; exit 1; fi
grep -q -- '--enable-version3' scripts/ffmpeg.sh

sed -i 's/-Dlibmpv=true/-Dlibmpv=true -Dgpl=false/' scripts/mpv.sh
grep -q -- '-Dgpl=false' scripts/mpv.sh

# ---- Build fixes -------------------------------------------------------------------------------------------------
# Mbed TLS's Makefile only adds -fPIC for shared builds, but its static libraries are linked into libmpv.so (through
# curl), and lld refuses their non-PIC data references ("recompile with -fPIC"). Build them position-independent.
sed -i 's/^make -j\$cores no_test$/make -j$cores no_test CFLAGS="-O2 -fPIC"/' scripts/mbedtls.sh
grep -q -- 'CFLAGS="-O2 -fPIC"' scripts/mbedtls.sh

# ---- Build -------------------------------------------------------------------------------------------------------
mkdir -p sdk
[ -e sdk/android-sdk-linux ] || ln -s "$ANDROID_HOME" sdk/android-sdk-linux
IN_CI=1 ./download.sh
./patch.sh
for arch in "${ARCHS[@]}"; do
  ./build.sh --arch "$arch" mpv
done

. ./include/depinfo.sh
ndk=$(pwd)/sdk/android-sdk-linux/ndk/$v_ndk
for abi in arm64-v8a x86_64; do
  case $abi in arm64-v8a) triple=aarch64-linux-android ;; x86_64) triple=x86_64-linux-android ;; esac
  mkdir -p "$OUT/jni/$abi"
  for lib in libmpv libavcodec libavformat libavutil libavfilter libavdevice libswscale libswresample; do
    cp -L "prefix/$abi/lib/$lib.so" "$OUT/jni/$abi/"
  done
  cp "$(echo "$ndk"/toolchains/llvm/prebuilt/*/sysroot/usr/lib/$triple/libc++_shared.so)" "$OUT/jni/$abi/"
done

# ---- Licences, sources and build info ---------------------------------------------------------------------------
for dep in deps/*/; do
  name=$(basename "$dep")
  mkdir -p "$OUT/licenses/$name"
  find "$dep" -maxdepth 1 -type f \( -iname 'copying*' -o -iname 'license*' -o -iname 'licence*' -o -iname 'notice*' -o -iname 'copyright*' \) \
    -exec cp {} "$OUT/licenses/$name/" \;
  [ -d "$dep/LICENSES" ] && cp -r "$dep/LICENSES" "$OUT/licenses/$name/" || true
  tar --exclude=.git --exclude='_build*' -czf "$OUT/sources/$name.tar.gz" -C deps "$name"
done
mkdir -p "$OUT/licenses/libc++"
cp "$ndk"/toolchains/llvm/prebuilt/*/NOTICE "$OUT/licenses/libc++/" 2>/dev/null || cp "$ndk/NOTICE" "$OUT/licenses/libc++/" 2>/dev/null || true
git -C "$work" diff > "$OUT/sources/libmpv-android-lgpl.patch"
tar --exclude=.git --exclude=deps --exclude=prefix --exclude=sdk -czf "$OUT/sources/libmpv-android-buildscripts.tar.gz" -C "$work" buildscripts
cp "$root/packaging/android/build-libmpv.sh" "$OUT/sources/"

{
  echo "SyncStream libmpv for Android (LGPL build)"
  echo "Built: $(date -u +%Y-%m-%dT%H:%MZ)"
  echo
  echo "Build scripts: https://github.com/jarnedemeulemeester/libmpv-android/tree/$LIBMPV_ANDROID_REF/buildscripts"
  echo "Changes (sources/libmpv-android-lgpl.patch): FFmpeg without --enable-gpl; mpv with -Dgpl=false."
  echo "ABIs: arm64-v8a x86_64   NDK: $v_ndk"
  echo
  echo "Versions:"
  grep -E '^v_' include/depinfo.sh | sed 's/^v_/  /'
} > "$OUT/BUILD-INFO.txt"

echo
find "$OUT/jni" -type f -exec ls -la {} \;
du -sh "$OUT/jni" "$OUT/sources"
