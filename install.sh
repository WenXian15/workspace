#!/usr/bin/env bash
set -euo pipefail

# Add packages to install here
PACKAGES=(
    # git
    # vim
    # tmux
    # curl
)

if [[ ${#PACKAGES[@]} -eq 0 ]]; then
    echo "No packages configured in $(basename "$0") yet."
    exit 0
fi

sudo apt-get update
sudo apt-get install -y "${PACKAGES[@]}"
