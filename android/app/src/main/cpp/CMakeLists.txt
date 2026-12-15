#
# android/app/src/main/cpp/CMakeLists.txt: Android shared library, driven by
# Gradle through externalNativeBuild { cmake { ... } } (this replaces the
# old ndkBuild Android.mk).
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
project(sdlpal-android C CXX)

# Pull in the top-level build: sub-libraries, core and the bundled SDL3.
add_subdirectory("${CMAKE_CURRENT_SOURCE_DIR}/../../../../.."
  "${CMAKE_CURRENT_BINARY_DIR}/sdlpal-root")

# SDLPAL's own code (core and the vendored libraries) is linked statically
# into this library; SDL3 stays a separate shared library, as before.
add_library(sdlpal SHARED
  "${CMAKE_CURRENT_SOURCE_DIR}/android_jni.cpp"
  "${CMAKE_CURRENT_SOURCE_DIR}/native_midi.c")
pal_set_common_properties(sdlpal)
target_link_libraries(sdlpal PRIVATE
  sdlpal-core
  SDL3::SDL3
  android
  log
  GLESv1_CM
  GLESv2)
