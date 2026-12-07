#!/bin/sh
# gopass-backed env vars for every shell (Rex panes source the cache from .zshrc)
# and for tmux. Decrypting costs ~150ms per entry, so the values live in a 0600
# cache that shells source instead of calling gopass.
#   load-secrets.sh            re-decrypt only if the cache is missing or >12h old
#   load-secrets.sh --refresh  re-decrypt now (after changing a secret in gopass)
#   load-secrets.sh --tmux     as the default, then push the vars into tmux's global env
# The cache path must match _secrets_cache in ~/.zshrc.

SECRETS='
MISTRAL_API_KEY   personal/mistral_api_key
ANTHROPIC_API_KEY coverstar/anthropic_api_key
GROQ_API_KEY      personal/groq_api_key
HF_TOKEN          personal/hf_token
'
dir=${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}
CACHE="${dir%/}/gopass-secrets-$(id -u).env"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

# One refresh at a time. A failed refresh (e.g. pinentry cancelled) keeps the
# lock, so new shells don't re-prompt for 10 minutes; --refresh overrides.
LOCK="$CACHE.lock"
lock() {
	[ -n "$(find "$LOCK" -maxdepth 0 -mmin +10 2>/dev/null)" ] && rmdir "$LOCK" 2>/dev/null
	mkdir "$LOCK" 2>/dev/null
}

refresh() {
	lock || return 0
	umask 077
	tmp="$CACHE.$$"
	: >"$tmp" || return 1
	printf '%s\n' "$SECRETS" | while read -r name entry; do
		[ -n "$name" ] || continue
		value=$(gopass show -o "$entry") || exit 1
		printf "export %s='%s'\n" "$name" "$(printf '%s' "$value" | sed "s/'/'\\\\''/g")"
	done >"$tmp" || { rm -f "$tmp"; echo "load-secrets: gopass failed, kept old cache" >&2; return 1; }
	mv -f "$tmp" "$CACHE"
	rmdir "$LOCK"
}

stale() { [ ! -s "$CACHE" ] || [ -n "$(find "$CACHE" -mmin +720 2>/dev/null)" ]; }

case $1 in
--refresh) rmdir "$LOCK" 2>/dev/null; refresh ;;
*) stale && refresh ;;
esac

if [ "$1" = "--tmux" ]; then
	if command -v keychain >/dev/null; then
		eval "$(keychain --eval --quiet EE2DB02E3E10E2D32B047BE3BDB0B8BD5D292AC0)"
		tmux set-environment -g SSH_AUTH_SOCK "$SSH_AUTH_SOCK"
		tmux set-environment -g SSH_AGENT_PID "$SSH_AGENT_PID"
	fi
	[ -s "$CACHE" ] && (. "$CACHE" && printf '%s\n' "$SECRETS" | while read -r name _; do
		[ -n "$name" ] && eval "tmux set-environment -g \"\$name\" \"\$$name\""
	done)
fi
exit 0
