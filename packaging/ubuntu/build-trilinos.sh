#!/usr/bin/env bash
# Builds the static, serial Trilinos that gets linked into the Xyce binary.
# Usage: build-trilinos.sh [install-prefix]
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$here/../.." && pwd)"
work="${WORK_DIR:-$repo/build}"
prefix="${1:-$work/trilinos-install}"
jobs="${JOBS:-$(nproc)}"
# shellcheck source=versions.env
source "$here/versions.env"

if [ -f "$prefix/.complete-$TRILINOS_COMMIT" ]; then
  echo "Trilinos $TRILINOS_TAG is already installed in $prefix"
  exit 0
fi

src="$work/trilinos-src"
if [ "$(git -C "$src" rev-parse HEAD 2>/dev/null || true)" != "$TRILINOS_COMMIT" ]; then
  rm -rf "$src"
  git init -q "$src"
  git -C "$src" fetch -q --depth 1 https://github.com/trilinos/Trilinos.git "$TRILINOS_COMMIT"
  git -C "$src" checkout -q --detach FETCH_HEAD
fi

# Use the compiler cache if it is installed.
launcher=()
if command -v ccache >/dev/null; then
  launcher=(-D CMAKE_C_COMPILER_LAUNCHER=ccache -D CMAKE_CXX_COMPILER_LAUNCHER=ccache)
fi

rm -rf "$prefix"
cmake -G Ninja -S "$src" -B "$work/trilinos-build" \
  -C "$repo/cmake/trilinos/trilinos-base.cmake" \
  -D CMAKE_BUILD_TYPE=Release \
  -D CMAKE_INSTALL_PREFIX="$prefix" \
  -D BUILD_SHARED_LIBS=OFF \
  -D AMD_INCLUDE_DIRS=/usr/include/suitesparse \
  "${launcher[@]}"
cmake --build "$work/trilinos-build" -j "$jobs"
cmake --install "$work/trilinos-build" >/dev/null
touch "$prefix/.complete-$TRILINOS_COMMIT"
