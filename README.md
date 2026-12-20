# SyncShare open-source components

SyncShare (SyncShare Host and SyncShare Viewer for Windows, and SyncShare for Android) plays video with
**libmpv** (mpv) and **FFmpeg**. Both are licensed under the GNU Lesser General Public License (LGPL), and
SyncShare uses its own LGPL builds of them, without any GPL parts.

This page provides the complete corresponding source code of those libraries, and of every other open-source
library bundled with them, as the LGPL requires. SyncShare's own code is not open source and is not here.

## Downloads

Go to [Releases](../../releases) and download:

| File | What it contains |
| --- | --- |
| `SyncShare-windows-open-source.zip` | Windows x64: FFmpeg 9.1 and mpv 0.42.0 source, the source packages of every MSYS2 library bundled with them, the build scripts, licence texts and `BUILD-INFO.txt` (exact versions and build settings) |
| `SyncShare-android-open-source.zip` | Android (arm64-v8a, x86_64): source of FFmpeg, mpv and their dependencies, the libmpv-android build scripts with our patch, licence texts and `BUILD-INFO.txt` |

Each release is named after the SyncShare version(s) it applies to. Older releases stay available.

## Replacing the libraries

You may replace these libraries in SyncShare with your own builds:

- **Windows (zip):** the DLLs (`libmpv-2.dll`, `avcodec-*.dll` and so on) sit next to `SyncStream.exe`.
- **Windows (Microsoft Store):** put your `libmpv-2.dll` and its DLLs in `%LOCALAPPDATA%\SyncStream\libmpv`.
  SyncShare loads them from there instead of its own. The About screen shows which copy is in use.
- **Android:** the libraries are the `.so` files inside the APK.

## Licences

- FFmpeg: LGPL 2.1 or later (Windows), LGPL 3 or later (Android, because it uses mbedTLS)
- mpv: LGPL 2.1 or later (built with `-Dgpl=false`)
- Other libraries: see the `licenses/` folder inside each zip

Questions about this source code: open an issue on this repository.
