# SyncStream open-source components

SyncStream (SyncStream Host and SyncStream Viewer for Windows, and SyncStream for Android) plays video with
**libmpv** (mpv) and **FFmpeg**. Both are licensed under the GNU Lesser General Public License (LGPL), and
SyncStream uses its own LGPL builds of them, without any GPL parts.

This page provides the complete corresponding source code of those libraries, and of every other open-source
library bundled with them, as the LGPL requires. SyncStream's own code is not open source and is not here.

## Downloads

Press the green **Code** button, then **Download ZIP**, to get everything at once. Or open a folder below and
download single files.

| Folder | What it contains |
| --- | --- |
| [`windows/`](windows) | Windows x64: FFmpeg 9.1 and mpv 0.42.0 source, the source packages of every MSYS2 library bundled with them, the build scripts (`sources/build-libmpv.sh`, `sources/bundle-libmpv.sh`), licence texts and [`BUILD-INFO.txt`](windows/BUILD-INFO.txt) (exact versions and build settings) |
| [`android/`](android) | Android (arm64-v8a, x86_64): source of FFmpeg, mpv and their dependencies, the libmpv-android build scripts with our patch, licence texts and [`BUILD-INFO.txt`](android/BUILD-INFO.txt) |

These match SyncStream **0.1.21** and earlier 0.1.x versions (libraries built on 6 December 2026). When a new
SyncStream version uses different library builds, they will be added here and these will stay available.

GitHub limits single files to 100 MB, so the GCC source package is split in two. Join the parts with
`copy /b mingw-w64-gcc-16.2.0-7.src.tar.zst.part0 + mingw-w64-gcc-16.2.0-7.src.tar.zst.part1 mingw-w64-gcc-16.2.0-7.src.tar.zst`
on Windows, or `cat mingw-w64-gcc-16.2.0-7.src.tar.zst.part* > mingw-w64-gcc-16.2.0-7.src.tar.zst` elsewhere.
The `.sha256` file next to them checks the result.

## Replacing the libraries

You may replace these libraries in SyncStream with your own builds:

- **Windows (zip):** the DLLs (`libmpv-2.dll`, `avcodec-*.dll` and so on) sit next to `SyncStream.exe`.
- **Windows (Microsoft Store):** put your `libmpv-2.dll` and its DLLs in `%LOCALAPPDATA%\SyncStream\libmpv`.
  SyncStream loads them from there instead of its own. The About screen shows which copy is in use.
- **Android:** the libraries are the `.so` files inside the APK.

## Licences

- FFmpeg: LGPL 2.1 or later (Windows), LGPL 3 or later (Android, because it uses mbedTLS)
- mpv: LGPL 2.1 or later (built with `-Dgpl=false`)
- Other libraries: see the `licenses/` folder inside each zip

Questions about this source code: open an issue on this repository.
