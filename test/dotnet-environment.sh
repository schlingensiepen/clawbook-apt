#!/bin/bash
# Unit test of the /etc/environment handling of clawbook-dotnet: runs
# postinst and postrm against a temporary file instead of /etc/environment.
# Needs no root and no container.
#
# Usage: test/dotnet-environment.sh [AWK]   (default awk; Debian runs mawk)
set -uo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
PKG=$ROOT/packages/clawbook-dotnet
AWK=${1:-awk}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
FAILS=0

BEGIN='# >>> clawbook-dotnet >>>'
END='# <<< clawbook-dotnet <<<'
BLOCK="$BEGIN
DOTNET_ROOT=/usr/lib/dotnet
DOTNET_CLI_TELEMETRY_OPTOUT=1
DOTNET_NOLOGO=1
DOTNET_SKIP_WORKLOAD_INTEGRITY_CHECK=1
$END"

# run SCRIPT ACTION - the maintainer script, pointed at $TMP/environment
run() {
  mkdir -p "$TMP/bin"
  [ "$AWK" = awk ] || ln -sf "$(command -v "$AWK")" "$TMP/bin/awk"
  sed "s|^FILE=.*|FILE=$TMP/environment|" "$PKG/$1" > "$TMP/$1"
  grep -q "^FILE=$TMP/environment\$" "$TMP/$1" || { echo "FAIL  $1 has no FILE= line"; exit 1; }
  PATH=$TMP/bin:$PATH sh "$TMP/$1" "$2"
}
# expect DESCRIPTION EXPECTED-CONTENT
expect() {
  if [ "$(cat "$TMP/environment")" = "$2" ]; then
    printf 'OK    %s\n' "$1"
  else
    printf 'FAIL  %s\n' "$1"; FAILS=$((FAILS + 1))
    diff <(printf '%s\n' "$2") "$TMP/environment" | sed 's/^/      /'
  fi
}
put() { printf '%s\n' "$1" > "$TMP/environment"; }

rm -f "$TMP/environment"
run postinst configure
expect "postinst creates the file" "$BLOCK"

put "LANG=de_DE.UTF-8"
run postinst configure
expect "postinst appends the block" "LANG=de_DE.UTF-8
$BLOCK"
run postinst configure
expect "postinst twice: one block" "LANG=de_DE.UTF-8
$BLOCK"

put "A=1
$BEGIN
DOTNET_ROOT=/old
$END
B=2"
run postinst configure
expect "postinst replaces a complete block, keeps the lines after it" "A=1
B=2
$BLOCK"

put "A=1
$BEGIN
DOTNET_ROOT=/usr/lib/dotnet
DOTNET_CLI_TELEMETRY_OPTOUT=1
B=2
DOTNET_NOLOGO=1
C=3"
run postinst configure
expect "postinst, end marker missing: foreign lines stay" "A=1
B=2
DOTNET_NOLOGO=1
C=3
$BLOCK"

put "A=1
$BEGIN
DOTNET_NOLOGO=1
B=2
$BLOCK
C=3"
run postinst configure
expect "postinst, damaged block before a complete one" "A=1
B=2
C=3
$BLOCK"

put "A=1
$END
B=2"
run postinst configure
expect "postinst, stray end marker" "A=1
B=2
$BLOCK"

put "A=1
$BLOCK
B=2"
run postrm remove
expect "postrm removes a complete block" "A=1
B=2"

put "A=1
$BEGIN
DOTNET_ROOT=/usr/lib/dotnet
DOTNET_CLI_TELEMETRY_OPTOUT=1
DOTNET_NOLOGO=1
DOTNET_SKIP_WORKLOAD_INTEGRITY_CHECK=1
B=2
C=3"
run postrm purge
expect "postrm, end marker missing: foreign lines stay" "A=1
B=2
C=3"

put "A=1
B=2"
run postrm remove
expect "postrm without block: unchanged" "A=1
B=2"

chmod 0640 "$TMP/environment"
run postinst configure
if [ "$(stat -c %a "$TMP/environment")" = 640 ]; then echo "OK    file mode is kept"; else echo "FAIL  file mode changed"; FAILS=$((FAILS + 1)); fi

a=$(sed -n '/^strip_block()/,/^}/p' "$PKG/postinst")
b=$(sed -n '/^strip_block()/,/^}/p' "$PKG/postrm")
if [ -n "$a" ] && [ "$a" = "$b" ]; then echo "OK    strip_block is the same in postinst and postrm"; else echo "FAIL  strip_block differs between postinst and postrm"; FAILS=$((FAILS + 1)); fi

echo "== dotnet-environment: $FAILS failure(s)"
[ "$FAILS" = 0 ]
