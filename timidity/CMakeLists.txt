# timidity: the MIDI synthesizer (customized in-tree).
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

file(GLOB PAL_TIMIDITY_SOURCES CONFIGURE_DEPENDS
  "${CMAKE_CURRENT_SOURCE_DIR}/*.c")

add_library(sdlpal-timidity OBJECT ${PAL_TIMIDITY_SOURCES})
target_include_directories(sdlpal-timidity PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}")
# timidity/common.h includes sdl_compat.h, which pulls in SDL3.
if(TARGET SDL3::SDL3)
  target_link_libraries(sdlpal-timidity PRIVATE SDL3::SDL3)
endif()
pal_set_common_properties(sdlpal-timidity)
