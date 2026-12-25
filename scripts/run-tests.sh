#!/bin/sh
# Run the zsh test suite: run-tests.sh <strict|report> <report file>
# With "strict", failures are fatal. Otherwise they are only described in the
# report file, which is empty if all tests pass.
set -eu

# Docker exports build arguments, and zsh tests use a variable named "ref"
unset ref tests

mode=$1
report=$2
log=/tmp/zsh-tests.log
limit=300
[ "$mode" = strict ] && limit=600

# Some tests need a terminal: without one, interactive shells print prompts to
# stderr, which the tests compare. timeout must stay outside of the terminal: it
# runs its command in the background, where interactive shells hang.
status=0
su zshtest -c "timeout $limit script -qec 'make test' $log" < /dev/null || status=$?

: > "$report"
[ "$status" -eq 0 ] && exit 0

if [ "$status" -eq 124 ]; then
  last=$(grep -aoE '[A-Z][0-9]{2}[a-z0-9]+\.ztst: starting' "$log" | tail -n 1 | cut -d: -f1)
  echo "timed out after ${limit}s in $last" > "$report"
else
  failed=$(grep -aoE '[A-Z][0-9]{2}[a-z0-9]+\.ztst: test failed' "$log" | cut -d: -f1 | sort -u | tr '\n' ' ')
  echo "failed: ${failed:-exit status $status}" > "$report"
fi
echo "zsh tests $(cat "$report")"
[ "$mode" != strict ]
