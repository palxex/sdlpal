#
# PALCommon.cmake: helpers shared by the SDLPAL CMake build.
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

# pal_set_common_properties(<target>)
#
# Gives <target> the language standards and the include/define environment
# that the old per-platform Makefiles used for every object: gnu99/C++11,
# USE_SDL3, PAL_HAS_GIT_REVISION, PAL_HAS_PLATFORM_SPECIFIC_UTILS and the
# platform-specific pal_config.h directory.
function(pal_set_common_properties tgt)
  set_target_properties(${tgt} PROPERTIES
    C_STANDARD 99
    C_STANDARD_REQUIRED ON
    C_EXTENSIONS ON
    CXX_STANDARD 11
    CXX_STANDARD_REQUIRED ON)
  if(PAL_COMMON_INCLUDES)
    target_include_directories(${tgt} PRIVATE ${PAL_COMMON_INCLUDES})
  endif()
  if(PAL_COMMON_DEFINES)
    target_compile_definitions(${tgt} PUBLIC ${PAL_COMMON_DEFINES})
  endif()
  if(PAL_PLATFORM_DEFINES)
    target_compile_definitions(${tgt} PRIVATE ${PAL_PLATFORM_DEFINES})
  endif()
  if(PAL_COMMON_COMPILE_OPTIONS)
    target_compile_options(${tgt} PRIVATE ${PAL_COMMON_COMPILE_OPTIONS})
  endif()
  if(CMAKE_C_COMPILER_ID MATCHES "GNU|Clang")
    target_compile_options(${tgt} PRIVATE -Wall)
  endif()
  # common.h pulls in sdl_compat.h, which needs the SDL3 headers; several
  # translation units across core, the vendored libraries and the platform
  # objects include it, so every target with the common environment gets
  # the SDL3 include path.
  if(TARGET SDL3::SDL3)
    target_link_libraries(${tgt} PRIVATE SDL3::SDL3)
  endif()
endfunction()

# pal_apply_common_to_sublibraries(<target>...)
#
# The vendored libraries keep their own include directories; this layers the
# common environment on top of them, mirroring the Makefile behaviour where
# every object saw the same include path and defines.
function(pal_apply_common_to_sublibraries)
  foreach(tgt IN LISTS ARGN)
    pal_set_common_properties(${tgt})
  endforeach()
endfunction()

# pal_generate_git_revision()
#
# Runs scripts/gengitrev so that generated.h carries the current revision,
# exactly like the Makefile builds do at make time. Failures are non-fatal:
# a stale generated.h (or no git at all) only costs the version string.
function(pal_generate_git_revision)
  find_program(PAL_BASH bash)
  if(PAL_BASH)
    set(gitrev_cmd "${PAL_BASH}" "${PAL_ROOT_DIR}/scripts/gengitrev")
  elseif(WIN32 AND NOT CYGWIN AND NOT MSYS)
    set(gitrev_cmd cmd /c "${PAL_ROOT_DIR}/scripts/gengitrev.bat")
  else()
    message(STATUS "bash not found; keeping the existing generated.h")
    return()
  endif()
  execute_process(
    COMMAND ${gitrev_cmd}
    WORKING_DIRECTORY "${PAL_ROOT_DIR}"
    RESULT_VARIABLE gitrev_result
    OUTPUT_QUIET
    ERROR_QUIET)
  if(NOT gitrev_result EQUAL 0)
    message(STATUS "scripts/gengitrev failed (${gitrev_result}); keeping the existing generated.h")
  endif()
endfunction()
