#!/usr/bin/env bash
set -euo pipefail

LOCAL_BIN="${HOME}/.local/bin"

# 1. System & EDA packages (installed via apt-get)
APT_PACKAGES=(
    git
    vim
    tmux
    curl
    tar
    verilator
    gtkwave
    # jq
    # htop
    # build-essential
)

# Detect architecture for GitHub release assets
case "$(uname -m)" in
    x86_64|amd64)
        ARCH_GO="amd64"
        ARCH_GNU="x86_64"
        ;;
    aarch64|arm64)
        ARCH_GO="arm64"
        ARCH_GNU="aarch64"
        ;;
    *)
        echo "Unsupported architecture: $(uname -m)" >&2
        exit 1
        ;;
esac

# Fetch the latest GitHub release tarball and install the binary into ~/.local/bin
install_github_tarball() {
    local repo="$1"
    local asset_regex="$2"
    local bin_name="$3"

    echo "==> Installing latest ${bin_name} from ${repo}..."
    local url
    url="$(curl -fsSL "https://api.github.com/repos/${repo}/releases/latest" \
        | grep -oE "https://github\.com/${repo}/releases/download/[^\"]+${asset_regex}" \
        | head -n1)"

    if [[ -z "$url" ]]; then
        echo "ERROR: Could not find release asset matching '${asset_regex}' for ${repo}" >&2
        return 1
    fi

    local tmp_dir
    tmp_dir="$(mktemp -d)"
    trap 'rm -rf "$tmp_dir"' RETURN

    curl -fsSL "$url" | tar -xz -C "$tmp_dir"

    local bin_path
    bin_path="$(find "$tmp_dir" -type f -name "$bin_name" | head -n1)"
    if [[ -z "$bin_path" ]]; then
        echo "ERROR: Binary '${bin_name}' not found inside archive from ${url}" >&2
        return 1
    fi

    install -m 755 "$bin_path" "${LOCAL_BIN}/${bin_name}"
    echo "    Installed ${LOCAL_BIN}/${bin_name}"
}

echo "==> Installing apt packages..."
if [[ ${#APT_PACKAGES[@]} -gt 0 ]]; then
    sudo apt-get update
    sudo apt-get install -y "${APT_PACKAGES[@]}"
fi

mkdir -p "$LOCAL_BIN"

# 2. Latest upstream CLI binaries (installed into ~/.local/bin)
install_github_tarball "junegunn/fzf" "linux_${ARCH_GO}\.tar\.gz" "fzf"
install_github_tarball "ajeetdsouza/zoxide" "${ARCH_GNU}-unknown-linux-musl\.tar\.gz" "zoxide"
install_github_tarball "starship/starship" "starship-${ARCH_GNU}-unknown-linux-musl\.tar\.gz" "starship"
install_github_tarball "BurntSushi/ripgrep" "${ARCH_GNU}-unknown-linux-musl\.tar\.gz" "rg"
install_github_tarball "sharkdp/fd" "${ARCH_GNU}-unknown-linux-musl\.tar\.gz" "fd"
# Optional extras (uncomment to include):
# install_github_tarball "jesseduffield/lazygit" "Linux_${ARCH_GNU}\.tar\.gz" "lazygit"

echo ""
echo "Done! Ensure ${LOCAL_BIN} is on your PATH (handled by bash/.bashrc)."
