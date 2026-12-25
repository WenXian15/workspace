# ~/.bashrc: executed by bash(1) for non-login shells.

# If not running interactively, don't do anything
case $- in
  *i*) ;;
    *) return;;
esac

# History & Readline
HISTCONTROL=ignoreboth:erasedups
HISTTIMEFORMAT="%F %T "
shopt -s histappend
shopt -s checkwinsize
PROMPT_COMMAND="history -a${PROMPT_COMMAND:+; $PROMPT_COMMAND}"
bind '"\e[A": history-search-backward'
bind '"\e[B": history-search-forward'

# Ensure user-local binaries are on PATH
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

# Editor & basic aliases
export EDITOR=vim
export VISUAL=vim
alias ls='ls --color=auto'
alias grep='grep --color=auto'
alias ll='ls -lh'
alias lt='ls -lhtr'

# Cheatsheet sidebar ('?' to toggle, '?e' to edit)
cheatsheet_toggle() {
  local sheet="$HOME/.cheatsheet.txt"
  [ -f "$sheet" ] || { echo "Not found: $sheet"; return 1; }
  if [ -n "$TMUX" ]; then
    local pane_id
    pane_id=$(tmux list-panes -F '#{pane_id} #{pane_title}' | awk '$2=="cheatsheet"{print $1; exit}')
    if [ -n "$pane_id" ]; then
      tmux kill-pane -t "$pane_id"
    else
      tmux split-window -h -d -l 46 "printf '\033]2;cheatsheet\033\\'; less -R \"$sheet\""
    fi
  else
    less -R "$sheet"
  fi
}
alias '?'='cheatsheet_toggle'
alias '?e'='${EDITOR:-vim} "$HOME/.cheatsheet.txt"'

# Gruvbox Dark colors + DV file highlighting
if [ -t 1 ] && [ -z "$TMUX" ]; then
  printf '\033]11;#282828\007'
  printf '\033]10;#ebdbb2\007'
fi
export LS_COLORS="${LS_COLORS:+$LS_COLORS:}di=01;94:*.sv=00;36:*.svh=00;36:*.v=00;36:*.vh=00;36:*.f=00;36:*.log=00;33:*.rpt=00;33:*.fsdb=01;35:*.vcd=01;35:*.c=00;32:*.h=00;32"
export GREP_COLORS='ms=01;31'

# Programmable bash completion
if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi

# Additional aliases, plugins, and machine-specific overrides
[ -f ~/.bash_aliases ] && source ~/.bash_aliases
[ -f ~/.bash_plugins ] && source ~/.bash_plugins
[ -f ~/.bashrc.local ] && source ~/.bashrc.local
