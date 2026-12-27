#!/usr/bin/env bash
# Builds Xyce and wraps it into a Debian package for the running Ubuntu release.
# Runtime dependencies are read from the finished binary, so that
# "apt install ./xyce_*.deb" pulls in everything that is needed.
#
# Usage: build-deb.sh [output-directory]
# Environment: PACKAGE_VERSION, WORK_DIR, TRILINOS_PREFIX, JOBS
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$here/../.." && pwd)"
work="${WORK_DIR:-$repo/build}"
mkdir -p "$work" "${1:-$work/deb}"
out="$(cd "${1:-$work/deb}" && pwd)"
trilinos="${TRILINOS_PREFIX:-$work/trilinos-install}"
jobs="${JOBS:-$(nproc)}"
# shellcheck source=versions.env
source "$here/versions.env"

if [ -z "${PACKAGE_VERSION:-}" ]; then
  base="$(sed -nE 's/^project\(Xyce VERSION ([0-9.]+).*/\1/p' "$repo/CMakeLists.txt")"
  [ -n "$base" ] || { echo "Cannot read the Xyce version from CMakeLists.txt" >&2; exit 1; }
  # "~" sorts before the plain version, so the final release replaces snapshots.
  PACKAGE_VERSION="$base~git$(TZ=UTC git -C "$repo" log -1 --date=format-local:%Y%m%d%H%M --format=%cd).$(git -C "$repo" rev-parse --short=7 HEAD)"
fi
dpkg --validate-version "$PACKAGE_VERSION"
arch="$(dpkg --print-architecture)"

launcher=()
if command -v ccache >/dev/null; then
  launcher=(-D CMAKE_C_COMPILER_LAUNCHER=ccache -D CMAKE_CXX_COMPILER_LAUNCHER=ccache)
fi

cmake -G Ninja -S "$repo" -B "$work/xyce-build" \
  -D CMAKE_BUILD_TYPE=Release \
  -D CMAKE_SKIP_RPATH=ON \
  -D BUILD_SHARED_LIBS=OFF \
  -D BUILD_TESTING=OFF \
  -D Xyce_TEST_BINARIES=OFF \
  -D Xyce_USE_FFT=ON \
  -D Xyce_USE_FFTW=ON \
  -D Trilinos_ROOT="$trilinos" \
  "${launcher[@]}"
cmake --build "$work/xyce-build" -j "$jobs" --target Xyce

stage="$work/deb-stage"
root="$stage/xyce"
rm -rf "$stage"
install -D -m 0755 -s "$work/xyce-build/src/Xyce" "$root/usr/bin/Xyce"

docs="$root/usr/share/doc/xyce"
install -D -m 0644 "$repo/README.md" "$docs/README.md"
mkdir "$docs/licenses"
for license in "$repo"/doc/Common_Guide_Files/licenses/*.txt; do
  case "$(basename "$license")" in
    Intel_MKL_*|OpenMPI_*) ;; # not part of this build
    *) install -m 0644 "$license" "$docs/licenses/" ;;
  esac
done
cat > "$docs/copyright" <<COPYRIGHT
Xyce(TM) Parallel Electrical Simulator
Source: https://github.com/Xyce/Xyce

License: GPL-3+
On Ubuntu the full text is in /usr/share/common-licenses/GPL-3.

The binary also contains Trilinos ($TRILINOS_TAG) and several compact device
models. Their licenses are in /usr/share/doc/xyce/licenses.
COPYRIGHT
chmod 0644 "$docs/copyright"

# dpkg-shlibdeps insists on a debian/control file in the current directory.
mkdir "$stage/debian"
printf 'Source: xyce\n\nPackage: xyce\nArchitecture: any\n' > "$stage/debian/control"
depends="$(cd "$stage" && dpkg-shlibdeps -O -e xyce/usr/bin/Xyce | sed -n 's/^shlibs:Depends=//p')"
[ -n "$depends" ] || { echo "No runtime dependencies found" >&2; exit 1; }

mkdir "$root/DEBIAN"
cat > "$root/DEBIAN/control" <<CONTROL
Package: xyce
Version: $PACKAGE_VERSION
Architecture: $arch
Maintainer: ${PACKAGE_MAINTAINER:-Xyce package builder <noreply@github.com>}
Installed-Size: $(du -k -s --apparent-size "$root/usr" | cut -f1)
Depends: $depends
Section: electronics
Priority: optional
Homepage: https://xyce.sandia.gov
Description: SPICE-compatible analog circuit simulator
 Xyce is an analog circuit simulator developed at Sandia National
 Laboratories. It reads SPICE-like netlists and supports DC, transient, AC,
 noise and harmonic balance analysis.
 .
 This is the serial build (without MPI).
CONTROL

deb="$out/xyce_${PACKAGE_VERSION}_${arch}.deb"
dpkg-deb --root-owner-group --build "$root" "$deb"
dpkg-deb --info "$deb"
