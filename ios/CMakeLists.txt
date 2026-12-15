#
# ios/CMakeLists.txt: the SDLPal iOS application, replacing
# ios/SDLPal/SDLPal.xcodeproj. Configure with the CMake iOS toolchain and
# the Xcode generator:
#
#   cmake -S . -B build-ios \
#         -DCMAKE_TOOLCHAIN_FILE=<cmake>/ios.toolchain.cmake \
#         -G Xcode -DPAL_BUNDLED_SDL3=ON
#
# ActionSheetPicker-3.0 is fetched from the git repository the old Podfile
# pinned, so no CocoaPods installation is needed any more.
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

set(PAL_IOS_DIR "${PAL_ROOT_DIR}/ios/SDLPal/SDLPal")

add_library(sdlpal-ios-obj OBJECT
  "${PAL_IOS_DIR}/SDLPal_AppDelegate.m"
  "${PAL_IOS_DIR}/SettingsTableViewController.m"
  "${PAL_IOS_DIR}/native_midi.m"
  "${PAL_IOS_DIR}/util.mm"
  "${PAL_ROOT_DIR}/native_midi/native_midi_common.c")
pal_set_common_properties(sdlpal-ios-obj)

# The commit is the one ios/SDLPal/Podfile.lock used to pin.
include(FetchContent)
FetchContent_Declare(ActionSheetPicker-3.0
  GIT_REPOSITORY https://github.com/arnoldxt/ActionSheetPicker-3.0
  GIT_TAG        ad21f8c8908665ee68623d4fee6c26baaa4cb0dd)
FetchContent_Populate(ActionSheetPicker-3.0)
# The source-directory variable is named after the lowercased declaration.
if(DEFINED actionsheetpicker-3.0_SOURCE_DIR)
  set(PAL_ASP_DIR "${actionsheetpicker-3.0_SOURCE_DIR}")
else()
  set(PAL_ASP_DIR "${ActionSheetPicker-3.0_SOURCE_DIR}")
endif()
if(NOT PAL_ASP_DIR OR NOT EXISTS "${PAL_ASP_DIR}/Pickers")
  message(FATAL_ERROR "ActionSheetPicker sources not found under '${PAL_ASP_DIR}'")
endif()
# The podspec compiles 'ActionSheetPicker.h' plus Pickers/*.{h,m}; the
# repository root also carries example projects, which are not part of it.
file(GLOB PAL_ASP_SOURCES "${PAL_ASP_DIR}/Pickers/*.m")
add_library(sdlpal-action-sheet-picker STATIC ${PAL_ASP_SOURCES})
target_include_directories(sdlpal-action-sheet-picker PUBLIC
  "${PAL_ASP_DIR}"
  "${PAL_ASP_DIR}/Pickers")
target_compile_options(sdlpal-action-sheet-picker PRIVATE -fobjc-arc)
target_link_libraries(sdlpal-ios-obj PUBLIC sdlpal-action-sheet-picker)

add_executable(sdlpal MACOSX_BUNDLE
  "${PAL_ROOT_DIR}/cmake/pal_bundle_main.c")
# Carries C++ sources (rixplay.cpp plus the adplug glue) and the
# ActionSheetPicker pod, so link with the C++ driver.
set_target_properties(sdlpal PROPERTIES LINKER_LANGUAGE CXX)
target_link_libraries(sdlpal PRIVATE
  sdlpal-core
  sdlpal-ios-obj
  SDL3::SDL3
  "-framework Foundation"
  "-framework UIKit"
  "-framework AVFoundation"
  "-framework AudioToolbox"
  "-framework CoreMIDI"
  "-framework CoreGraphics"
  "-framework QuartzCore"
  "-framework CoreImage"
  # The core carries C++ sources; libc++ has to be there explicitly.
  c++)

set_target_properties(sdlpal PROPERTIES
  MACOSX_BUNDLE_INFO_PLIST "${PAL_IOS_DIR}/SDLPal-Info.plist"
  XCODE_ATTRIBUTE_CODE_SIGN_ENTITLEMENTS "${PAL_IOS_DIR}/sdlpal.entitlements"
  XCODE_ATTRIBUTE_CODE_SIGN_STYLE "Automatic"
  XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED "NO"
  XCODE_ATTRIBUTE_PRODUCT_BUNDLE_IDENTIFIER "io.github.sdlpal"
  BUILD_WITH_INSTALL_RPATH TRUE
  INSTALL_RPATH "@executable_path/Frameworks")

# Bundle resources, mirroring what the old Xcode project shipped: the asset
# catalog (the Xcode generator compiles .xcassets itself with actool), the
# localizations and the legacy launch icon.
set(PAL_IOS_RESOURCES
  "${PAL_IOS_DIR}/Assets.xcassets"
  "${PAL_IOS_DIR}/Icon.png")
# The localizations must keep their directory layout inside the bundle.
foreach(pal_lproj IN ITEMS Base zh-Hans zh-Hant)
  set_source_files_properties("${PAL_IOS_DIR}/${pal_lproj}.lproj/Localizable.strings"
    PROPERTIES MACOSX_PACKAGE_LOCATION "Resources/${pal_lproj}.lproj")
  list(APPEND PAL_IOS_RESOURCES "${PAL_IOS_DIR}/${pal_lproj}.lproj/Localizable.strings")
endforeach()
target_sources(sdlpal PRIVATE ${PAL_IOS_RESOURCES})
