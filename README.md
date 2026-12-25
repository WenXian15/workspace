# Dotfiles

Personal Linux dotfiles and machine setup scripts.

## Structure

```text
.
├── install.sh          # Installs all needed tools/packages at once
├── setup.sh            # Symlinks all dotfiles into $HOME (with backups)
├── bash/
│   ├── .bashrc
│   ├── .bash_aliases
│   └── .inputrc
├── vim/
│   └── .vimrc
├── git/
│   ├── .gitconfig
│   └── .gitignore_global
└── tmux/
    └── .tmux.conf
```

## Usage

### 1. Install tools

Edit `PACKAGES` in `install.sh`, then run:

```bash
./install.sh
```

### 2. Setup dotfiles

Preview changes first:

```bash
./setup.sh --dry-run
```

Link all dotfiles:

```bash
./setup.sh
```

Remove symlinks created by this repo:

```bash
./setup.sh --uninstall
```

## Notes

- **Backups**: Any existing file in `$HOME` that would be replaced by `setup.sh` is moved to `~/.dotfiles-backup/<timestamp>/`.
- **Nested paths**: Adding files under subdirectories inside a module (e.g. `vim/.config/nvim/init.lua`) automatically creates parent directories and links them into `$HOME/.config/...`.
- **Machine-specific / secret settings**: Keep private or host-specific settings in untracked local files (e.g. `~/.bashrc.local`, `~/.gitconfig.local`) and source/include them from your tracked dotfiles.
