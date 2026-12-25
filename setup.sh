#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODULES=(bash vim git tmux)
BACKUP_ROOT="${HOME}/.dotfiles-backup"
BACKUP_DIR=""

DRY_RUN=false
UNINSTALL=false

usage() {
    cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Symlink dotfiles from this repository into \$HOME, backing up any existing files.

Options:
  -n, --dry-run     Show what would be done without making changes
  -u, --uninstall   Remove symlinks that point into this repository
  -h, --help        Show this help message

Examples:
  ./setup.sh                  # Setup all dotfiles
  ./setup.sh --dry-run        # Preview changes without modifying \$HOME
  ./setup.sh --uninstall      # Unlink all managed dotfiles
EOF
}

log() {
    printf '%s\n' "$*"
}

warn() {
    printf 'WARNING: %s\n' "$*" >&2
}

run() {
    if [[ "$DRY_RUN" == true ]]; then
        printf '[dry-run] '
        printf '%q ' "$@"
        printf '\n'
    else
        "$@"
    fi
}

ensure_backup_dir() {
    if [[ -z "$BACKUP_DIR" ]]; then
        BACKUP_DIR="${BACKUP_ROOT}/$(date +%Y%m%d_%H%M%S)"
    fi
}

link_file() {
    local src="$1"
    local rel="$2"
    local dest="${HOME}/${rel}"
    local dest_dir
    dest_dir="$(dirname "$dest")"

    if [[ ! -s "$src" ]]; then
        log "  [skip] ${dest} (source file is empty)"
        return
    fi

    if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then
        log "  [skip] ${dest} (already linked)"
        return
    fi

    if [[ -e "$dest" || -L "$dest" ]]; then
        ensure_backup_dir
        local backup_path="${BACKUP_DIR}/${rel}"
        log "  [backup] ${dest} -> ${backup_path}"
        run mkdir -p "$(dirname "$backup_path")"
        run mv "$dest" "$backup_path"
    fi

    if [[ ! -d "$dest_dir" ]]; then
        run mkdir -p "$dest_dir"
    fi

    log "  [link] ${dest} -> ${src}"
    run ln -s "$src" "$dest"
}

unlink_file() {
    local src="$1"
    local rel="$2"
    local dest="${HOME}/${rel}"

    if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then
        log "  [unlink] ${dest}"
        run rm "$dest"
    else
        log "  [skip] ${dest} (not linked to this repo)"
    fi
}

process_module() {
    local module="$1"
    local module_dir="${DOTFILES_DIR}/${module}"

    if [[ ! -d "$module_dir" ]]; then
        warn "module directory not found: ${module_dir}"
        return 1
    fi

    log "Module: ${module}"

    while IFS= read -r -d '' src; do
        local rel="${src#"${module_dir}/"}"
        if [[ "$UNINSTALL" == true ]]; then
            unlink_file "$src" "$rel"
        else
            link_file "$src" "$rel"
        fi
    done < <(find "$module_dir" -type f -print0 | sort -z)
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -n|--dry-run)
            DRY_RUN=true
            shift
            ;;
        -u|--uninstall)
            UNINSTALL=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            printf 'Unknown option: %s\n\n' "$1" >&2
            usage >&2
            exit 1
            ;;
    esac
done

for module in "${MODULES[@]}"; do
    process_module "$module"
done

if [[ -n "$BACKUP_DIR" ]]; then
    log ""
    if [[ "$DRY_RUN" == true ]]; then
        log "[dry-run] Existing files would be backed up to: ${BACKUP_DIR}"
    else
        log "Existing files were backed up to: ${BACKUP_DIR}"
    fi
fi
