#
# unix/CMakeLists.txt: the SDLPal executable for Linux/*BSD and macOS,
# replacing unix/Makefile (and, on macOS, the Pal.xcodeproj app target).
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

set(PAL_UNIX_PLATFORM_SOURCES "")
set(PAL_UNIX_PLATFORM_LIBRARIES "")

if(APPLE)
  # macOS: the Objective-C platform layer used by macos/Pal.xcodeproj
  # (CoreMIDI playback, screen size via AppKit, no FLTK launcher).
  list(APPEND PAL_UNIX_PLATFORM_SOURCES
    "${PAL_ROOT_DIR}/macos/util.mm"
    "${PAL_ROOT_DIR}/macos/native_midi_macosx.c"
    "${PAL_ROOT_DIR}/native_midi/native_midi_common.c")
  list(APPEND PAL_UNIX_PLATFORM_LIBRARIES
    "-framework OpenGL"
    "-framework AudioToolbox"
    "-framework CoreMIDI"
    "-framework Foundation"
    # The core carries C++ sources; libc++ has to be there explicitly.
    c++)
else()
  list(APPEND PAL_UNIX_PLATFORM_SOURCES
    "${PAL_ROOT_DIR}/unix/unix.cpp")

  # Native MIDI: ALSA sequencer when available, otherwise the generic
  # std::thread implementation, exactly like unix/Makefile.
  if(PAL_ALSA)
    find_package(ALSA QUIET)
  endif()
  if(ALSA_FOUND)
    file(GLOB PAL_ALSA_MIDI_SOURCES "${PAL_ROOT_DIR}/native_midi/*.c")
    list(APPEND PAL_UNIX_PLATFORM_SOURCES
      ${PAL_ALSA_MIDI_SOURCES}
      "${PAL_ROOT_DIR}/unix/native_midi_alsa.c")
    list(APPEND PAL_UNIX_PLATFORM_LIBRARIES ALSA::ALSA)
  else()
    list(APPEND PAL_UNIX_PLATFORM_SOURCES
      "${PAL_ROOT_DIR}/unix/native_midi.cpp")
  endif()

  # FLTK launcher UI, when fltk-config/FLTK is available (fltk-config is
  # what unix/Makefile used, and it carries flags such as the cairo include
  # path that a plain find_package would miss).
  if(PAL_FLTK)
    find_program(FLTK_CONFIG fltk-config)
    if(FLTK_CONFIG)
      # fltk-config is what unix/Makefile used; ask it for every flag set
      # and merge whatever comes back (some FLTK packagings answer only
      # some of the queries).
      set(pal_fltk_cxx "")
      set(pal_fltk_link "")
      foreach(pal_fltk_query IN ITEMS --cxxflags --cflags --ldflags --libs)
        execute_process(COMMAND ${FLTK_CONFIG} ${pal_fltk_query}
          OUTPUT_VARIABLE pal_fltk_flag_out
          OUTPUT_STRIP_TRAILING_WHITESPACE
          ERROR_QUIET)
        message(STATUS "fltk-config ${pal_fltk_query}: ${pal_fltk_flag_out}")
        if(pal_fltk_query STREQUAL "--cxxflags" OR pal_fltk_query STREQUAL "--cflags")
          string(APPEND pal_fltk_cxx " ${pal_fltk_flag_out}")
        else()
          string(APPEND pal_fltk_link " ${pal_fltk_flag_out}")
        endif()
      endforeach()
      string(STRIP "${pal_fltk_cxx}" pal_fltk_cxx)
      string(STRIP "${pal_fltk_link}" pal_fltk_link)
    endif()
    if(pal_fltk_cxx OR pal_fltk_link)
      separate_arguments(pal_fltk_cxx NATIVE_COMMAND "${pal_fltk_cxx}")
      separate_arguments(pal_fltk_link NATIVE_COMMAND "${pal_fltk_link}")
      add_library(sdlpal-fltk INTERFACE)
      target_compile_options(sdlpal-fltk INTERFACE
        $<$<COMPILE_LANGUAGE:CXX>:${pal_fltk_cxx}>)
      # Link libraries rather than raw link options: they end up in the
      # right place on the link line for every generator.
      target_link_libraries(sdlpal-fltk INTERFACE ${pal_fltk_link})
      list(APPEND PAL_UNIX_PLATFORM_LIBRARIES sdlpal-fltk)
    elseif(TARGET FLTK::FLTK)
      list(APPEND PAL_UNIX_PLATFORM_LIBRARIES FLTK::FLTK)
    elseif(TARGET fltk::fltk)
      list(APPEND PAL_UNIX_PLATFORM_LIBRARIES fltk::fltk)
    else()
      list(APPEND PAL_UNIX_PLATFORM_DEFINES PAL_NO_LAUNCH_UI)
    endif()
  endif()
endif()

add_library(sdlpal-unix-obj OBJECT ${PAL_UNIX_PLATFORM_SOURCES})
pal_set_common_properties(sdlpal-unix-obj)
if(PAL_UNIX_PLATFORM_DEFINES)
  target_compile_definitions(sdlpal-unix-obj PRIVATE ${PAL_UNIX_PLATFORM_DEFINES})
endif()
target_link_libraries(sdlpal-unix-obj PUBLIC ${PAL_UNIX_PLATFORM_LIBRARIES})

add_executable(sdlpal)
# The C++ sources (rixplay.cpp, the adplug glue) pull in the C++ runtime,
# so the executable must be linked with the C++ compiler driver.
set_target_properties(sdlpal PROPERTIES LINKER_LANGUAGE CXX)
target_link_libraries(sdlpal PRIVATE
  sdlpal-core
  sdlpal-unix-obj
  SDL3::SDL3)
# The Xcode generator only runs the linker for a bundle target that has a
# compile phase of its own; give it one trivial translation unit.
if(APPLE)
  target_sources(sdlpal PRIVATE "${PAL_ROOT_DIR}/cmake/pal_bundle_main.c")
endif()

if(APPLE)
  # CMake substitutes ${MACOSX_BUNDLE_BUNDLE_NAME} and $-references at
  # generate time in a copy of the template, not in the source tree.
  configure_file("${PAL_ROOT_DIR}/macos/Info.plist"
    "${CMAKE_CURRENT_BINARY_DIR}/macos/Info.plist" @ONLY)
  set_target_properties(sdlpal PROPERTIES
    MACOSX_BUNDLE TRUE
    MACOSX_BUNDLE_BUNDLE_NAME "SDLPal"
    MACOSX_BUNDLE_GUI_IDENTIFIER "io.github.sdlpal"
    MACOSX_BUNDLE_INFO_PLIST "${CMAKE_CURRENT_BINARY_DIR}/macos/Info.plist"
    BUILD_WITH_INSTALL_RPATH TRUE
    INSTALL_RPATH "@loader_path/../Frameworks")
  set(PAL_ICON "${PAL_ROOT_DIR}/macos/sdlpal.icns")
  set_source_files_properties(${PAL_ICON} PROPERTIES
    MACOSX_PACKAGE_LOCATION "Resources")
  target_sources(sdlpal PRIVATE ${PAL_ICON})
  get_target_property(PAL_SDL3_TYPE SDL3::SDL3 TYPE)
  if(PAL_SDL3_TYPE STREQUAL "SHARED_LIBRARY")
    add_custom_command(TARGET sdlpal POST_BUILD
      COMMAND ${CMAKE_COMMAND} -E make_directory
        "$<TARGET_FILE_DIR:sdlpal>/../Frameworks"
      COMMAND ${CMAKE_COMMAND} -E copy_if_different
        "$<TARGET_FILE:SDL3::SDL3>"
        "$<TARGET_FILE_DIR:sdlpal>/../Frameworks/$<TARGET_FILE_NAME:SDL3::SDL3>")
  endif()
else()
  target_link_libraries(sdlpal PRIVATE GL m pthread)
  list(APPEND PAL_TESTS_EXTRA_LIBRARIES GL m pthread)
endif()

# Tests see the same platform objects and link libraries.
set(PAL_TESTS_EXTRA_LIBRARIES ${PAL_TESTS_EXTRA_LIBRARIES} ${PAL_UNIX_PLATFORM_LIBRARIES})
pal_add_tests(sdlpal-core sdlpal-unix-obj)
