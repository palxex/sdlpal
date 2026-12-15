#
# CMakeLists.txt: top-level CMake build for SDLPAL.
#
# One build system for every platform:
#
#   Linux / *BSD    native            cmake -S . -B build && cmake --build build
#   macOS           native            (the Xcode generator also works)
#   Windows         MSVC or MinGW     (use a MinGW toolchain file to cross)
#   Android         Gradle + NDK      gradle drives android/app/src/main/cpp/CMakeLists.txt
#   Emscripten      emcmake           emcmake cmake -S . -B build-em
#   iOS             CMake iOS toolchain, Xcode generator
#   DOS (DJGPP)     cmake + a djgpp toolchain file
#   3DS / Wii       cmake + devkitPro toolchains
#   libretro        libretro/CMakeLists.txt, kept standalone
#
# Copyright (c) 2024-2026, SDLPAL development team.
# All rights reserved.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <http://www.gnu.org/licenses/>.
#

cmake_minimum_required(VERSION 3.16)
project(sdlpal C CXX)

set(PAL_ROOT_DIR "${CMAKE_CURRENT_SOURCE_DIR}")
list(APPEND CMAKE_MODULE_PATH "${PAL_ROOT_DIR}/cmake")

# CMake 4 refuses projects whose minimum is below 3.5; the vendored
# googletest still declares 2.6.4.
if(CMAKE_VERSION VERSION_GREATER_EQUAL 3.31)
  set(CMAKE_POLICY_VERSION_MINIMUM 3.10)
endif()

include(PALCommon)
include(PALTests)
enable_testing()

# Link the CRT statically, so the executable does not need ucrtbase.dll
# (or vcruntime140.dll) on the machine that runs it. The VC-LTL packages
# provide the static flavours of the CRT.
if(MSVC)
  set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
endif()

# ---------------------------------------------------------------------------
# Options
# ---------------------------------------------------------------------------
option(PAL_BUNDLED_SDL3 "Build the bundled SDL3 from 3rd/SDL instead of looking for an installed copy" OFF)
option(PAL_SDL_SHARED "When building the bundled SDL3, build the shared library instead of the static one" ON)
option(PAL_BUILD_TESTS "Build the unit tests" ON)
option(PAL_ALSA "Use ALSA for native MIDI on Unix" ON)
option(PAL_FLTK "Use FLTK for the Unix launcher UI, when available" ON)
option(PAL_APPIMAGE "AppImage-specific tweaks (Linux, see unix/appimage.sh)" OFF)

# ---------------------------------------------------------------------------
# Platform detection. A toolchain file may preset PAL_PLATFORM to override.
# ---------------------------------------------------------------------------
if(NOT DEFINED PAL_PLATFORM)
  if(EMSCRIPTEN)
    set(PAL_PLATFORM "emscripten")
  elseif(ANDROID)
    set(PAL_PLATFORM "android")
  elseif(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    set(PAL_PLATFORM "unix")
  elseif(CMAKE_SYSTEM_NAME STREQUAL "iOS")
    set(PAL_PLATFORM "ios")
  elseif(APPLE)
    set(PAL_PLATFORM "macos")
  elseif(WIN32)
    set(PAL_PLATFORM "win32")
  elseif(CMAKE_SYSTEM_NAME STREQUAL "DOS")
    set(PAL_PLATFORM "dos")
  elseif(DEFINED DEVKITARM OR DEFINED ENV{DEVKITARM})
    set(PAL_PLATFORM "3ds")
  elseif(DEFINED DEVKITPRO OR DEFINED ENV{DEVKITPRO})
    set(PAL_PLATFORM "wii")
  elseif(UNIX)
    set(PAL_PLATFORM "unix")
  else()
    message(FATAL_ERROR "Unsupported platform: ${CMAKE_SYSTEM_NAME}")
  endif()
endif()
message(STATUS "SDLPAL platform: ${PAL_PLATFORM}")

if(PAL_PLATFORM STREQUAL "unix")
  set(PAL_PLATFORM_DIR "${PAL_ROOT_DIR}/unix")
elseif(PAL_PLATFORM STREQUAL "macos")
  set(PAL_PLATFORM_DIR "${PAL_ROOT_DIR}/macos")
elseif(PAL_PLATFORM STREQUAL "ios")
  set(PAL_PLATFORM_DIR "${PAL_ROOT_DIR}/ios")
elseif(PAL_PLATFORM STREQUAL "win32")
  set(PAL_PLATFORM_DIR "${PAL_ROOT_DIR}/win32")
elseif(PAL_PLATFORM STREQUAL "android")
  set(PAL_PLATFORM_DIR "${PAL_ROOT_DIR}/android/app/src/main/cpp")
elseif(PAL_PLATFORM STREQUAL "emscripten")
  set(PAL_PLATFORM_DIR "${PAL_ROOT_DIR}/emscripten")
elseif(PAL_PLATFORM STREQUAL "dos")
  set(PAL_PLATFORM_DIR "${PAL_ROOT_DIR}/dos")
elseif(PAL_PLATFORM STREQUAL "3ds")
  set(PAL_PLATFORM_DIR "${PAL_ROOT_DIR}/3ds")
elseif(PAL_PLATFORM STREQUAL "wii")
  set(PAL_PLATFORM_DIR "${PAL_ROOT_DIR}/wii")
else()
  message(FATAL_ERROR "Unknown platform: ${PAL_PLATFORM}")
endif()

# ---------------------------------------------------------------------------
# Compile flags shared by every object of the build. This mirrors what the
# per-platform Makefiles did with their common CCFLAGS, so that the vendored
# libraries keep seeing the same environment (pal_config.h, timidity picking
# up a config.h through the include path, and so on).
# ---------------------------------------------------------------------------
set(PAL_COMMON_DEFINES
  USE_SDL3=1
  PAL_HAS_GIT_REVISION
  PAL_HAS_PLATFORM_SPECIFIC_UTILS)
set(PAL_PLATFORM_DEFINES "")
set(PAL_COMMON_INCLUDES
  "${PAL_ROOT_DIR}"
  "${PAL_ROOT_DIR}/sdl_compat"
  "${PAL_PLATFORM_DIR}"
  "${PAL_ROOT_DIR}/timidity"
  "${PAL_ROOT_DIR}/liboggvorbis/include"
  "${PAL_ROOT_DIR}/liboggvorbis/src"
  "${PAL_ROOT_DIR}/libopusfile/include"
  "${PAL_ROOT_DIR}/libopusfile/src"
  "${PAL_ROOT_DIR}/libopusfile/celt"
  "${PAL_ROOT_DIR}/libopusfile/silk"
  "${PAL_ROOT_DIR}/libopusfile/silk/float"
  "${PAL_ROOT_DIR}/native_midi")

if(UNIX)
  list(APPEND PAL_COMMON_DEFINES _GNU_SOURCE)
endif()
if(PAL_APPIMAGE AND PAL_PLATFORM STREQUAL "unix")
  list(APPEND PAL_COMMON_DEFINES APPIMAGE=1)
endif()
if(PAL_PLATFORM STREQUAL "win32")
  list(APPEND PAL_PLATFORM_DEFINES HAVE_CONFIG_H _CRT_SECURE_NO_WARNINGS)
elseif(PAL_PLATFORM STREQUAL "android")
  list(APPEND PAL_PLATFORM_DEFINES HAVE_CONFIG_H access=SAF_access fopen=SAF_fopen)
elseif(PAL_PLATFORM STREQUAL "ios")
  # The sources (and the old Xcode project) key the Apple mobile code on
  # __IOS__, which clang does not predefine.
  list(APPEND PAL_PLATFORM_DEFINES __IOS__=1)
endif()

set(PAL_COMMON_COMPILE_OPTIONS "")
if(MINGW)
  list(APPEND PAL_COMMON_COMPILE_OPTIONS -msse2)
endif()

# When this build is pulled in as a subproject — the Gradle/NDK android
# build does exactly that — push the platform facts up to the parent scope
# so the android CMakeLists.txt can use pal_set_common_properties() with
# them. Skipped when this file is the top level (no parent to push to).
if(NOT CMAKE_CURRENT_SOURCE_DIR STREQUAL CMAKE_SOURCE_DIR)
  set(PAL_ROOT_DIR "${PAL_ROOT_DIR}" PARENT_SCOPE)
  set(PAL_PLATFORM "${PAL_PLATFORM}" PARENT_SCOPE)
  set(PAL_PLATFORM_DIR "${PAL_PLATFORM_DIR}" PARENT_SCOPE)
  set(PAL_COMMON_INCLUDES "${PAL_COMMON_INCLUDES}" PARENT_SCOPE)
  set(PAL_COMMON_DEFINES "${PAL_COMMON_DEFINES}" PARENT_SCOPE)
  set(PAL_PLATFORM_DEFINES "${PAL_PLATFORM_DEFINES}" PARENT_SCOPE)
  set(PAL_COMMON_COMPILE_OPTIONS "${PAL_COMMON_COMPILE_OPTIONS}" PARENT_SCOPE)
endif()

# ---------------------------------------------------------------------------
# Git revision: regenerate generated.h exactly like scripts/gengitrev does
# for the Makefile builds, then let the sources pick it up through
# PAL_HAS_GIT_REVISION.
# ---------------------------------------------------------------------------
pal_generate_git_revision()

# ---------------------------------------------------------------------------
# SDL3 (the only supported SDL major version from now on).
# ---------------------------------------------------------------------------
if(NOT PAL_BUNDLED_SDL3)
  # When cross-compiling, trust an installed SDL3 only if the build was
  # pointed at it explicitly (CMAKE_PREFIX_PATH); otherwise the host's
  # config package would be picked up and fail at generate time.
  if(NOT CMAKE_CROSSCOMPILING OR CMAKE_PREFIX_PATH)
    find_package(SDL3 CONFIG QUIET)
  endif()
endif()
if(NOT TARGET SDL3::SDL3)
  if(NOT EXISTS "${PAL_ROOT_DIR}/3rd/SDL/CMakeLists.txt")
    message(FATAL_ERROR
      "SDL3 not found and the bundled copy in 3rd/SDL is missing; run\n"
      "  git submodule update --init 3rd/SDL\n"
      "or configure with -DPAL_BUNDLED_SDL3=OFF and an installed SDL3.")
  endif()
  message(STATUS "SDL3: using the bundled copy from 3rd/SDL")
  # Android keeps SDL3 as a shared library on purpose: its JNI_OnLoad
  # registers the natives of the SDL activity, and a single static library
  # would clash with the JNI_OnLoad that SDLPAL's own JNI code exports.
  if(PAL_SDL_SHARED AND NOT PAL_PLATFORM STREQUAL "win32"
                    AND NOT PAL_PLATFORM STREQUAL "dos"
                    AND NOT PAL_PLATFORM STREQUAL "ios"
                    AND NOT PAL_PLATFORM STREQUAL "macos"
                    AND NOT PAL_PLATFORM STREQUAL "emscripten")
    set(SDL_SHARED ON)
    set(SDL_STATIC OFF)
  else()
    # Static SDL3 everywhere else: MinGW's -static, the NuGet package on
    # MSVC, SDL_STATIC=ON for DJGPP, Emscripten (its shared library lumps in
    # a libc target that has no export set), and the Apple platforms, whose
    # app bundles then carry the game code alone (no embedded dylib/framework).
    set(SDL_SHARED OFF)
    set(SDL_STATIC ON)
  endif()
  set(SDL_TEST_LIBRARY OFF)
  add_subdirectory("${PAL_ROOT_DIR}/3rd/SDL" 3rd/SDL-build EXCLUDE_FROM_ALL)
  # SDLPal's iOS app delegate includes SDL's internal headers directly
  # ("../src/SDL_internal.h"), which pulls in the generated
  # SDL_build_config.h; expose its directory to consumers as well.
  target_include_directories(SDL3_Headers INTERFACE
    "$<BUILD_INTERFACE:${CMAKE_BINARY_DIR}/3rd/SDL-build/include-config-$<LOWER_CASE:$<CONFIG>>/build_config>"
    # SDL's internal headers (pulled in by the iOS app delegate) live in src/.
    "$<BUILD_INTERFACE:${PAL_ROOT_DIR}/3rd/SDL/src>")
endif()

# ---------------------------------------------------------------------------
# Vendored sub-libraries. Each one carries its own CMakeLists.txt; none of
# them is deep enough to need its upstream build system (they are all
# customized in-tree).
# ---------------------------------------------------------------------------
add_subdirectory(adplug)
add_subdirectory(libmad)
add_subdirectory(timidity)
add_subdirectory(liboggvorbis)
add_subdirectory(libopusfile)

# Apply the shared include/define environment to the vendored libraries as
# well, matching the per-object flags of the old Makefiles.
pal_apply_common_to_sublibraries(
  sdlpal-adplug
  sdlpal-libmad
  sdlpal-timidity
  sdlpal-oggvorbis
  sdlpal-opusfile)

# ---------------------------------------------------------------------------
# Core library: everything that is platform-independent plus sdl_compat.
# main.c lives here too; every platform entry point goes through it.
# ---------------------------------------------------------------------------
file(GLOB PAL_CORE_C_SOURCES CONFIGURE_DEPENDS "${PAL_ROOT_DIR}/*.c")
file(GLOB PAL_CORE_CXX_SOURCES CONFIGURE_DEPENDS "${PAL_ROOT_DIR}/*.cpp")
list(APPEND PAL_CORE_SOURCES
  ${PAL_CORE_C_SOURCES}
  ${PAL_CORE_CXX_SOURCES}
  "${PAL_ROOT_DIR}/sdl_compat/sdl_compat.c")
# mini_glloader.c is only used where OpenGL has to be loaded at runtime.
if(APPLE)
  list(REMOVE_ITEM PAL_CORE_SOURCES "${PAL_ROOT_DIR}/mini_glloader.c")
endif()

add_library(sdlpal-core STATIC ${PAL_CORE_SOURCES})
pal_set_common_properties(sdlpal-core)

# music_mad.c (inside libmad) calls back into resampler.c, so the libraries
# are object libraries: no archive ordering games to play.
target_link_libraries(sdlpal-core PRIVATE
  sdlpal-adplug
  sdlpal-libmad
  sdlpal-timidity
  SDL3::SDL3)
# Emscripten uses the USE_OGG/USE_VORBIS ports, 3DS ships neither.
if(NOT PAL_PLATFORM STREQUAL "emscripten" AND NOT PAL_PLATFORM STREQUAL "3ds")
  target_link_libraries(sdlpal-core PRIVATE
    sdlpal-oggvorbis
    sdlpal-opusfile)
endif()

# ---------------------------------------------------------------------------
# Platform entry points.
# ---------------------------------------------------------------------------
if(PAL_PLATFORM STREQUAL "unix" OR PAL_PLATFORM STREQUAL "macos")
  add_subdirectory(unix)
elseif(PAL_PLATFORM STREQUAL "win32")
  add_subdirectory(win32)
elseif(PAL_PLATFORM STREQUAL "android")
  # Gradle drives android/app/src/main/cpp/CMakeLists.txt, which pulls this
  # file in and adds the shared library target there.
elseif(PAL_PLATFORM STREQUAL "emscripten")
  add_subdirectory(emscripten)
elseif(PAL_PLATFORM STREQUAL "ios")
  add_subdirectory(ios)
elseif(PAL_PLATFORM STREQUAL "dos")
  add_subdirectory(dos)
elseif(PAL_PLATFORM STREQUAL "3ds")
  add_subdirectory(3ds)
elseif(PAL_PLATFORM STREQUAL "wii")
  add_subdirectory(wii)
endif()

# ---------------------------------------------------------------------------
# Unit tests: each platform CMakeLists above calls pal_add_tests() itself,
# so it can pass along its own link libraries (FLTK, ALSA, ...).
# ---------------------------------------------------------------------------
