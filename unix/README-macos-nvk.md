# Running SDLPal on macOS through the NullMoth NVK Vulkan ICD

How to build SDLPal with the `unix` build system on macOS so that it renders
through **NVK**, the Vulkan driver that
[NullMoth](https://github.com/nullmoth/nvidia-macos-driver) installs for NVIDIA
cards on Apple Silicon and Intel Macs.

Neither SDL3 nor NVK needs to be modified. SDLPal needs two small things: a
one-line fix in `sdl_compat/sdl_compat.h` (a pre-existing bug that only shows up
when the macOS build compiles `native_midi.cpp`), and a launcher script that
points the Vulkan loader at the NVK ICD.

## Why this works at all

The interesting part of this setup is that neither side knows the other exists.
Neither the NullMoth repository nor SDL3 mentions the other:

* the NullMoth documentation and patches never mention SDL;
* SDL3's Cocoa Vulkan backend never mentions NVIDIA, Nouveau or NVK.

The two sides nevertheless meet, because each one accepts the other's
concession:

| | SDL3 | NullMoth / NVK |
| --- | --- | --- |
| macOS surface extension | accepts `VK_EXT_metal_surface` **and** `VK_MVK_macos_surface` | implements `VK_EXT_metal_surface`, but **not** the MoltenVK one |
| presentation | takes the surface as a `CAMetalLayer` | runs Mesa's Metal swapchain in software mode: render into a host-visible linear image, then copy into the layer's drawable |

`VK_EXT_metal_surface` is the Khronos extension that describes exactly this
surface: `VkMetalSurfaceCreateInfoEXT` carries a `pLayer`, so a Vulkan
implementation that owns Metal objects can hand one to the driver. SDL3
supports it because it has to work with Apple's own Metal-backed Vulkan
implementation; NullMoth implements it because it is the one macOS surface
extension that describes a `CAMetalLayer` without requiring MoltenVK. Neither
side had the other in mind.
The result is that a third-party Vulkan driver written for a different purpose
(here: running NVIDIA's GPU stack on a Mac) can present into a real macOS
window through SDL3 without either project knowing that the other exists. The
only thing needed at run time is pointing the loader at the right ICD.

The compromises are real, though, and they are the price of the meeting:

* **NVK's side**: the hardware path of Mesa's Metal swapchain binds a Metal
  texture to a `VkImage`, which only a Metal-native driver can do — a Vulkan
  driver cannot. NullMoth therefore uses the software path, so every frame
  costs one full-screen copy into the layer. Correct, but slower than a native
  Metal path.
* **SDL's side**: supporting `VK_EXT_metal_surface` on macOS means SDL3 has to
  carry `CAMetalLayer` plumbing of its own (`SDL_cocoametalview.m`) instead of
  letting MoltenVK's `vkCreateMacOSSurfaceMVK` do it. SDL2 never made that
  choice and only supports the MoltenVK extension, which is why SDLPal cannot
  use SDL2 here.

## What the driver gives us

NullMoth's NVK build includes a macOS window-system implementation. The patch
that adds it is `nvk/nvk-metal-wsi.patch` in the NullMoth repository; it

* declares `VK_EXT_metal_surface` in the instance's extension list,
* enables NVK's WSI platform code for that extension,
* selects Mesa's *software* presentation path, and
* adds `CoreGraphics` to the WSI frameworks.

The practical consequences:

* the Vulkan surface is a `CAMetalLayer`, created through
  `vkCreateMetalSurfaceEXT`;
* frames are rendered into a host-visible linear buffer and then copied into the
  layer, so presentation is correct but not as fast as a native Metal path;
* compute and offscreen rendering are unaffected by the copy.

NullMoth documents this in `docs/WINDOWS-PARITY.md`: window presentation is
proven to build, and the copy path is slower than a native one.

The driver also ships a switch that makes the Vulkan implementation visible to
ordinary applications:

```sh
sudo bash package/vulkan-for-apps.sh --install
```

That writes a loader manifest to `/usr/local/share/vulkan/icd.d/`, which is on
the loader's default search path, so no environment variable is needed
afterwards. The script can also install an x86_64 Khronos loader with
`--with-loader`.

## Why SDL3 is required

SDL2's macOS Vulkan backend can only create a surface through
`VK_MVK_macos_surface` (`vkCreateMacOSSurfaceMVK`), which is a MoltenVK
extension. NVK implements `VK_EXT_metal_surface` instead and does not implement
the MoltenVK one, so SDL2 cannot create a window surface against it. Enabling
`VK_MVK_macos_surface` on NVK fails with `VK_ERROR_EXTENSION_NOT_PRESENT`.

SDL3's Cocoa backend (`src/video/cocoa/SDL_cocoavulkan.m`) tries
`vkCreateMetalSurfaceEXT` first and only falls back to the MoltenVK entry
point, so it works with NVK as-is. The `unix` build already targets SDL3
(`SDL_CONFIG = pkg-config sdl3`, `-DUSE_SDL3=1`).

This is the one place where the difference between "a Vulkan driver" and "a
Vulkan driver that can open a macOS window" bites: both SDL2 and SDL3 speak
`VK_KHR_surface`, but the concrete surface type behind it is what differs.

## Which SDL renderer is used

SDLPal has two GPU paths:

| Path | Selected when | Backend on macOS |
| --- | --- | --- |
| `video_gpu.c` (SDL_GPU) | `EnableGPU=1`, `EnableGLSL=0`, scaling enabled | **Vulkan** (or Metal) |
| `video_glsl.c` (GLSL) | `EnableGLSL=1` | OpenGL |

`video_glsl.c` is built on raw OpenGL calls, so it cannot be used with a
Vulkan-only driver. The SDL_GPU path is the one that can, and it works on
Vulkan, Direct3D 12 and Metal.

**The GPU backend must be selected explicitly.** SDL3 tries the GPU backends in
the order Metal, Vulkan, Direct3D 12 and picks the first that starts, so
without a hint SDL3 would select Apple's Metal backend and the NVK ICD would
never be used. The hint is named `SDL_GPU_DRIVER` (not `SDL_HINT_GPU_DRIVER`,
which is the C macro, not the environment variable):

```sh
export SDL_GPU_DRIVER=vulkan
```

The window title reports the backend in use, for example
`Pal DOS [v3.0.2025.0616-35-gf4855538-dirty] (SDL_GPU: vulkan)`.

## Building

```sh
cd unix
PKG_CONFIG_PATH=$HOME/.local/lib/pkgconfig gmake
```

Requirements:

* **SDL3.** Install it with `cmake -S 3rd/SDL -B 3rd/SDL/build-nvk -G Ninja
  -DCMAKE_BUILD_TYPE=Release -DSDL_SHARED=ON -DSDL_VULKAN=ON
  -DCMAKE_INSTALL_PREFIX=$HOME/.local && ninja -C 3rd/SDL/build-nvk && ninja
  -C 3rd/SDL/build-nvk install`. SDL 3.2 or newer is needed, because the
  SDL_GPU renderer is only enabled from that version on (`common.h`: the
  `PAL_HAS_SDL_GPU` default requires `SDL_VERSION_ATLEAST(3,2,0)`).
* **GNU Make 4.** macOS ships make 3.81, which resolves the per-library
  pattern-specific variables in `unix/Makefile` differently, and the build then
  fails in `liboggvorbis` with `modes/floor_all.h: file not found`. Install GNU
  make (`brew install make`, or MacPorts' `gmake`) and use `gmake` instead of
  `make`.

## Running

```sh
cd unix
bash run.sh
```

`run.sh` sets:

| Variable | Value | Why |
| --- | --- | --- |
| `VK_ICD_FILENAMES` | `$NVK_DIR/nvk_icd.json` | points the loader at the NVK manifest |
| `VK_DRIVER_FILES` | same | the newer spelling of the same setting |
| `DYLD_LIBRARY_PATH` | `$HOME/.local/lib:$NVK_DIR` | finds `libSDL3.dylib` and the NVK library |
| `SDL_GPU_DRIVER` | `vulkan` | keeps SDL3 off the Metal backend |

`VK_ICD_FILENAMES` and `VK_DRIVER_FILES` must point at the **JSON manifest**;
pointing them at the `.dylib` makes the loader report "Found no drivers!".

### The configuration file

`run.sh` has to be run from the `unix` directory, and this matters:

* SDLPal looks for `sdlpal.cfg` relative to the **current directory**
  (`unix/pal_config.h` defines `PAL_PREFIX` as `"./"`, and `palcfg.c` opens
  `PAL_CONFIG_PREFIX "/sdlpal.cfg"`), not relative to the executable;
* the game data is then looked up under the `GamePath` from that file.

So `unix/sdlpal.cfg` has to exist and has to contain:

```ini
EnableGPU=1
GamePath=/Users/palxex/gst/sdlpal/resource/dos
```

`EnableGPU=1` is what turns the SDL_GPU path on at all — without it
`video.c` leaves `gfUseGPU` false and the game falls back to the SDL renderer,
which on macOS is the Metal backend. The title then carries no
`(SDL_GPU: ...)` suffix, which is the quickest way to tell that the Vulkan path
is not in use.

`unix/sdlpal.cfg` is not tracked by git; SDLPal writes one on first run from
that directory.

## Requirements and limits

* **x86_64 only.** NullMoth builds NVK and its loader for x86_64, so on Apple
  Silicon the game runs under Rosetta 2.
* **The whole driver must be installed.** NVK talks to the GPU through
  NullMoth's kexts, so the kexts, the GSP firmware and the OpenCore setup
  have to be in place; installing only the Vulkan library is not enough.
* **GPU support starts at Turing** (GTX 16, RTX 20/30/40/50).
* **Presentation is a copy.** Expect a lower frame rate than the native Metal
  path.

## Troubleshooting

* The title says `(SDL_GPU: metal)` — the hint did not reach SDL. Check that
  the variable is spelled `SDL_GPU_DRIVER`.
* The title has no `(SDL_GPU: ...)` suffix at all — `EnableGPU` is not set in
  the `sdlpal.cfg` of the directory the game was started from.
* `FATAL ERROR: File open error(2): fbp.mkf!` — the `GamePath` in that
  `sdlpal.cfg` does not point at the game data.
* `SDL_GPU is not available` in the log — the SDL_GPU path needs SDL 3.2 or
  newer and a Vulkan-capable loader; run the game with `LogLevel=9` and a
  `LogFileName` set to see the driver's own diagnostics.
* `Found no drivers!` from the loader — `VK_ICD_FILENAMES` points at the
  library instead of the manifest.
* `Vulkan for applications` is not installed — run
  `sudo bash package/vulkan-for-apps.sh --install` from the NullMoth
  repository, or keep using `VK_ICD_FILENAMES` as above.
