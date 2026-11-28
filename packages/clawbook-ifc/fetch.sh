#!/bin/bash
# IfcOpenShell: Python module in a virtual environment at /opt/ifcopenshell
# and the program IfcConvert at /opt/ifcconvert.
#
# A venv is not relocatable (absolute paths in scripts and pyvenv.cfg), so
# it is built at its final path /opt/ifcopenshell with the Python of Debian
# trixie (python3.13, the same as at runtime) and then moved into the
# package. This needs root and a free /opt/ifcopenshell, i.e. a throwaway
# build container (CI). All wheels are checked against the hashes in
# requirements.txt.
#
# ifcopenshell is a library, not a command. A .pth file in the
# dist-packages of the system Python appends the site-packages of the
# environment to its search path, so "python3 -c 'import ifcopenshell'"
# works without activating anything. The entry comes last; packages of
# Debian keep precedence.
set -euo pipefail
. "$CLAWBOOK_APT_ROOT/lib/common.sh"
. ./versions.env
require IFCOPENSHELL_VERSION IFCCONVERT_VERSION IFCCONVERT_SHA256 \
  IFCOPENSHELL_COPYING_SHA256 IFCOPENSHELL_COPYING_LESSER_SHA256

PREFIX=/opt/ifcopenshell
[ "$(id -u)" = 0 ] || { echo "clawbook-ifc must be built as root (build container)" >&2; exit 1; }
[ ! -e "$PREFIX" ] || { echo "$PREFIX exists already - build in a clean container" >&2; exit 1; }
grep -q "^ifcopenshell==$IFCOPENSHELL_VERSION " requirements.txt

raw=https://raw.githubusercontent.com/IfcOpenShell/IfcOpenShell/ifcconvert-$IFCCONVERT_VERSION
zip=$(fetch "https://github.com/IfcOpenShell/IfcOpenShell/releases/download/ifcconvert-$IFCCONVERT_VERSION/ifcconvert-$IFCCONVERT_VERSION-linux64.zip" \
  "sha256:$IFCCONVERT_SHA256")
gpl=$(fetch "$raw/COPYING" "sha256:$IFCOPENSHELL_COPYING_SHA256" "ifcopenshell-$IFCCONVERT_VERSION-COPYING")
lgpl=$(fetch "$raw/COPYING.LESSER" "sha256:$IFCOPENSHELL_COPYING_LESSER_SHA256" "ifcopenshell-$IFCCONVERT_VERSION-COPYING.LESSER")

trap 'rm -rf "$PREFIX"' EXIT
python3 -m venv "$PREFIX"
PIP_DISABLE_PIP_VERSION_CHECK=1 "$PREFIX/bin/python3" -m pip install --quiet --no-cache-dir \
  --require-hashes --no-deps --only-binary :all: -r requirements.txt
"$PREFIX/bin/python3" -m pip check
"$PREFIX/bin/python3" -c 'import ifcopenshell, sys; sys.exit(ifcopenshell.version != sys.argv[1])' \
  "$IFCOPENSHELL_VERSION"
site=$("$PREFIX/bin/python3" -c 'import sysconfig; print(sysconfig.get_path("purelib"))')
[ "$site" = "$PREFIX/lib/python3.13/site-packages" ]

doc=$STAGE/usr/share/doc/$PACKAGE/ifcopenshell
mkdir -p "$STAGE/opt/ifcconvert" "$STAGE/usr/lib/python3/dist-packages" "$doc"
cp -a "$PREFIX" "$STAGE/opt/ifcopenshell"
printf '%s\n' "$site" > "$STAGE/usr/lib/python3/dist-packages/$PACKAGE.pth"
install -m 0644 "$gpl" "$doc/COPYING"
install -m 0644 "$lgpl" "$doc/COPYING.LESSER"
pip_freeze=$("$PREFIX/bin/python3" -m pip freeze --all)
printf '%s\n' "$pip_freeze" > "$doc/installed-packages.txt"

# IfcConvert with the libraries it was released with, all in one directory.
unzip -q "$zip" -d "$STAGE/opt/ifcconvert"
[ -f "$STAGE/opt/ifcconvert/IfcConvert" ]
chmod 0755 "$STAGE/opt/ifcconvert/IfcConvert"
find "$STAGE/opt/ifcconvert" -type f ! -name IfcConvert -exec chmod 0644 {} +
"$STAGE/opt/ifcconvert/IfcConvert" --version | grep -q "IfcOpenShell IfcConvert $IFCCONVERT_VERSION"
# The program finds its libraries next to itself (RUNPATH $ORIGIN).
mkdir -p "$STAGE/usr/bin"
ln -s /opt/ifcconvert/IfcConvert "$STAGE/usr/bin/IfcConvert"
ln -s /opt/ifcconvert/IfcConvert "$STAGE/usr/bin/ifcconvert"
