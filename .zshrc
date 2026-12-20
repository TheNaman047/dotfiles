# zmodload zsh/zprof  ## Uncomment this & the last line to enable zsh-profiling
typeset -U path fpath

# macOS: ~/.zshenv sets no_global_rcs to skip /etc/zprofile and /etc/zshrc (they
# fork path_helper and locale). This is what /etc/zshrc would have done.
if [[ $OSTYPE == darwin* && ! -o global_rcs ]]; then
  [[ ${LC_ALL:-${LC_CTYPE:-$LANG}} == *UTF-8* ]] && setopt combining_chars
  disable log
  typeset -gA key=(
    Delete "$terminfo[kdch1]" Home "$terminfo[khome]" End "$terminfo[kend]"
    Up "$terminfo[kcuu1]" Down "$terminfo[kcud1]"
  )
  [[ -n $key[Delete] ]] && bindkey "$key[Delete]" delete-char
  [[ -n $key[Home] ]] && bindkey "$key[Home]" beginning-of-line
  [[ -n $key[End] ]] && bindkey "$key[End]" end-of-line
  [[ -n $key[Up] ]] && bindkey "$key[Up]" up-line-or-search
  [[ -n $key[Down] ]] && bindkey "$key[Down]" down-line-or-search
  [[ $TERM_PROGRAM == Apple_Terminal ]] && source /etc/zshrc_Apple_Terminal
fi

# Homebrew (macOS): .zprofile already set HOMEBREW_PREFIX; never fork brew here.
if [[ -z $HOMEBREW_PREFIX && -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv zsh)"
fi
if [[ -n $HOMEBREW_PREFIX ]]; then
  path=($HOMEBREW_PREFIX/bin $HOMEBREW_PREFIX/sbin $path)
  fpath=($HOMEBREW_PREFIX/share/zsh/site-functions $fpath)
fi
[[ -d ~/.bun ]] && fpath+=(~/.bun)

# gopass secrets for every shell (Rex has no tmux-style global env). Sourcing the
# 0600 cache forks nothing; the script decrypts only when it's missing or >12h old.
# The refresh runs in the background: a pinentry prompt must never hold up shell
# startup (it hung every new terminal on Linux). Skipped over SSH so it can't pop
# a dialog on the remote desktop.
() {
  local f=${${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}%/}/gopass-secrets-$UID.env
  local -a fresh=( $f(N.mm-720) )
  (( $#fresh )) || [[ -n $SSH_CONNECTION || ! -x ~/.config/secrets/load-secrets.sh ]] ||
    ~/.config/secrets/load-secrets.sh >/dev/null 2>&1 &!
  [[ -r $f ]] && source $f
}

# Plugins: plain git clones, loaded after the first prompt by zsh-defer.
# `zplug-update` pulls them all.
ZPLUGDIR=${XDG_DATA_HOME:-$HOME/.local/share}/zsh-plugins
_zplug_compile() { local f; for f in $ZPLUGDIR/**/*.zsh(.N); zcompile -R -- $f 2>/dev/null }
for _p in romkatv/zsh-defer Aloxaf/fzf-tab zsh-users/zsh-autosuggestions \
          zsh-users/zsh-syntax-highlighting zsh-users/zsh-completions; do
  [[ -d $ZPLUGDIR/${_p:t} ]] && continue
  git clone -q --depth 1 https://github.com/$_p $ZPLUGDIR/${_p:t} && _zplug_new=1
done
(( _zplug_new )) && _zplug_compile
unset _p _zplug_new
fpath+=($ZPLUGDIR/zsh-completions/src ${XDG_CACHE_HOME:-$HOME/.cache}/zsh-init/completions)
zplug-update() {
  local d
  for d in $ZPLUGDIR/*(/); do print -P "%B${d:t}%b"; git -C $d pull -q --ff-only; done
  _zplug_compile
  rm -f ${ZDOTDIR:-$HOME}/.zcompdump*
}

# Sources `<bin>`'s generated init script from a cache, regenerated when the
# binary's resolved path changes (brew upgrade moves the Cellar path; bottle
# mtimes can't be trusted) or .zshrc changes.
# usage: _cached_init <cache-name> <bin> <command...>
_cached_init() {
  local name=$1 bin=${commands[$2]:A}
  [[ -n $bin ]] || return 0
  local cache=${XDG_CACHE_HOME:-$HOME/.cache}/zsh-init/$name
  local stamp="$bin ${(j: :)@[3,-1]}" old
  [[ -s $cache && -r $cache.stamp ]] && read -r old < $cache.stamp
  if [[ $old != "$stamp" || ${ZDOTDIR:-$HOME}/.zshrc -nt $cache ]]; then
    mkdir -p ${cache:h}
    ${@[3,-1]} >| $cache && print -r -- $stamp >| $cache.stamp
  fi
  [[ $name == *.zsh ]] && source $cache
}

# Starship's stock init forks `starship prompt --continuation` for PROMPT2 on
# every shell, and forks a second starship per prompt for RPROMPT even when the
# config has no right_format. Bake PROMPT2 in and drop the empty RPROMPT.
_starship_conf=${STARSHIP_CONFIG:-$HOME/.config/starship.toml}
_starship_init() {
  # STARSHIP_SHELL=zsh makes starship wrap escapes in %{ %} so zsh measures the width right.
  local p2=$(STARSHIP_SHELL=zsh starship prompt --continuation) skip='^PROMPT2='
  grep -q '^right_format' $_starship_conf 2>/dev/null || skip+='|^RPROMPT='
  starship init zsh --print-full-init | grep -Ev $skip
  print -r -- "PROMPT2=${(q+)p2}"
}
[[ $_starship_conf -nt ${XDG_CACHE_HOME:-$HOME/.cache}/zsh-init/starship.zsh ]] &&
  rm -f ${XDG_CACHE_HOME:-$HOME/.cache}/zsh-init/starship.zsh.stamp
_cached_init starship.zsh starship _starship_init
unset _starship_conf
_cached_init completions/_starship starship starship completions zsh

# Everything below is only needed once you start typing, so it runs right after
# the first prompt is drawn. Without zle (Claude's shell snapshot, `zsh -i -c`
# without a tty) or with ZSH_NO_DEFER=1 it runs inline.
_zshrc_deferred() {
  # Completions: full rebuild once a day or when fpath changes, else trust the dump.
  autoload -Uz compinit
  local zcd=${ZDOTDIR:-$HOME}/.zcompdump fp=${(j.:.)fpath} oldfp
  local -a stale=($zcd(N.mh+24))
  [[ -r $zcd.fpath ]] && oldfp=$(<$zcd.fpath)
  if [[ ! -s $zcd || $oldfp != $fp || $#stale -gt 0 ]]; then
    compinit -d $zcd && touch $zcd && print -r -- $fp >| $zcd.fpath
  else
    compinit -C -d $zcd
  fi
  { [[ $zcd.zwc -nt $zcd ]] || zcompile $zcd } &!

  autoload -U +X bashcompinit && bashcompinit
  (( $+commands[terraform] )) && complete -o nospace -C ${commands[terraform]} terraform

  _cached_init fzf.zsh fzf fzf --zsh
  source $ZPLUGDIR/fzf-tab/fzf-tab.plugin.zsh  # after fzf, or fzf's ^I binding wins
  # ponytail: Claude Code's Bash tool re-sources a function-only snapshot of this
  # file per command, which drops the chpwd_functions array zoxide registers here,
  # tripping its doctor check as a false positive. Real interactive shells are unaffected.
  [[ -n "$CLAUDECODE" ]] && export _ZO_DOCTOR=0
  _cached_init zoxide.zsh zoxide zoxide init --cmd cd zsh
  source $ZPLUGDIR/zsh-autosuggestions/zsh-autosuggestions.zsh
  source $ZPLUGDIR/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh  # must be last
  # Autosuggestions normally binds its widgets from a precmd hook; do it now so
  # zsh-defer needn't re-run every precmd hook.
  (( $+functions[_zsh_autosuggest_start] )) && _zsh_autosuggest_start
}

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

# mise (node, etc.), where installed. Shims mode: a static PATH entry instead of
# a `mise hook-env` run on every prompt (18-26ms each). Tool versions still follow
# mise.toml per directory (resolved by the shims); mise.toml [env] vars are not
# exported into the shell.
_cached_init mise.zsh mise mise activate zsh --shims

if [[ -o zle && -t 0 && -t 1 && -z $ZSH_NO_DEFER ]] && source $ZPLUGDIR/zsh-defer/zsh-defer.plugin.zsh; then
  zsh-defer -mp _zshrc_deferred  # no precmd re-run or prompt re-render: plugins change neither
else
  _zshrc_deferred
fi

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

# OpenCode v2 (curl -fsSL https://opencode.ai/v2/install | bash; `opencode upgrade` updates it).
# $HOME so the same line works on macOS and Linux.
case ":$PATH:" in *":$HOME/.opencode/bin:"*) ;; *) export PATH="$HOME/.opencode/bin:$PATH" ;; esac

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
