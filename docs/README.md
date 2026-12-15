# SDLPAL

[![GitHub CI](https://github.com/sdlpal/sdlpal/actions/workflows/linux.yml/badge.svg)](https://github.com/sdlpal/sdlpal/actions)
[![Download](https://api-prd.cloudsmith.io/badges/version/sdlpal/sdlpal/raw/MinGW32/latest/x/?render=true) ](https://cloudsmith.io/~sdlpal/repos/sdlpal/groups)

**SDLPAL** is an SDL-based cross-platform reimplementation of the classic Chinese RPG *Legend of Sword and Fairy* (also known as *PAL*).

[Try the online demo\!](https://sdlpal.github.io/demo/sdlpal.html)

Check the link above for a web-based demo of SDLPAL. It should work on most modern browsers (e.g., Google Chrome, Mozilla Firefox, Safari), though compatibility issues may exist on some platforms. To play, please prepare a ZIP file containing the original game resource data.

## Gitee Mirror (Gitee 镜像)

If you experience difficulties downloading code from GitHub in mainland China, please use our [Gitee mirror](https://gitee.com/sdlpal/sdlpal) (updated hourly).

-----

## License

SDLPAL was originally created by [Wei Mingzhi](https://github.com/weimzh/). It is now maintained by the SDLPAL development team. Please see [AUTHORS](AUTHORS.md) for the full list of contributors.

```text
Copyright (c) 2009-2011, Wei Mingzhi <whistler_wmz@users.sf.net>.
Copyright (c) 2011-2026, SDLPAL development team.
All rights reserved.
```

SDLPAL is distributed under the terms of the **GNU General Public License, version 3**, as published by the [Free Software Foundation](http://www.fsf.org/). See [LICENSE](LICENSE) for details.

Many concepts in this program are based on documents from the [PAL Research Project](https://github.com/palxex/palresearch), and portions of the code are based on work by Baldur and [louyihua](https://github.com/louyihua).

This program makes extensive use of the following libraries:

  * **SDL** / **SDL\_mixer**
  * **libmad**, **libogg** & **libvorbis**, **libopus** & **opusfile**
  * **FLTK**, **TinySoundFont**
  * OPL player from **Adplug**
  * OPL emulation cores from **DOSBOX**, **MAME**, and **Chocolate Doom** projects
  * Audio resampler from **foo\_input\_adplug**
  * AVI player from **FFmpeg**
  * Image decoder from **stb**

This program does **NOT** include any code or data files from the original game, which are proprietary and copyrighted by **SoftStar Inc.**

We recommend purchasing the original game from [Steam](https://store.steampowered.com/app/1546570/Sword_and_Fairy/) to obtain the required data files.

-----

## FAQ

Please refer to the [Wiki](https://github.com/sdlpal/sdlpal/wiki).

-----

## Building the Game

SDLPAL is built with CMake on every platform. The vendored libraries
(ADplug, libmad, TiMidity++, liboggvorbis, libopusfile) carry their own
CMakeLists.txt files, SDL3 comes either from an installed copy or from the
`3rd/SDL` submodule, and the whole tree is configured from the repository
root.

### Prerequisites

  * CMake 3.16 or newer.
  * Submodules, once: `git submodule update --init --recursive`.
  * An SDL3 installation, or configure with `-DPAL_BUNDLED_SDL3=ON` to use
    the bundled `3rd/SDL` checkout. Without either, the bundled copy is used
    automatically when no installed SDL3 is found.

### Quick start (Linux, macOS, Windows)

```shell
$ git clone https://github.com/sdlpal/sdlpal.git
$ cd sdlpal
$ git submodule update --init --recursive
$ cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
$ cmake --build build -j
$ ctest --test-dir build          # unit tests
```

The executable is written to `build/unix/sdlpal`, `build/win32/sdlpal.exe`
or `build/macos`-equivalent output depending on the host.

### Platform notes

  * **Windows (MSVC):** `cmake -S . -B build -A Win32 -DPAL_BUNDLED_SDL3=ON`
    with the Visual Studio generator (the bundled SDL3 checkout is used, just
    like the old `sdlpal.sln` did).
  * **Windows (MinGW):** point CMake at the MinGW compilers, e.g.
    `cmake -S . -B build-mingw -DCMAKE_SYSTEM_NAME=Windows
    -DCMAKE_C_COMPILER=x86_64-w64-mingw32-gcc
    -DCMAKE_CXX_COMPILER=x86_64-w64-mingw32-g++ -DCMAKE_BUILD_TYPE=Release`.
  * **GNU/Linux or Unix:** SDL3 is located with `find_package`; ALSA is used
    for native MIDI when available (`-DPAL_ALSA=OFF` to force the generic
    backend), and FLTK provides the launcher UI when `fltk-config` is
    available (`-DPAL_FLTK=OFF` to disable). `-DPAL_APPIMAGE=ON` enables the
    AppImage-specific tweaks used by `unix/appimage.sh`.
  * **macOS:** the same CMake build produces `sdlpal.app` (a CMake bundle
    using `macos/Info.plist`); build it with the default generator or with
    `-G Xcode`.
  * **iOS:** configure with a CMake
    iOS toolchain file and the Xcode generator:
    `cmake -S . -B build-ios -G Xcode
    -DCMAKE_TOOLCHAIN_FILE=<path>/ios.toolchain.cmake
    -DPLATFORM=OS64 -DPAL_BUNDLED_SDL3=ON`. ActionSheetPicker-3.0 is
    fetched from its git repository at configure time, so CocoaPods is not
    needed. Code signing is off by default; pass your own settings for
    device builds.
  * **Android:** open the `android` directory in **Android Studio**, or run
    `./gradlew assembleRelease`. Gradle now drives the NDK build through
    CMake (`android/app/src/main/cpp/CMakeLists.txt`).
    * **Note:** `android/app/src/main/java/org/libsdl/app` is a symlink.
      Ensure your Git client handles symbolic links correctly.
  * **Emscripten:** `emcmake cmake -S . -B build-em -DCMAKE_BUILD_TYPE=Release
    && cmake --build build-em`; the WebAssembly output plus `main.js` and
    `sdlpal.html` land in `build-em/emscripten/`.
  * **DOS (DJGPP):** initialize the DJGPP environment (the `3rd/ail32-djgpp`
    submodule is assembled with jWasm by the build), then
    `cmake -S . -B build-dos -DCMAKE_TOOLCHAIN_FILE=3rd/SDL/build-scripts/i586-pc-msdosdjgpp.cmake
    -DPKG_CONFIG_PATH... && cmake --build build-dos`.
  * **3DS / Wii:** configure with the respective devkitPro toolchain files;
    `3ds/CMakeLists.txt` and `wii/CMakeLists.txt` build the executable (the
    console-specific packaging of the old devkitPro rules is not reproduced).
  * **libretro:** `libretro/CMakeLists.txt` stays standalone and is built on
    its own, as before.

### CMake options

  * `PAL_BUNDLED_SDL3` (default OFF): build the SDL3 copy in `3rd/SDL`
    instead of looking for an installed one.
  * `PAL_SDL_SHARED` (default ON): when building the bundled SDL3, build it
    shared rather than static.
  * `PAL_BUILD_TESTS` (default ON): build the unit tests (`sdlpal-tests`,
    registered with CTest; the `check` target runs them).
  * `PAL_ALSA` (default ON): use ALSA for native MIDI on Unix.
  * `PAL_FLTK` (default ON): use FLTK for the Unix launcher UI, when
    available.
  * `PAL_APPIMAGE` (default OFF): AppImage-specific tweaks on Unix.

-----

## Running the Game

Resource files are not included. You must copy the original game data files into a directory, place the built SDLPAL executable in that same directory, and then run it.

**Important:** On case-sensitive filesystems (like Linux/macOS), ensure all game data filenames are in **lower-case**.

### MIDI Support

MIDI support varies by platform. It is officially supported on **Windows, Android, iOS, macOS, and DOS**. GNU/Linux support is preliminary and requires the `timidity` package.

On DOS, the primary MIDI path is the native MPU-401 backend. It reproduces the
original hardware-oriented MIDI interface while adding compatibility options
for modern DOS environments, including configurable vclock/vhook and SDL timer
operation. Use `MIDISynth=native` for this backend.

DOS version adds `MIDISynth=ail32` as an additional AIL/32 MIDPAK backend. Set
`MIDIClient` to an AIL/32 XMIDI driver DLL. Whether `SoundBank` is required
depends on the driver: some drivers, such as `a32awe32`, can use an empty
`SoundBank`, while FM drivers such as `a32adlib` require a matching Global
Timbre Library such as `fat.ad`. Other drivers, such as `gusmid32`, may require
the user to load PAT instrument data manually; consult the selected driver
documentation and configure its resources accordingly. The AIL/32 backend
owns the DOS timer interrupt while playing, so it must not be combined with
another timer source.

-----

## Configuration

SDLPAL supports various versions of the original game through configuration.

1.  **GUI:** On the first launch, a configuration window will appear. You can access it later via the in-game menu or after a crash. (Currently unavailable on macOS).
2.  **Manual:** Create a `sdlpal.cfg` file in the game directory. Refer to [sdlpal.cfg.example](sdlpal.cfg.example) for the format.

-----

## Contributing & Issues

  * **Issues:** Report bugs via GitHub Issues in English or Chinese.
  * **Contributions:** PRs are welcome\! Code must be licensed under the GPL. To maintain code quality, please include **unit tests** for new features. See the [testing guide](https://github.com/sdlpal/sdlpal/tree/master/tests) for details.
