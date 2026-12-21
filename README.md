# SyncStream open-source components

SyncStream (SyncStream Host and SyncStream Viewer for Windows, and SyncStream for Android) plays video with
**libmpv** (mpv) and **FFmpeg**. Both are licensed under the GNU Lesser General Public License (LGPL), and
SyncStream uses its own LGPL builds of them, without any GPL parts.

This page provides the complete corresponding source code of those libraries, and of every other open-source
library bundled with them, as the LGPL requires. SyncStream's own code is not open source and is not here.

## Downloads

Each folder holds one set of library builds. To see which set your copy of SyncStream uses, open
`licenses/libmpv-BUILD-INFO.txt` next to `SyncStream.exe` (Windows) and compare its `Built:` date, or check the
About screen.

| Folder | Library builds | Used by |
| --- | --- | --- |
| [`libs-2026-12-20/`](libs-2026-12-20) | Windows: FFmpeg 9.1 (with a one-line build fix, `sources/ffmpeg-9.1-changes.patch`), mpv 0.42.0. Android: FFmpeg 9.0.2, mpv 0.42.0, Mbed TLS 3.6.7 (built with `-fPIC`) | SyncStream builds from 20 December 2026 on |
| [`libs-2026-12-06/`](libs-2026-12-06) | Windows: FFmpeg 9.1, mpv 0.42.0. Android: FFmpeg 9.0.2, mpv 0.42.0 | SyncStream 0.1.21 and earlier |

In each folder:

- `windows/`: FFmpeg and mpv source, the source packages of every MSYS2 library bundled with them, the build
  scripts (`sources/build-libmpv.sh`, `sources/bundle-libmpv.sh`), licence texts and `BUILD-INFO.txt` (exact
  versions and build settings).
- `android/`: source of FFmpeg, mpv and their dependencies, the libmpv-android build scripts with our patch
  (`sources/libmpv-android-lgpl.patch`), licence texts and `BUILD-INFO.txt`.

Press the green **Code** button, then **Download ZIP**, to get everything at once, or open a folder and download
single files. Older sets stay here for at least three years after the versions that used them stop being sold.

GitHub limits single files to 100 MB, so the GCC source package (`windows/sources`) is split in two. Join the parts with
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
