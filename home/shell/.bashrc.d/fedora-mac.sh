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

# CLI colours in the same palette (a session that sets its own wins)
export BAT_THEME="${BAT_THEME:-base16}"     # bat follows the terminal colours
export FZF_DEFAULT_OPTS="${FZF_DEFAULT_OPTS:---color=bg+:#283250,bg:-1,spinner:#febc2e,hl:#51a2da,fg:#c8ceda,header:#51a2da,info:#8a9bbd,pointer:#7dbef0,marker:#febc2e,fg+:#e0e6f0,prompt:#7dbef0,hl+:#51a2da,border:#3e4d72 --border=rounded --prompt='❯ '}"
export EZA_COLORS="${EZA_COLORS:-da=38;2;138;155;189:uu=38;2;125;190;240:gu=38;2;138;155;189}"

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
