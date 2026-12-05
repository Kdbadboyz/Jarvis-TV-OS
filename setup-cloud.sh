#!/usr/bin/env bash
set -euo pipefail

# The Debian Cloud image supplies Qt and the other X11 dependencies.
if ! command -v xinput >/dev/null; then
    apt=(apt-get)
    if (( EUID != 0 )); then
        apt=(sudo -n apt-get)
    fi
    "${apt[@]}" update
    "${apt[@]}" install -y --no-install-recommends xinput
fi
command -v xinput >/dev/null
