# adplug: the ADL/MPEG audio plugin (heavily customized in-tree; upstream's
# build system is not used).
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

file(GLOB PAL_ADPLUG_SOURCES CONFIGURE_DEPENDS
  "${CMAKE_CURRENT_SOURCE_DIR}/*.c"
  "${CMAKE_CURRENT_SOURCE_DIR}/*.cpp")

add_library(sdlpal-adplug OBJECT ${PAL_ADPLUG_SOURCES})
target_include_directories(sdlpal-adplug PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}")
# Some adplug sources include common.h, which pulls in sdl_compat.h.
if(TARGET SDL3::SDL3)
  target_link_libraries(sdlpal-adplug PRIVATE SDL3::SDL3)
endif()
pal_set_common_properties(sdlpal-adplug)
