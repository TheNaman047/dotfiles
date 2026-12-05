# zmodload zsh/zprof  ## Uncomment this & the last line to enable zsh-profiling
typeset -U path fpath

# Set the directory we want to store zinit and plugins
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"

# Download Zinit, if it's not there yet
[ ! -d $ZINIT_HOME ] && mkdir -p "$(dirname $ZINIT_HOME)"
[ ! -d $ZINIT_HOME/.git ] && git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"

# Source/Load Zinit
source "${ZINIT_HOME}/zinit.zsh"

# Load starship theme
# line 1: `starship` binary as command, from github release
# line 2: starship setup at clone(create init.zsh, completion)
# line 3: pull behavior same as clone, source init.zsh
zinit ice as"command" from"gh-r" \
          atclone"./starship init zsh > init.zsh; ./starship completions zsh > _starship" \
          atpull"%atclone" src"init.zsh"
zinit light starship/starship

# Add in zsh plugins
zinit wait lucid for \
  zsh-users/zsh-syntax-highlighting \
  zsh-users/zsh-autosuggestions \
  Aloxaf/fzf-tab

# zsh-completions needs special handling to update FPATH
zinit wait lucid atpull'zinit creinstall -q .' for \
  zsh-users/zsh-completions

# Homebrew (macOS): .zprofile already ran `brew shellenv`; reuse it instead of
# forking brew again, which cost ~20ms per shell.
if [[ -z $HOMEBREW_PREFIX && -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv zsh)"
fi
if [[ -n $HOMEBREW_PREFIX ]]; then
  path=($HOMEBREW_PREFIX/bin $HOMEBREW_PREFIX/sbin $path)
  fpath=($HOMEBREW_PREFIX/share/zsh/site-functions $fpath)
fi
[[ -d ~/.bun ]] && fpath+=(~/.bun)

# Load completions: full rebuild at most once a day, otherwise trust the dump.
autoload -Uz compinit
_zcd=${ZDOTDIR:-$HOME}/.zcompdump
_zcd_stale=($_zcd(N.mh+24))
if (( $#_zcd_stale )) || [[ ! -s $_zcd ]]; then
  compinit -d $_zcd && touch $_zcd
else
  compinit -C -d $_zcd
fi
{ [[ $_zcd.zwc -nt $_zcd ]] || zcompile $_zcd } &!
unset _zcd _zcd_stale
zinit cdreplay -q

# Load bash completions for tools like terraform
autoload -U +X bashcompinit && bashcompinit
complete -o nospace -C /usr/bin/terraform terraform

# Key Bindings
bindkey -e
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward
bindkey -r '^L'

# History Config
HISTSIZE=10000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE
HISTDUP=erase
setopt appendhistory
setopt sharehistory
setopt hist_ignore_space
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_ignore_dups
setopt hist_find_no_dups

# Completion Styling
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors '${(s.:.)LS_COLORS}'
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'ls --color $realpath'

# Aliases
alias ls='ls --color'
alias vim='nvim'
alias c='clear'
alias lg='lazygit'
alias oil='~/.local/bin/oil-ssh.sh'

# Key Maps
# Enable Ctrl+arrow key bindings for word jumping
bindkey '^[[1;5C' forward-word     # Ctrl+right arrow
bindkey '^[[1;5D' backward-word    # Ctrl+left arrow

export EDITOR="nvim"

# Shell integrations
# Sources `<cmd> <args>` output from a cache, regenerated when the binary's
# resolved path changes (brew upgrade moves the Cellar path; bottle mtimes can't be trusted).
_cached_init() {
  local name=$1 bin=${commands[$2]:A}
  [[ -n $bin ]] || return 0
  local cache=${XDG_CACHE_HOME:-$HOME/.cache}/zsh-init/$name.zsh
  local stamp="# $bin ${(j: :)@[3,-1]}" first
  [[ -s $cache ]] && read -r first < $cache
  if [[ $first != "$stamp" || ${ZDOTDIR:-$HOME}/.zshrc -nt $cache ]]; then
    mkdir -p ${cache:h}
    { print -r -- $stamp; ${@[2,-1]} } >| $cache
  fi
  source $cache
}
_cached_init fzf fzf --zsh
# ponytail: Claude Code's Bash tool re-sources a function-only snapshot of this
# file per command, which drops the chpwd_functions array zoxide registers here,
# tripping its doctor check as a false positive. Real interactive shells are unaffected.
[[ -n "$CLAUDECODE" ]] && export _ZO_DOCTOR=0
_cached_init zoxide zoxide init --cmd cd zsh

# mise (node, etc.): only where installed (Omarchy); macOS gets node from brew.
_cached_init mise mise activate zsh

myip() {
    local ip=$(curl -s -4 ifconfig.me)
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS
        echo -n "$ip" | pbcopy
        echo "Public IPv4 copied to clipboard: $ip"
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        # Linux - try different clipboard tools
        if command -v xclip &> /dev/null; then
            echo -n "$ip" | xclip -selection clipboard
            echo "Public IPv4 copied to clipboard: $ip"
        elif command -v xsel &> /dev/null; then
            echo -n "$ip" | xsel --clipboard --input
            echo "Public IPv4 copied to clipboard: $ip"
        elif command -v wl-copy &> /dev/null; then
            echo -n "$ip" | wl-copy
            echo "Public IPv4 copied to clipboard: $ip"
        else
            echo "Public IPv4: $ip"
            echo "No clipboard tool found. Install xclip, xsel, or wl-clipboard."
        fi
    else
        echo "Public IPv4: $ip"
        echo "Clipboard copy not supported on this platform."
    fi
}
# oMLX: CLI shim path begin
case ":$PATH:" in
  *":$HOME/.omlx/bin:"*) ;;
  *) export PATH="$HOME/.omlx/bin:$PATH" ;;
esac
# oMLX: CLI shim path end
# zprof

# opencode
export PATH=/Users/thenaman047/.opencode/bin:$PATH

# pnpm
export PNPM_HOME="/Users/thenaman047/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac
# pnpm end

# Added by Kiri: its docker and kiri commands (kiri setup --uninstall removes this)
case ":$PATH:" in *":$HOME/.kiri/bin:"*) ;; *) export PATH="$PATH:$HOME/.kiri/bin" ;; esac

case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac

# Scalar PATH assignments above bypass `typeset -U`; re-apply it.
path=($path)
export BKT_KEYRING_COLLECTION="Default_keyring"
