#!/bin/bash
# run.sh: start SDLPal on the NullMoth NVK Vulkan ICD.
#
# The NVK driver that NullMoth installs is a Vulkan driver, so the Vulkan
# loader has to be told where its manifest is, and SDL3 has to be told to use
# the Vulkan GPU backend instead of the system's Metal one.
#
# Usage: bash run.sh [-- <sdlpal options>]
#
# Run it from this directory: SDLPal looks for sdlpal.cfg and for the game data
# relative to the current directory, and sdlpal.cfg has to carry EnableGPU=1
# for the Vulkan path to be used at all.

set -e
cd "$(dirname "$0")"

NVK_DIR=${NVK_DIR:-/Library/GPUBundles/nvmtl}
SDL_PREFIX=${SDL_PREFIX:-$HOME/.local}

export VK_ICD_FILENAMES="$NVK_DIR/nvk_icd.json"
export VK_DRIVER_FILES="$NVK_DIR/nvk_icd.json"
export DYLD_LIBRARY_PATH="$SDL_PREFIX/lib:$NVK_DIR:${DYLD_LIBRARY_PATH:-}"

# SDL3 tries the GPU backends in the order Metal, Vulkan, Direct3D 12 and picks
# the first that starts, so without this hint it would select Apple's Metal
# backend and never touch the NVK ICD.  The variable is named SDL_GPU_DRIVER;
# SDL_HINT_GPU_DRIVER is the C macro, not the environment variable.
export SDL_GPU_DRIVER=vulkan

exec ./sdlpal "$@"
