# Fedora Mac shell extras. Fedora's stock ~/.bashrc sources every file in ~/.bashrc.d,
# so this file is picked up without editing .bashrc.
[[ $- == *i* ]] || return 0

export EDITOR="${EDITOR:-nano}"
export PATH="$HOME/.local/bin:$PATH"

# Prompt
if command -v starship >/dev/null 2>&1; then
    eval "$(starship init bash)"
fi

# Nicer ls / cat when available
if command -v eza >/dev/null 2>&1; then
    alias ls='eza --icons=auto --group-directories-first'
    alias ll='eza -l --icons=auto --git --group-directories-first'
    alias la='eza -la --icons=auto --git --group-directories-first'
    alias tree='eza --tree --icons=auto'
fi
command -v bat >/dev/null 2>&1 && alias cat='bat --paging=never --style=plain'

# macOS-flavoured helpers
alias open='xdg-open'
alias pbcopy='wl-copy'
alias pbpaste='wl-paste'
alias update='sudo dnf upgrade --refresh && flatpak update -y'

# Show fastfetch once per terminal window (not in nested shells, tmux panes or IDE terminals)
if command -v fastfetch >/dev/null 2>&1 && [[ -z "$FEDORA_MAC_FETCHED" && -z "$TMUX" && "$TERM_PROGRAM" != "vscode" ]]; then
    export FEDORA_MAC_FETCHED=1
    fastfetch
fi
