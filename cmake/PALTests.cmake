#
# PALTests.cmake: unit test target, shared by the platforms that ran
# "make check" before.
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

# pal_add_tests(<core-target> <platform-object-target>)
#
# Builds "sdlpal-tests": the core library recompiled with -DUNIT_TEST=1 (so
# main.c dispatches to testmain()), the platform objects, the test sources
# and googletest. Mirrors the old "make check".
function(pal_add_tests core_target platform_obj_target)
  if(NOT PAL_BUILD_TESTS)
    return()
  endif()
  if(NOT EXISTS "${PAL_ROOT_DIR}/3rd/googletest/CMakeLists.txt")
    message(WARNING "3rd/googletest is missing; run git submodule update --init 3rd/googletest (tests disabled)")
    return()
  endif()

  set(BUILD_GTEST ON)
  set(BUILD_GMOCK OFF)
  set(INSTALL_GTEST OFF)
  add_subdirectory("${PAL_ROOT_DIR}/3rd/googletest" 3rd/googletest-build EXCLUDE_FROM_ALL)

  # Core variant compiled with UNIT_TEST.
  get_target_property(core_sources ${core_target} SOURCES)
  add_library(sdlpal-core-test STATIC EXCLUDE_FROM_ALL ${core_sources})
  pal_set_common_properties(sdlpal-core-test)
  target_compile_definitions(sdlpal-core-test PRIVATE UNIT_TEST=1)
  target_link_libraries(sdlpal-core-test PRIVATE
    sdlpal-adplug
    sdlpal-libmad
    sdlpal-timidity
    SDL3::SDL3)
  if(NOT PAL_PLATFORM STREQUAL "emscripten" AND NOT PAL_PLATFORM STREQUAL "3ds")
    target_link_libraries(sdlpal-core-test PRIVATE
      sdlpal-oggvorbis
      sdlpal-opusfile)
  endif()

  file(GLOB pal_test_sources CONFIGURE_DEPENDS "${PAL_ROOT_DIR}/tests/*.cpp")
  add_executable(sdlpal-tests EXCLUDE_FROM_ALL ${pal_test_sources})
  set_target_properties(sdlpal-tests PROPERTIES
    CXX_STANDARD 11
    CXX_STANDARD_REQUIRED ON)
  target_include_directories(sdlpal-tests PRIVATE
    "${PAL_ROOT_DIR}"
    "${PAL_ROOT_DIR}/sdl_compat"
    "${PAL_PLATFORM_DIR}")
  target_compile_definitions(sdlpal-tests PRIVATE
    USE_SDL3=1
    PAL_HAS_GIT_REVISION
    PAL_HAS_PLATFORM_SPECIFIC_UTILS
    UNIT_TEST=1
    ${PAL_PLATFORM_DEFINES})
  if(UNIX)
    target_compile_definitions(sdlpal-tests PRIVATE _GNU_SOURCE)
  endif()
  if(PAL_COMMON_COMPILE_OPTIONS)
    target_compile_options(sdlpal-tests PRIVATE ${PAL_COMMON_COMPILE_OPTIONS})
  endif()
  if(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang")
    target_compile_options(sdlpal-tests PRIVATE -Wall -Wextra)
  endif()
  if(TARGET GTest::gtest)
    set(pal_gtest_target GTest::gtest)
  else()
    set(pal_gtest_target gtest)
  endif()
  target_link_libraries(sdlpal-tests PRIVATE
    sdlpal-core-test
    ${platform_obj_target}
    ${pal_gtest_target})
  if(TARGET SDL3::SDL3)
    target_link_libraries(sdlpal-tests PRIVATE SDL3::SDL3)
  endif()
  if(PAL_TESTS_EXTRA_LIBRARIES)
    target_link_libraries(sdlpal-tests PRIVATE ${PAL_TESTS_EXTRA_LIBRARIES})
  endif()

  enable_testing()
  add_test(NAME sdlpal-tests COMMAND sdlpal-tests)
  add_custom_target(check COMMAND ${CMAKE_CTEST_COMMAND} --output-on-failure
    DEPENDS sdlpal-tests)
endfunction()
