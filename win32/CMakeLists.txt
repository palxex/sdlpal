#
# win32/CMakeLists.txt: the SDLPal executable for Windows, replacing
# sdlpal.vcxproj/sln and Makefile.sdl1/Makefile.sdl2/Makefile.mingw.
# Works with the MSVC generator and with MinGW (also for cross builds).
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

add_library(sdlpal-win32-obj OBJECT
  "${PAL_ROOT_DIR}/win32/win32.cpp"
  "${PAL_ROOT_DIR}/win32/native_midi.cpp"
  "${PAL_ROOT_DIR}/native_midi/native_midi_common.c")
pal_set_common_properties(sdlpal-win32-obj)
if(EXISTS "${PAL_ROOT_DIR}/3rd/mingw-std-threads/mingw.thread.h")
  target_include_directories(sdlpal-win32-obj PRIVATE
    "${PAL_ROOT_DIR}/3rd/mingw-std-threads")
endif()

set(PAL_WIN32_SYSTEM_LIBRARIES
  opengl32
  winmm
  ole32
  oleaut32
  imm32
  comctl32
  uuid
  dxguid
  version
  setupapi)

add_executable(sdlpal WIN32
  "${PAL_ROOT_DIR}/win32/sdlpal.rc")
# The resource file includes resource.h (win32/) and defines.h (root/);
# the RC compilers do not inherit the include dirs of linked targets.
target_include_directories(sdlpal PRIVATE
  "${PAL_PLATFORM_DIR}"
  "${PAL_ROOT_DIR}")

# VC-LTL and YY-Thunks, the same packages the old solution restored: they
# keep the executable runnable on old Windows versions. A no-op when the
# packages are absent.
#
# VC-LTL and the YY-Thunks objects are built for the MSVC toolchain (the
# YY-Thunks object also defines the uuid constants that MinGW's libuuid.a
# provides), so the MinGW build does not use them: it already links against
# the system's old-subsystem CRT.
if(MSVC)
  include(PALWinCompat)
  pal_apply_win_compat(sdlpal)
endif()
target_link_libraries(sdlpal PRIVATE
  sdlpal-core
  sdlpal-win32-obj
  SDL3::SDL3
  ${PAL_WIN32_SYSTEM_LIBRARIES})

if(MINGW)
  set_target_properties(sdlpal PROPERTIES
    LINK_FLAGS "-static -static-libgcc -static-libstdc++")
elseif(MSVC)
  # Embed the application manifest (comctl32 v6), as sdlpal.vcxproj used to.
  set_target_properties(sdlpal PROPERTIES
    LINK_FLAGS "/MANIFEST:EMBED /MANIFESTINPUT:\"${PAL_ROOT_DIR}/win32/Application.manifest\"")
  # The old vcxproj set WindowsTargetPlatformMinVersion to 5.0.2195.0
  # (Windows 2000) for the Win32 configurations to keep old-OS support.
  # CMake exposes the same setting through this target property.
  set_target_properties(sdlpal PROPERTIES
    VS_WINDOWS_TARGET_PLATFORM_MIN_VERSION "5.0.2195.0")
endif()

set(PAL_TESTS_EXTRA_LIBRARIES ${PAL_WIN32_SYSTEM_LIBRARIES})
pal_add_tests(sdlpal-core sdlpal-win32-obj)
