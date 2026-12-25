#!/bin/sh
# Check that a zsh image works: smoke-test.sh <image> [<expected zsh version>]
set -eu

docker run --rm -i --network none "$1" /usr/bin/zsh -f -s -- "${2:-}" <<'EOF'
integer failures=0
check() { # <description> <status>
  if (( $2 )); then
    print -r -- "FAIL $1"
    (( failures++ ))
  else
    print -r -- "ok   $1"
  fi
}

print -r -- "zsh $ZSH_VERSION ($ZSH_PATCHLEVEL)"
[[ -z $1 || $ZSH_VERSION == $1 ]]; check "version is ${1:-any}" $?
[[ -n $ZSH_PATCHLEVEL ]]; check "ZSH_PATCHLEVEL is set" $?

# Loading every module catches missing shared libraries. Some need zle first.
for m in /usr/lib/zsh/$ZSH_VERSION/zsh/**/*.so(N); do
  m=zsh/${${m#/usr/lib/zsh/$ZSH_VERSION/zsh/}%.so}
  ( [[ $m == zsh/zle ]] || zmodload zsh/zle; zmodload $m ); check "load $m" $?
done
for m in zsh/cap zsh/curses zsh/db/gdbm zsh/pcre zsh/zle; do
  [[ -e /usr/lib/zsh/$ZSH_VERSION/$m.so ]]; check "$m is built" $?
done

( zmodload zsh/pcre && pcre_compile '^z.h$' && pcre_match zsh ); check "match a regex with zsh/pcre" $?
( trap : HUP INT TERM CHLD ); check "trap signals by name" $?
( autoload -Uz compinit && compinit -D && (( $#_comps > 500 )) ); check "compinit" $?

exit $(( failures > 0 ))
EOF
