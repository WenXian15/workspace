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
│   ├── .bash_plugins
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

Edit `APT_PACKAGES` or the GitHub release entries in `install.sh`, then run:

```bash
./install.sh
```

This installs base/EDA packages via `apt-get`, pulls the latest upstream CLI binaries (`fzf`, `zoxide`, `starship`, `rg`, `fd`) into `~/.local/bin`, and installs Vim plugins (`vim-fugitive`) into `~/.vim/pack/plugins/start/`. Re-run `./install.sh` anytime to update them to the newest release.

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

### 3. Air-gapped machine deployment

On an **online** machine, pack the repo (excluding `.git`) and latest static binaries into one bundle:

```bash
./install.sh --pack
```

Transfer `dotfiles-offline.tar.gz` to the air-gapped machine, then run (no internet or `sudo` needed):

```bash
tar -xzf dotfiles-offline.tar.gz -C ~
~/workspace/install.sh --offline
~/workspace/setup.sh
exec bash
```

## Notes

- **Backups**: Any existing file in `$HOME` that would be replaced by `setup.sh` is moved to `~/.dotfiles-backup/<timestamp>/`.
- **Empty placeholders**: `setup.sh` skips 0-byte placeholder files so they won't overwrite your existing configs before you populate them.
- **Nested paths**: Adding files under subdirectories inside a module (e.g. `vim/.config/nvim/init.lua`) automatically creates parent directories and links them into `$HOME/.config/...`.
- **Machine-specific / secret settings**: Keep private or host-specific settings in untracked local files (e.g. `~/.bashrc.local`, `~/.gitconfig.local`) and source/include them from your tracked dotfiles.

## Shortcuts & Plugin Reference

### `fzf`
| Shortcut | Action |
|---|---|
| `Ctrl+R` | Fuzzy-search command history |
| `Ctrl+T` | Fuzzy-pick file(s) and paste path at cursor (uses `fd`) |
| `Alt+C` | Fuzzy `cd` into a subdirectory under current folder (uses `fd`) |
| `**<Tab>` | Fuzzy completion (e.g. `vim **<Tab>`, `cd **<Tab>`, `kill -9 **<Tab>`) |

Inside an `fzf` popup: `Up`/`Down` (or `Ctrl+P`/`Ctrl+N`) to move, `Tab` to multi-select, `Enter` to confirm, `Esc`/`Ctrl+C` to cancel.

### `zoxide`
| Command | Action |
|---|---|
| `z <part>` | Jump to highest-ranked matching directory anywhere |
| `z <p1> <p2>` | Narrow match with multiple path segments |
| `zi` | Open interactive `fzf` picker of frequent directories |
| `z -` | Jump back to previous directory |
| `z <part><Space><Tab>` | Interactive fuzzy tab-completion |

### `rg` (`ripgrep`) & `fd`
| Command | Action |
|---|---|
| `rg "pattern"` | Recursively search text (auto-skips `.git/`, `.gitignore`, and binary files) |
| `rg -t verilog "pattern"` | Search Verilog/SystemVerilog files (`*.sv`, `*.svh`, `*.v`, `*.vh`) |
| `rg -g '*.{sv,svh}' "pattern"` | Search specific extensions via glob (`!*.log` to exclude) |
| `rg -u "pattern"` | Include `.gitignore`d files (e.g. simulation logs) |
| `fd "name"` | Find files/dirs by name (auto-skips `.git/` and `.gitignore`) |
| `fd -e sv -e v` | Filter by extension (repeatable); `-t f`/`-t d` for files/dirs only |

### `starship` (Git Prompt Symbols)
`!` modified · `?` untracked · `+` staged · `✘` deleted · `»` renamed · `$` stashed · `⇡`/`⇣`/`⇕` ahead/behind/diverged · `=` conflict

### Bash (`.bashrc`)
| Shortcut / Alias | Action |
|---|---|
| `Up` / `Down` | Cycle history matching what you already typed |
| `?` / `?e` | Toggle / edit `~/.cheatsheet.txt` sidebar |
| `ll` / `lt` | `ls -lh` / `ls -lhtr` |

### Vim (`.vimrc`)
| Shortcut / Command | Action |
|---|---|
| `<Space>1..6` / `<Space>0` | Highlight word under cursor in 6 colors / clear all |
| `<Space><Space>` | Clear search highlight |
| `<Space>+` | Toggle cursorline + cursorcolumn crosshair |
| `<Space>?` | Toggle `~/.cheatsheet.txt` sidebar |
| `<Space>a` | Switch between C/C++ source and header files |
| `Ctrl+h/j/k/l` | Move between split windows |
| `%` | Jump matching brackets & SV/Verilog blocks (`matchit`) |
| `:VcsLog [file]` | Load VCS/UVM/SVA errors into Quickfix (`]q` / `[q` to navigate) |
| `:Filter <regex>` | Open matching lines in a scratch split |

### `vim-fugitive` (Git inside Vim)
| Command | Action |
|---|---|
| `:Gvdiffsplit [ref]` | Side-by-side diff vs. index or `[ref]` (`HEAD`, `HEAD~1`, `main`); `]c`/`[c` hunks, `do`/`dp` pull/push |
| `:Git blame` | Synchronized blame gutter (`Enter` opens commit, `~` re-blames parent commit, `q` closes) |
| `:0Gclog` | Load current file's commit history into Quickfix (`]q` / `[q` to step through; Visual `:'<,'>Gclog` for selected lines) |
| `:Gedit <ref>:%` | Open file as it existed at `<ref>` (e.g. `HEAD~1:%`) |
| `:Git` | Git status split (`s` stage, `u` unstage, `=` diff, `cc` commit, `q` close) |
