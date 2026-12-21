#!/usr/bin/env bash
# Collects the LGPL libmpv that packaging/windows/build-libmpv.sh built into a bundle, in an MSYS2 UCRT64 shell
# (see .github/workflows/windows.yml).
#
# Output (in $OUT, default ./libmpv-win-x64):
#   bin/            libmpv-2.dll, the FFmpeg DLLs and every DLL they need from MSYS2
#   licenses/       the licence file of every component in bin/
#   BUILD-INFO.txt  exact versions, build settings and MSYS2 packages
#   sources/        source archives of FFmpeg, mpv and every MSYS2 package in bin/ (for the LGPL "source offer")
set -euo pipefail

root=$(pwd)
OUT=${OUT:-$root/libmpv-win-x64}
prefix=$root/_libmpv-build/prefix
meta=$prefix/share/syncstream
rm -rf "$OUT"
mkdir -p "$OUT/bin" "$OUT/licenses" "$OUT/sources"

for f in "$prefix"/bin/*.dll; do cp "$f" "$OUT/bin/"; done   # libmpv-2.dll and the FFmpeg DLLs
cp "$meta"/licenses/* "$OUT/licenses/"
cp "$meta"/sources/* "$OUT/sources/"
cp "$root/packaging/windows/bundle-libmpv.sh" "$OUT/sources/"

# Every DLL libmpv-2.dll loads, directly or not, that comes from MSYS2.
mingw_bin=$(cygpath -u "$MINGW_PREFIX")/bin
declare -A seen
queue=("$OUT/bin/libmpv-2.dll")
while [ ${#queue[@]} -gt 0 ]; do
  dll=${queue[0]}; queue=("${queue[@]:1}")
  while read -r dep; do
    if [ -z "$dep" ] || [ -n "${seen[$dep]:-}" ]; then continue; fi
    seen[$dep]=1
    if [ -f "$mingw_bin/$dep" ]; then
      cp "$mingw_bin/$dep" "$OUT/bin/"
      queue+=("$mingw_bin/$dep")
    elif [ -f "$OUT/bin/$dep" ]; then
      queue+=("$OUT/bin/$dep")
    elif [ ! -f "/c/Windows/System32/$dep" ] && [[ "$dep" != api-ms-win-* ]] && [[ "$dep" != ext-ms-* ]]; then
      # MSYS2 moved on since the cached build (a library's version changed): rebuild by changing build-libmpv.sh.
      echo "$(basename "$dll") needs $dep, which is neither in MSYS2 nor in Windows" >&2
      exit 1
    fi
  done < <(objdump -p "$dll" | sed -n 's/^[[:space:]]*DLL Name: //p')
done

{
  echo "SyncStream libmpv for Windows x64 (LGPL build)"
  echo "Built: $(date -u +%Y-%m-%dT%H:%MZ)"
  echo
  cat "$meta/build-settings.txt"
  echo
  echo "Build scripts: packaging/windows/build-libmpv.sh and bundle-libmpv.sh (included in sources/)"
  echo
  echo "DLLs taken from MSYS2 (https://www.msys2.org) packages, unmodified:"
} > "$OUT/BUILD-INFO.txt"

declare -A pkgs
for dll in "$OUT"/bin/*.dll; do
  name=$(basename "$dll")
  [ -f "$mingw_bin/$name" ] || continue
  pkg=$(pacman -Qqo "$mingw_bin/$name")
  pkgs[$pkg]+="$name "
done
for pkg in $(printf '%s\n' "${!pkgs[@]}" | sort); do
  ver=$(pacman -Q "$pkg" | cut -d' ' -f2)
  base=$(sed -n '/^%BASE%$/{n;p;q}' "/var/lib/pacman/local/$pkg-$ver/desc" 2>/dev/null || true)
  [ -n "$base" ] || base=${pkg/${MINGW_PACKAGE_PREFIX}/mingw-w64}
  short=${pkg#"${MINGW_PACKAGE_PREFIX}"-}
  echo "  $pkg $ver: ${pkgs[$pkg]}" >> "$OUT/BUILD-INFO.txt"
  # Licence files the package installed
  mkdir -p "$OUT/licenses/$short"
  { pacman -Qlq "$pkg" | grep -i -E '/share/licenses/.+[^/]$|/share/doc/.*(copying|license|licence|notice)[^/]*$' || true; } | while read -r f; do
    if [ -f "$f" ]; then cp "$f" "$OUT/licenses/$short/"; fi
  done
  if [ -z "$(ls -A "$OUT/licenses/$short")" ] && [ "$short" = libass ]; then
    # MSYS2's libass package ships no licence file; take ISC COPYING from the same upstream release.
    curl -fsSL --retry 5 -o "$OUT/licenses/libass/COPYING" "https://raw.githubusercontent.com/libass/libass/${ver%-*}/COPYING" || true
  fi
  if [ -z "$(ls -A "$OUT/licenses/$short")" ]; then
    echo "    (no licence file in package $pkg)" >> "$OUT/BUILD-INFO.txt"
    rmdir "$OUT/licenses/$short"
  fi
  # Source package
  src="$base-$ver.src.tar.zst"
  if ! curl -fsSL --retry 5 -o "$OUT/sources/$src" "https://repo.msys2.org/mingw/sources/$src"; then
    echo "    (source $src not downloaded; get it from https://repo.msys2.org/mingw/sources/)" >> "$OUT/BUILD-INFO.txt"
    rm -f "$OUT/sources/$src"
  fi
done

cat "$OUT/BUILD-INFO.txt"
echo
ls -la "$OUT/bin"
du -sh "$OUT/bin" "$OUT/sources"
