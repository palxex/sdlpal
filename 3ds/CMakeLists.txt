#
# 3ds/CMakeLists.txt: the Nintendo 3DS build, replacing 3ds/Makefile.
# Expects a devkitPro toolchain file (CMAKE_TOOLCHAIN_FILE pointing at
# devkitARM). The .smdh banner and icon packaging of the old 3ds_rules is
# not reproduced here; the target is the plain executable.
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

add_library(sdlpal-3ds-obj OBJECT
  "${PAL_ROOT_DIR}/3ds/pal_utils.c")
pal_set_common_properties(sdlpal-3ds-obj)

add_executable(sdlpal)
target_link_libraries(sdlpal PRIVATE
  sdlpal-core
  sdlpal-3ds-obj
  SDL3::SDL3)
