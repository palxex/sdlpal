#
# wii/CMakeLists.txt: the Wii build, replacing wii/Makefile. Expects a
# devkitPro toolchain file (CMAKE_TOOLCHAIN_FILE pointing at devkitPPC).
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

add_library(sdlpal-wii-obj OBJECT
  "${PAL_ROOT_DIR}/wii/pal_utils.cpp"
  "${PAL_ROOT_DIR}/wii/libc.c")
pal_set_common_properties(sdlpal-wii-obj)

add_executable(sdlpal)
target_link_libraries(sdlpal PRIVATE
  sdlpal-core
  sdlpal-wii-obj
  SDL3::SDL3)
