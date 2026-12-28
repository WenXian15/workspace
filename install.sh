#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOCAL_BIN="${HOME}/.local/bin"
VIM_PACK_DIR="${HOME}/.vim/pack/plugins/start"
OFFLINE_BINS_DIR="${SCRIPT_DIR}/offline-bins"
OFFLINE_VIM_DIR="${SCRIPT_DIR}/offline-vim-plugins"

# 1. System & EDA packages (installed via apt-get in online mode)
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

usage() {
    cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Install system/EDA packages and latest upstream CLI binaries.

Options:
  (no options)           Install apt packages and latest upstream binaries into ~/.local/bin
  --pack [OUTPUT_FILE]   Bundle repo (without .git) + latest upstream binaries into a tar.gz
                         (default: ./dotfiles-offline.tar.gz)
  --offline              Install bundled binaries from ./offline-bins into ~/.local/bin
                         (no internet and no sudo required)
  -h, --help             Show this help message
EOF
}

# Detect architecture for GitHub release assets
detect_arch() {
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
}

# Fetch the latest GitHub release tarball and install the binary into TARGET_BIN
install_github_tarball() {
    local repo="$1"
    local asset_regex="$2"
    local bin_name="$3"

    echo "==> Downloading latest ${bin_name} from ${repo}..."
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

    curl -fsSL "$url" | tar -xz -C "$tmp_dir"

    local bin_path
    bin_path="$(find "$tmp_dir" -type f -name "$bin_name" | head -n1)"
    if [[ -z "$bin_path" ]]; then
        rm -rf "$tmp_dir"
        echo "ERROR: Binary '${bin_name}' not found inside archive from ${url}" >&2
        return 1
    fi

    install -m 755 "$bin_path" "${TARGET_BIN}/${bin_name}"
    rm -rf "$tmp_dir"
    echo "    Installed ${TARGET_BIN}/${bin_name}"
}

# 2. Latest upstream CLI binaries (shared by online install and --pack)
install_upstream_tools() {
    detect_arch
    mkdir -p "$TARGET_BIN"
    install_github_tarball "junegunn/fzf" "linux_${ARCH_GO}\.tar\.gz" "fzf"
    install_github_tarball "ajeetdsouza/zoxide" "${ARCH_GNU}-unknown-linux-musl\.tar\.gz" "zoxide"
    install_github_tarball "starship/starship" "starship-${ARCH_GNU}-unknown-linux-musl\.tar\.gz" "starship"
    install_github_tarball "BurntSushi/ripgrep" "${ARCH_GNU}-unknown-linux-musl\.tar\.gz" "rg"
    install_github_tarball "sharkdp/fd" "${ARCH_GNU}-unknown-linux-musl\.tar\.gz" "fd"
    # Optional extras (uncomment to include):
    # install_github_tarball "jesseduffield/lazygit" "Linux_${ARCH_GNU}\.tar\.gz" "lazygit"
}

# Fetch a Vim plugin archive from GitHub into TARGET_VIM_PACK (without .git)
install_github_vim_plugin() {
    local repo="$1"
    local branch="${2:-master}"
    local name
    name="$(basename "$repo")"
    local dest="${TARGET_VIM_PACK}/${name}"
    local url="https://github.com/${repo}/archive/refs/heads/${branch}.tar.gz"

    echo "==> Downloading latest Vim plugin ${name} from ${repo}..."
    local tmp_dir
    tmp_dir="$(mktemp -d)"

    curl -fsSL "$url" | tar -xz --strip-components=1 -C "$tmp_dir"
    rm -rf "$dest"
    mv "$tmp_dir" "$dest"

    if [[ -d "${dest}/doc" ]] && command -v vim >/dev/null 2>&1; then
        vim -u NONE -N -es -c "helptags ${dest}/doc" -c 'quit' 2>/dev/null || true
    fi
    echo "    Installed ${dest}"
}

# 3. Vim plugins (installed as Vim 8+ native packages; shared by online install and --pack)
install_vim_plugins() {
    mkdir -p "$TARGET_VIM_PACK"
    install_github_vim_plugin "tpope/vim-fugitive" "master"
}

run_online() {
    echo "==> Installing apt packages..."
    if [[ ${#APT_PACKAGES[@]} -gt 0 ]]; then
        sudo apt-get update
        sudo apt-get install -y "${APT_PACKAGES[@]}"
    fi

    TARGET_BIN="$LOCAL_BIN"
    install_upstream_tools

    TARGET_VIM_PACK="$VIM_PACK_DIR"
    install_vim_plugins

    echo ""
    echo "Done! Ensure ${LOCAL_BIN} is on your PATH (handled by bash/.bashrc)."
}

run_pack() {
    local out_file="${1:-./dotfiles-offline.tar.gz}"
    local out_dir out_abs
    out_dir="$(cd "$(dirname "$out_file")" && pwd)"
    out_abs="${out_dir}/$(basename "$out_file")"

    STAGE_DIR="$(mktemp -d)"
    trap '[[ -n "${STAGE_DIR:-}" ]] && rm -rf "$STAGE_DIR"' EXIT

    mkdir -p "${STAGE_DIR}/workspace"
    tar --exclude='.git' --exclude='offline-bins' --exclude='offline-vim-plugins' --exclude='*.tar.gz' \
        -cf - -C "$SCRIPT_DIR" . | tar -xf - -C "${STAGE_DIR}/workspace"

    TARGET_BIN="${STAGE_DIR}/workspace/offline-bins"
    install_upstream_tools

    TARGET_VIM_PACK="${STAGE_DIR}/workspace/offline-vim-plugins"
    install_vim_plugins

    tar -czf "$out_abs" -C "$STAGE_DIR" workspace

    echo ""
    echo "Created air-gap bundle: ${out_abs}"
    echo ""
    echo "On the air-gapped machine, run:"
    echo "  tar -xzf $(basename "$out_abs") -C ~"
    echo "  ~/workspace/install.sh --offline"
    echo "  ~/workspace/setup.sh"
    echo "  exec bash"
}

run_offline() {
    if [[ ! -d "$OFFLINE_BINS_DIR" ]]; then
        echo "ERROR: ${OFFLINE_BINS_DIR} not found. Pack a bundle first with: ./install.sh --pack" >&2
        exit 1
    fi

    mkdir -p "$LOCAL_BIN"
    local count=0
    while IFS= read -r -d '' bin; do
        local name
        name="$(basename "$bin")"
        install -m 755 "$bin" "${LOCAL_BIN}/${name}"
        echo "    Installed ${LOCAL_BIN}/${name}"
        count=$((count + 1))
    done < <(find "$OFFLINE_BINS_DIR" -maxdepth 1 -type f -print0 | sort -z)

    if [[ "$count" -eq 0 ]]; then
        echo "WARNING: No binaries found in ${OFFLINE_BINS_DIR}" >&2
        exit 1
    fi

    local vim_count=0
    if [[ -d "$OFFLINE_VIM_DIR" ]]; then
        mkdir -p "$VIM_PACK_DIR"
        while IFS= read -r -d '' plugin_dir; do
            local name dest
            name="$(basename "$plugin_dir")"
            dest="${VIM_PACK_DIR}/${name}"
            rm -rf "$dest"
            cp -r "$plugin_dir" "$dest"
            if [[ -d "${dest}/doc" ]] && command -v vim >/dev/null 2>&1; then
                vim -u NONE -N -es -c "helptags ${dest}/doc" -c 'quit' 2>/dev/null || true
            fi
            echo "    Installed ${dest}"
            vim_count=$((vim_count + 1))
        done < <(find "$OFFLINE_VIM_DIR" -mindepth 1 -maxdepth 1 -type d -print0 | sort -z)
    fi

    echo ""
    echo "Installed ${count} offline binaries into ${LOCAL_BIN} and ${vim_count} Vim plugin(s) into ${VIM_PACK_DIR}."
    echo "Next: run ${SCRIPT_DIR}/setup.sh && exec bash"
}

case "${1:-}" in
    "")
        run_online
        ;;
    --pack)
        if [[ $# -gt 2 ]]; then
            usage >&2
            exit 1
        fi
        run_pack "${2:-}"
        ;;
    --offline)
        if [[ $# -gt 1 ]]; then
            usage >&2
            exit 1
        fi
        run_offline
        ;;
    -h|--help)
        usage
        exit 0
        ;;
    *)
        echo "Unknown option: $1" >&2
        echo "" >&2
        usage >&2
        exit 1
        ;;
esac
