#
# PALWinCompat.cmake: VC-LTL / YY-Thunks support for the MSVC build.
#
# These are NuGet packages that the old MSVC solution pulled in, and the
# solution's NuGet integration imported them for the MSVC projects. They
# are built for that toolchain: the YY-Thunks object also carries the uuid
# constants, which would clash with MinGW's libuuid.a, so the MinGW build
# does not use them:
#
#   * VC-LTL   redirects the CRT headers and libraries to its own
#              TargetPlatform/<version> tree, so the executable only needs
#              msvcrt.dll at run time;
#   * YY-Thunks links one prebuilt object implementing the newer Win32 APIs
#              for a given minimum Windows version.
#
# The version each of them picks is driven by the Windows target platform
# minimum version (WindowsTargetPlatformMinVersion in MSBuild), which this
# module mirrors. When nothing is requested they default to the packages'
# own defaults: VC-LTL 6.0.6000.0 (Vista) and the matching YY-Thunks
# object.
#
# The packages are looked up in ${PAL_ROOT_DIR}/packages first (where a
# "nuget restore win32\\sdlpal.sln" of the old layout left them) and then
# in PAL_WINCOMPAT_DIR. They can be restored explicitly with:
#
#   nuget install VC-LTL   -Version 5.3.1 -OutputDirectory packages
#   nuget install YY-Thunks -Version 1.2.3 -OutputDirectory packages
#
# Copyright (c) 2024-2026, SDLPAL development team.
# Licensed under the GPL v3; see the project for details.
#

# VC-LTL ships one CRT implementation per Windows version, but the two
# oldest are all we need: the package's lowest supported versions are
# Windows XP (5.1.2600.0 for Win32) and the matching x64 one (5.2.3790.0).
# Anything older than that is not supported by the package itself.
#
# The MSBuild rules pick a version by comparing the requested minimum
# against these boundaries; picking the oldest supported one instead is
# the compatible choice and needs no version table.
if(CMAKE_SIZEOF_VOID_P EQUAL 8)
  set(PAL_WINCOMPAT_VCLTL_VERSION "5.2.3790.0")
  set(PAL_WINCOMPAT_YY_VERSION "WinXP")
  set(_vcltl_plat "x64")
  set(_yy_plat "x64")
else()
  set(PAL_WINCOMPAT_VCLTL_VERSION "5.1.2600.0")
  set(PAL_WINCOMPAT_YY_VERSION "WinXP")
  set(_vcltl_plat "Win32")
  set(_yy_plat "x86")
endif()

# pal_wincompat_find_package(<name> <version> <root-out>)
#
# Finds a NuGet package directory "<name>/<version>" under one of the
# candidate roots.
function(pal_wincompat_find_package _name _version _out)
  set(_dirs
    "${PAL_ROOT_DIR}/packages"
    "${PAL_WINCOMPAT_DIR}"
    "${CMAKE_CURRENT_SOURCE_DIR}/packages")
  foreach(_dir IN LISTS _dirs)
    if(_dir AND EXISTS "${_dir}/${_name}/${_version}/build")
      set("${_out}" "${_dir}/${_name}/${_version}/build" PARENT_SCOPE)
      return()
    endif()
  endforeach()
endfunction()

# pal_apply_win_compat(<target>)
#
# Applies the VC-LTL and YY-Thunks settings to <target>, mirroring what the
# solution's NuGet integration did for every project.
function(pal_apply_win_compat _target)
  pal_wincompat_find_package("VC-LTL" "5.3.1" _vcltl)
  if(NOT _vcltl)
    message(STATUS "VC-LTL: not found (restore the NuGet package to enable old-Windows CRT)")
    return()
  endif()

  set(_ltl_include "${_vcltl}/native/TargetPlatform/header"
      "${_vcltl}/native/TargetPlatform/${PAL_WINCOMPAT_VCLTL_VERSION}/header")
  set(_ltl_library "${_vcltl}/native/TargetPlatform/${PAL_WINCOMPAT_VCLTL_VERSION}/lib/${_vcltl_plat}")

  if(NOT EXISTS "${_ltl_library}")
    message(STATUS "VC-LTL: no libraries for version ${PAL_WINCOMPAT_VCLTL_VERSION} (${_vcltl_plat}); disabled")
    return()
  endif()

  # The CRT headers and libraries of the chosen platform must come first.
  target_include_directories(${_target} SYSTEM BEFORE PRIVATE ${_ltl_include})
  target_link_directories(${_target} BEFORE PRIVATE ${_ltl_library})
  # Its headers key off this macro to declare the CRT the VC-LTL way; the
  # package's .props sets the same two for every MSBuild project.
  target_compile_definitions(${_target} PRIVATE _Build_By_LTL=1 _LTL_Core_Version=5)
  # The VC-LTL libs redefine the whole CRT, so link them explicitly and
  # keep the linker away from the ones that come with the toolchain. The
  # "lib" prefixed ones are the static flavours, so the executable does
  # not need ucrtbase.dll either.
  target_link_libraries(${_target} PRIVATE
    "${_ltl_library}/libucrt.lib"
    "${_ltl_library}/libvcruntime.lib")
  target_link_options(${_target} PRIVATE
    "/NODEFAULTLIB:libucrt.lib;/NODEFAULTLIB:libvcruntime.lib;/NODEFAULTLIB:ucrt.lib;/NODEFAULTLIB:vcruntime.lib")
  message(STATUS "VC-LTL: ${PAL_WINCOMPAT_VCLTL_VERSION} (${_vcltl_plat})")

  pal_wincompat_find_package("YY-Thunks" "1.2.3" _yy)
  if(_yy)
    set(_yy_obj "${_yy}/native/objs/${_yy_plat}/YY_Thunks_for_${PAL_WINCOMPAT_YY_VERSION}.obj")
    if(EXISTS "${_yy_obj}")
      # The object defines the symbols the SOURCE code referenced but the
      # old system's DLLs do not export, so nothing is needed on the
      # compiler side — only the object on the link line.
      target_link_libraries(${_target} PRIVATE "${_yy_obj}")
      message(STATUS "YY-Thunks: ${PAL_WINCOMPAT_YY_VERSION}")
    else()
      message(WARNING "YY-Thunks object for ${PAL_WINCOMPAT_YY_VERSION} not found")
    endif()
  endif()
endfunction()
