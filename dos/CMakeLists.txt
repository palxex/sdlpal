#
# dos/CMakeLists.txt: the DJGPP build, replacing dos/Makefile. Needs a CMake
# toolchain file for djgpp (CMAKE_SYSTEM_NAME=DOS) plus pkg-config access
# to SDL3, e.g.:
#
#   cmake -S . -B build-dos \
#         -DCMAKE_TOOLCHAIN_FILE=cmake/dos.toolchain.cmake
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

add_library(sdlpal-dos-obj OBJECT
  "${PAL_ROOT_DIR}/dos/dos.c"
  "${PAL_ROOT_DIR}/dos/vclock.c"
  "${PAL_ROOT_DIR}/dos/mtrr.c"
  "${PAL_ROOT_DIR}/dos/midi_ch_map.c"
  "${PAL_ROOT_DIR}/dos/mpu401.c"
  "${PAL_ROOT_DIR}/dos/native_midi.cpp"
  "${PAL_ROOT_DIR}/dos/ail32_drv.c"
  "${PAL_ROOT_DIR}/dos/ail32_midi.cpp"
  "${PAL_ROOT_DIR}/native_midi/native_midi_common.c")
pal_set_common_properties(sdlpal-dos-obj)
target_include_directories(sdlpal-dos-obj PRIVATE
  "${PAL_ROOT_DIR}/3rd/ail32-djgpp")

# AIL32 objects: assembled from ail32.asm with jwasm and compiled from
# dllload.c, exactly like 3rd/ail32-djgpp/Makefile does. The old dos/Makefile
# relied on those objects already being present in the submodule checkout.
set(PAL_AIL32_DIR "${PAL_ROOT_DIR}/3rd/ail32-djgpp")
add_custom_command(
  OUTPUT "${PAL_AIL32_DIR}/ail32.o"
  COMMAND jwasm -djgpp -DDPMI -DDJGPP ail32.asm
  WORKING_DIRECTORY "${PAL_AIL32_DIR}"
  DEPENDS "${PAL_AIL32_DIR}/ail32.asm" "${PAL_AIL32_DIR}/ail32.inc"
          "${PAL_AIL32_DIR}/386.mac"
  VERBATIM)
add_custom_command(
  OUTPUT "${PAL_AIL32_DIR}/dllload.o"
  COMMAND ${CMAKE_C_COMPILER} -c -fpack-struct=2 dllload.c -o dllload.o
  WORKING_DIRECTORY "${PAL_AIL32_DIR}"
  DEPENDS "${PAL_AIL32_DIR}/dllload.c" "${PAL_AIL32_DIR}/dll.h"
  VERBATIM)
add_custom_target(ail32-objects
  DEPENDS "${PAL_AIL32_DIR}/ail32.o" "${PAL_AIL32_DIR}/dllload.o")

add_executable(sdlpal)
add_dependencies(sdlpal ail32-objects)
target_link_libraries(sdlpal PRIVATE
  sdlpal-core
  sdlpal-dos-obj
  SDL3::SDL3
  "${PAL_AIL32_DIR}/ail32.o"
  "${PAL_AIL32_DIR}/dllload.o")

pal_add_tests(sdlpal-core sdlpal-dos-obj)
if(TARGET sdlpal-tests)
  # The test binary links the platform objects as well, so it needs the
  # AIL32 objects too.
  add_dependencies(sdlpal-tests ail32-objects)
  target_link_libraries(sdlpal-tests PRIVATE
    "${PAL_AIL32_DIR}/ail32.o"
    "${PAL_AIL32_DIR}/dllload.o")
endif()
