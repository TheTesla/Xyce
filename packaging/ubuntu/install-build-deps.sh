#!/usr/bin/env bash
# Installs everything needed to build the Xyce package on Ubuntu 24.04.
set -euo pipefail

SUDO=""
if [ "$(id -u)" -ne 0 ]; then SUDO="sudo"; fi

$SUDO apt-get update
$SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  bison \
  ca-certificates \
  ccache \
  cmake \
  dpkg-dev \
  file \
  flex \
  g++ \
  gcc \
  gfortran \
  git \
  libblas-dev \
  libfftw3-dev \
  libfl-dev \
  liblapack-dev \
  libsuitesparse-dev \
  ninja-build \
  pkg-config
