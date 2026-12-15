#
# emscripten/CMakeLists.txt: the WebAssembly build, replacing
# emscripten/Makefile. Use it through emcmake:
#
#   emcmake cmake -S . -B build-em -DCMAKE_BUILD_TYPE=Release
#   cmake --build build-em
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

# The adapter renames main()/fopen()/fclose() for the emscripten port; the
# same renames must be visible to every core C object (see below).
add_library(sdlpal-emscripten-obj OBJECT
  "${PAL_ROOT_DIR}/emscripten/emscripten_adapter.cpp")
pal_set_common_properties(sdlpal-emscripten-obj)

add_executable(sdlpal)
target_link_libraries(sdlpal PRIVATE
  sdlpal-core
  sdlpal-emscripten-obj
  SDL3::SDL3)

# ogg/vorbis come from the emscripten ports instead of the vendored copies
# (the core does not link them on this platform).
target_compile_options(sdlpal-emscripten-obj PRIVATE -sUSE_OGG=1 -sUSE_VORBIS=1)
target_compile_options(sdlpal-core PRIVATE
  $<$<COMPILE_LANGUAGE:C>:-sUSE_OGG=1 -sUSE_VORBIS=1
                         -Dfopen=EMSCRIPTEN_fopen
                         -Dfclose=EMSCRIPTEN_fclose
                         -Dmain=EMSCRIPTEN_main>)

target_link_options(sdlpal PRIVATE
  -sUSE_OGG=1
  -sUSE_VORBIS=1
  -gsource-map
  --emrun
  -lidbfs.js
  -sASYNCIFY=1
  -sEXIT_RUNTIME=1
  "-sEXPORTED_FUNCTIONS=_EMSCRIPTEN_main"
  "-sEXPORTED_RUNTIME_METHODS=cwrap"
  -sMAX_WEBGL_VERSION=2
  -sFULL_ES3
  -sTOTAL_STACK=5242880)

# The shell page and the JS loader sit next to the build output.
add_custom_command(TARGET sdlpal POST_BUILD
  COMMAND ${CMAKE_COMMAND} -E copy_if_different
    "${PAL_ROOT_DIR}/emscripten/main.js"
    "${PAL_ROOT_DIR}/emscripten/sdlpal.html"
    "${PAL_ROOT_DIR}/emscripten/icon.png"
    "$<TARGET_FILE_DIR:sdlpal>")
