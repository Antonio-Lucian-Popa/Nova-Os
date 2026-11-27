# ~/.zshrc — Nova OS
# ------------------------------------------------------------------ history
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt hist_ignore_dups hist_ignore_space share_history inc_append_history
setopt autocd interactive_comments no_beep prompt_subst

# ------------------------------------------------------------------ completion
autoload -Uz compinit && compinit -d ~/.cache/zcompdump
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

bindkey -e
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word
bindkey '^[[H' beginning-of-line
bindkey '^[[F' end-of-line
bindkey '^[[3~' delete-char

# ------------------------------------------------------------------ PATH
# Kali tools from nova-arsenal come AFTER system paths, so native tools always win.
typeset -U path
path=(~/.local/bin $path ~/.local/share/nova/arsenal/bin)

# ------------------------------------------------------------------ prompt
autoload -Uz vcs_info
zstyle ':vcs_info:git:*' formats ' %F{141}%b%f'
_nova_status=0
precmd() {
  _nova_status=$?
  vcs_info
  # remember the last command for `ai fix`
  if [[ -n $_nova_last ]]; then
    mkdir -p ~/.cache/nova
    print -r -- "$_nova_status"$'\t'"$_nova_last" > ~/.cache/nova/last_command
  fi
}
preexec() { _nova_last=$1 }

_nova_ghost() { [[ -f /run/user/$UID/nova-ghost ]] && print -n '%F{219}◌ ghost%f ' }
_nova_engage() { [[ -n $NOVA_ENGAGEMENT ]] && print -n "%F{214}⌖ ${NOVA_ENGAGEMENT}%f " }
PROMPT='$(_nova_ghost)$(_nova_engage)%F{117}%~%f${vcs_info_msg_0_}
%(?.%F{141}.%F{204})✦%f '
RPROMPT='%(?..%F{204}%?%f )%F{240}%*%f'

# ------------------------------------------------------------------ plugins
[[ -r /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]] && \
  source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#5a5b78'
[[ -r /usr/share/doc/fzf/examples/key-bindings.zsh ]] && \
  source /usr/share/doc/fzf/examples/key-bindings.zsh

# ------------------------------------------------------------------ aliases
if command -v eza >/dev/null; then
  alias ls='eza --group-directories-first'
  alias ll='eza -l --group-directories-first --git'
  alias la='eza -la --group-directories-first --git'
  alias tree='eza --tree'
else
  alias ls='ls --color=auto'; alias ll='ls -lh'; alias la='ls -lah'
fi
command -v batcat >/dev/null && alias cat='batcat --paging=never --style=plain'
alias grep='grep --color=auto'
alias ip='ip -color=auto'
alias myip='curl -s https://ifconfig.me; echo'
alias ports='ss -tulpn'
alias serve='python3 -m http.server'
alias update='sudo apt update && sudo apt full-upgrade -y && nova-arsenal update --quiet 2>/dev/null; true'

# `engage` wraps nova-engage so it can cd into the engagement and tag the prompt
engage() {
  case $1 in
    ""|list|ls|report|scan|log|path|help|-h|--help) nova-engage "$@" ;;
    new)  nova-engage "$@" && engage go "$2" ;;
    exit) unset NOVA_ENGAGEMENT; cd ~ ;;
    go)   local dir; dir=$(nova-engage path "$2") || return 1
          cd "$dir" && export NOVA_ENGAGEMENT=${dir:t} ;;
    *)    engage go "$1" ;;
  esac
}

# Unknown command? Offer it from the Kali arsenal.
command_not_found_handler() {
  if [[ -x ~/.local/share/nova/arsenal/bin/$1 ]]; then
    ~/.local/share/nova/arsenal/bin/"$@"; return $?
  fi
  if nova-arsenal has "$1" 2>/dev/null; then
    print -P "%F{141}✦%f '$1' exists in Kali. Install it with: %F{117}arsenal install $1%f"
    return 127
  fi
  [[ -x /usr/lib/command-not-found ]] && /usr/lib/command-not-found -- "$1"
  return 127
}

# ------------------------------------------------------------------ syntax highlighting must load last
[[ -r /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] && \
  source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# ------------------------------------------------------------------ greeting
[[ -o interactive && -z $NOVA_QUIET && $SHLVL -le 2 ]] && command -v nova-fetch >/dev/null && nova-fetch
