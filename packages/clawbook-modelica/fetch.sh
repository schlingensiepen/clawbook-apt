#!/bin/bash
# OMPython in a virtual environment at /opt/ompython.
#
# A venv is not relocatable (absolute paths in scripts and pyvenv.cfg), so
# it is built at its final path /opt/ompython with the Python of Debian
# trixie (python3.13, the same as at runtime) and then moved into the
# package. This needs root and a free /opt/ompython, i.e. a throwaway build
# container (CI). All wheels are checked against the hashes in
# requirements.txt.
#
# OMPython is a library, not a command. A .pth file in the dist-packages of
# the system Python appends the site-packages of the environment to its
# search path, so "python3 -c 'import OMPython'" works without activating
# anything. The entry comes last; packages of Debian keep precedence.
set -euo pipefail
. "$CLAWBOOK_APT_ROOT/lib/common.sh"
. ./versions.env
require OMPYTHON_VERSION OPENMODELICA_VERSION

PREFIX=/opt/ompython
[ "$(id -u)" = 0 ] || { echo "clawbook-modelica must be built as root (build container)" >&2; exit 1; }
[ ! -e "$PREFIX" ] || { echo "$PREFIX exists already - build in a clean container" >&2; exit 1; }
grep -q "^ompython==$OMPYTHON_VERSION " requirements.txt
# The upstream packages this package depends on carry the documented version.
grep -qx "VERSION=$OPENMODELICA_VERSION-1" "$CLAWBOOK_APT_ROOT/upstream/omc.env"
# ... and control admits exactly this minor version.
next=${OPENMODELICA_VERSION%.*}; next=${next%.*}.$(( ${next#*.} + 1 ))
grep -q "omc (>= $OPENMODELICA_VERSION), omc (<< $next)" control

trap 'rm -rf "$PREFIX"' EXIT
python3 -m venv "$PREFIX"
PIP_DISABLE_PIP_VERSION_CHECK=1 "$PREFIX/bin/python3" -m pip install --quiet --no-cache-dir \
  --require-hashes --no-deps --only-binary :all: -r requirements.txt
"$PREFIX/bin/python3" -m pip check
"$PREFIX/bin/python3" -c 'import OMPython, numpy'
site=$("$PREFIX/bin/python3" -c 'import sysconfig; print(sysconfig.get_path("purelib"))')
[ "$site" = "$PREFIX/lib/python3.13/site-packages" ]

doc=$STAGE/usr/share/doc/$PACKAGE/ompython
mkdir -p "$STAGE/opt" "$STAGE/usr/lib/python3/dist-packages" "$doc"
cp -a "$PREFIX" "$STAGE/opt/ompython"
printf '%s\n' "$site" > "$STAGE/usr/lib/python3/dist-packages/$PACKAGE.pth"
find "$STAGE/opt/ompython" -ipath '*ompython-*.dist-info/*' -iname '*licen*' -type f \
  -exec cp {} "$doc/" \; || true
pip_freeze=$("$PREFIX/bin/python3" -m pip freeze --all)
printf '%s\n' "$pip_freeze" > "$doc/installed-packages.txt"
