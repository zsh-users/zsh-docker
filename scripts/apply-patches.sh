#!/bin/sh
# Backport upstream build fixes to the zsh git checkout in the current directory.
# A patch is needed only if the checkout lacks the upstream commit fixing the
# issue. A needed patch that does not apply is an error.
set -eu

patches=$1

has() { git merge-base --is-ancestor "$1" HEAD; }

backport() { # <upstream fix commit>
  if ! has "$1"; then
    echo "Backporting $1"
    git apply --verbose "$patches/$1"-*.patch
  fi
}

# workers/34977: signal names are lost with recent versions of GNU cpp
backport 9f9a16f43

# workers/42618 + 42623: signal names are lost with glibc >= 2.26, which splits
# them over several headers
backport 2c4ec9dab

# workers/32338: missing help files break the build (introduced by 49959a35d)
if has 49959a35d; then
  backport ff201da51
fi
