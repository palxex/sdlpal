# libopusfile: the vendored Opus decoder (customized in-tree).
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

file(GLOB PAL_OPUSFILE_SOURCES CONFIGURE_DEPENDS
  "${CMAKE_CURRENT_SOURCE_DIR}/src/*.c"
  "${CMAKE_CURRENT_SOURCE_DIR}/celt/*.c"
  "${CMAKE_CURRENT_SOURCE_DIR}/silk/*.c"
  "${CMAKE_CURRENT_SOURCE_DIR}/silk/float/*.c")

add_library(sdlpal-opusfile OBJECT ${PAL_OPUSFILE_SOURCES})
target_include_directories(sdlpal-opusfile
  PUBLIC "${CMAKE_CURRENT_SOURCE_DIR}/include"
  PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
    "${CMAKE_CURRENT_SOURCE_DIR}/celt"
    "${CMAKE_CURRENT_SOURCE_DIR}/silk"
    "${CMAKE_CURRENT_SOURCE_DIR}/silk/float")
# The vendored opus sources expect their config.h.
target_compile_definitions(sdlpal-opusfile PRIVATE HAVE_CONFIG_H)
# opus/silk/celt includes need the ogg headers.
if(TARGET sdlpal-oggvorbis)
  target_link_libraries(sdlpal-opusfile PRIVATE sdlpal-oggvorbis)
endif()
pal_set_common_properties(sdlpal-opusfile)
