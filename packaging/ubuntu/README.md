# Xyce package for Ubuntu 24.04

The workflow `.github/workflows/ubuntu-package.yml` builds a Debian package
(`amd64`, serial build without MPI) and installs it on a clean Ubuntu 24.04 to
test it.

## Install

```sh
wget https://github.com/TheTesla/Xyce/releases/download/ubuntu-24.04-latest/xyce_ubuntu24.04_amd64.deb
sudo apt install ./xyce_ubuntu24.04_amd64.deb
Xyce circuit.cir
```

`apt` installs all dependencies. Trilinos is linked into the binary, because
Ubuntu 24.04 has no suitable package. To uninstall, run `sudo apt remove xyce`.

## Where the packages end up

| Event | Result |
| :--- | :--- |
| Push to any branch, pull request | Artifact `xyce-ubuntu24.04-deb` of the workflow run |
| Push to the default branch | Also replaces the files of the release `ubuntu-24.04-latest` |
| Push of a tag `v*`, such as `v7.12.0` | Also creates a permanent release with that version |

The first run builds Trilinos, which takes most of the time. Later runs take it
from the cache until `versions.env`, `build-trilinos.sh` or
`cmake/trilinos/trilinos-base.cmake` changes.

GitHub disables workflows in forks: enable them once on the **Actions** tab.

## Build locally

On Ubuntu 24.04, from the top of the repository:

```sh
packaging/ubuntu/install-build-deps.sh
packaging/ubuntu/build-trilinos.sh
packaging/ubuntu/build-deb.sh                           # result: build/deb/*.deb
packaging/ubuntu/smoke-test.sh build/xyce-build/src/Xyce
```
