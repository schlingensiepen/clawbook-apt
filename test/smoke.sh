#!/bin/bash
# Smoke test of all packages, run as root inside a running clawbook
# container (s6 as PID 1) with the repository at REPO_URL.
#
#   REPO_URL   apt source (default file:///srv/clawbook-apt)
#   KEY_FILE   public key to trust (default <repo>/clawbook-apt.gpg)
#   PACKAGES   packages to install (default: all courses, clawbook-python
#              and clawbook-craft-anything)
set -uo pipefail

REPO_URL=${REPO_URL:-file:///srv/clawbook-apt}
KEY_FILE=${KEY_FILE:-}
PACKAGES=${PACKAGES:-"kurs-inf kurs-swe kurs-iot kurs-energiewender clawbook-python clawbook-craft-anything"}
FAILS=0
SKIPS=0

ok()  { printf 'OK    %s\n' "$*"; }
bad() { printf 'FAIL  %s\n' "$*"; FAILS=$((FAILS + 1)); }
skip() { printf 'SKIP  %s\n' "$*"; SKIPS=$((SKIPS + 1)); }
# The RDP screen of the image: XWayland on display :0. An image or a test
# setup without it cannot show windows; window checks are skipped then.
have_display() { [ -S /tmp/.X11-unix/X0 ]; }
# check DESCRIPTION COMMAND... (command runs as student in a login shell)
check() {
  local desc=$1 out; shift
  if out=$(runuser -l student -c "$*" 2>&1); then
    ok "$desc: $(printf '%s' "$out" | head -n 1)"
  else
    bad "$desc: $(printf '%s' "$out" | tail -n 3 | tr '\n' ' ')"
  fi
}
# wait_for SECONDS COMMAND...
wait_for() {
  local n=$1; shift
  for _ in $(seq "$n"); do "$@" >/dev/null 2>&1 && return 0; sleep 1; done
  return 1
}

echo "== apt source $REPO_URL"
if [ -n "$KEY_FILE" ]; then
  install -m 0644 "$KEY_FILE" /usr/share/keyrings/clawbook-apt.gpg
else
  curl -fsSL "$REPO_URL/clawbook-apt.gpg" -o /usr/share/keyrings/clawbook-apt.gpg 2>/dev/null \
    || cp "${REPO_URL#file://}/clawbook-apt.gpg" /usr/share/keyrings/clawbook-apt.gpg
fi
cat > /etc/apt/sources.list.d/clawbook.sources <<EOF
Types: deb
URIs: $REPO_URL
Suites: trixie
Components: main
Architectures: amd64
Signed-By: /usr/share/keyrings/clawbook-apt.gpg
EOF
upd=$(apt-get update 2>&1)
if grep -qiE '^(W|E):|NO_PUBKEY|not signed|BADSIG' <<<"$upd"; then
  bad "apt-get update: $(grep -iE '^(W|E):' <<<"$upd" | head -n 3 | tr '\n' ' ')"
else
  ok "apt-get update (signature valid)"
fi
apt-cache policy kurs-inf | sed -n '1,4p'

# The slim base image drops /usr/share/doc/* except copyright; the clawbook
# image (0.9 and later) re-includes the READMEs of the packages. Older images
# lack that rule: add it here, so the test sees what the packages ship.
if [ ! -e /etc/dpkg/dpkg.cfg.d/zz-clawbook-doc ]; then
  printf '%s\n' 'path-include /usr/share/doc/clawbook-*/README.md' \
    'path-include /usr/share/doc/kurs-*/README.md' > /etc/dpkg/dpkg.cfg.d/zz-clawbook-doc
  echo "note: added dpkg rule zz-clawbook-doc (image older than 0.9)"
fi

# Sources and keys apt trusts before the packages come in (the key of this
# repository is in already). No package may add to them.
apt_trust() {
  { ls -1 /etc/apt/sources.list.d /etc/apt/trusted.gpg.d /etc/apt/keyrings /usr/share/keyrings 2>/dev/null
    grep -hsE '^(deb|URIs:)' /etc/apt/sources.list /etc/apt/sources.list.d/* 2>/dev/null; } | sort
}
apt_trust > /tmp/apt-trust.before

echo "== install: $PACKAGES"
start=$(date +%s)
# shellcheck disable=SC2086
if DEBIAN_FRONTEND=noninteractive apt-get install -y -q $PACKAGES > /tmp/install.log 2>&1; then
  ok "apt-get install ($(( $(date +%s) - start )) s)"
else
  bad "apt-get install"; tail -n 30 /tmp/install.log
fi
grep -iE 'warn|error' /tmp/install.log | grep -v 'debconf' | head -n 10
dpkg-query -W -f='${Package}\t${Version}\t${X-Clawbook-Art}\t${Installed-Size}\n' 'clawbook-*' 'kurs-*' hurl \
  omc omedit omlibrary craft-anything

echo "== no foreign apt sources or keys"
apt_trust > /tmp/apt-trust.after
added=$(comm -13 /tmp/apt-trust.before /tmp/apt-trust.after | tr '\n' ' ')
if [ -z "$added" ]; then
  ok "sources and key directories unchanged by the installation"
else
  bad "added to apt sources or key directories: $added"
fi
foreign=$(grep -rilsE 'openmodelica|storytold|artcraft|craft-anything|ifcopenshell' \
  /etc/apt/sources.list /etc/apt/sources.list.d /etc/apt/trusted.gpg.d /etc/apt/keyrings /usr/share/keyrings 2>/dev/null | tr '\n' ' ')
for f in /etc/apt/trusted.gpg.d/* /etc/apt/keyrings/* /usr/share/keyrings/*; do
  [ -f "$f" ] || continue
  if gpg --batch --show-keys "$f" 2>/dev/null | grep -qiE 'openmodelica|artcraft|craft anything'; then foreign="$foreign$f "; fi
done
if [ -z "$foreign" ]; then
  ok "no source or key of OpenModelica, IfcOpenShell or Craft Anything"
else
  bad "foreign source or key: $foreign"
fi

echo "== user documentation"
missing=""
for p in $(dpkg-query -W -f='${Package}\n' 'clawbook-*' 'kurs-*'); do
  [ -s "/usr/share/doc/$p/README.md" ] || missing="$missing $p"
done
if [ -z "$missing" ]; then ok "README.md in /usr/share/doc of every package"; else bad "README.md missing:$missing"; fi

echo "== clawbook-python"
check "ruff"            ruff --version
check "pytest"          pytest --version
echo "== clawbook-java"
check "java 25"         "java -version 2>&1 | grep -q '\"25' && java -version 2>&1 | head -n 1"
check "maven"           "mvn -v | head -n 1"
check "gradle"          "gradle --version --no-daemon | grep -E '^Gradle '"
echo "== clawbook-spring"
check "spring"          spring --version
echo "== clawbook-dotnet"
check "dotnet"          dotnet --version
check "dotnet ef (first use, no warning)" 'rm -rf ~/.dotnet; out=$(dotnet ef --version 2>&1); echo "$out" | tr "\n" " "; ! echo "$out" | grep -qi "issue was encountered"'
check "telemetry off (login shell)" 'test "$DOTNET_CLI_TELEMETRY_OPTOUT" = 1 && echo DOTNET_CLI_TELEMETRY_OPTOUT=$DOTNET_CLI_TELEMETRY_OPTOUT'
if grep -q '^DOTNET_CLI_TELEMETRY_OPTOUT=1' /etc/environment; then ok "telemetry off (/etc/environment)"; else bad "telemetry not in /etc/environment"; fi
# Non-interactive SSH session without login shell, as VS Code Remote-SSH starts it.
check "telemetry off (ssh, no login shell)" 'ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i ~/.ssh/id_ed25519 student@127.0.0.1 "echo DOTNET_CLI_TELEMETRY_OPTOUT=\$DOTNET_CLI_TELEMETRY_OPTOUT" | grep -x "DOTNET_CLI_TELEMETRY_OPTOUT=1"'
check "dotnet new + run" "rm -rf /tmp/dn && dotnet new console -o /tmp/dn >/dev/null && dotnet run --project /tmp/dn"
# End marker lost (file edited by hand): the next configure must not take
# the lines after the block with it.
sed -i '/^# <<< clawbook-dotnet <<<$/d' /etc/environment
echo "CLAWBOOK_SMOKE_KEEP=1" >> /etc/environment
sh /var/lib/dpkg/info/clawbook-dotnet.postinst configure
if grep -qx 'CLAWBOOK_SMOKE_KEEP=1' /etc/environment \
  && [ "$(grep -c '^DOTNET_CLI_TELEMETRY_OPTOUT=1$' /etc/environment)" = 1 ] \
  && [ "$(tail -n 1 /etc/environment)" = '# <<< clawbook-dotnet <<<' ]; then
  ok "configure with a damaged block keeps the rest of /etc/environment"
else
  bad "configure with a damaged block: $(tr '\n' '|' < /etc/environment)"
fi
echo "== clawbook-db-postgres"
if wait_for 30 test -S /run/postgresql/.s.PGSQL.5432; then ok "postgres socket"; else bad "postgres socket missing"; fi
check "psql (peer)"     "psql -Atc 'select version()'"
check "psql (tcp)"      "psql -h localhost -d postgres -Atc 'select current_user'"
check "data in home"    "test -s ~/.local/share/postgresql/17/PG_VERSION && echo ~/.local/share/postgresql/17"
check "no /var/lib cluster" "test -z \"\$(pg_lsclusters -h)\" && echo none"
echo "== clawbook-db-sqlite"
check "sqlite3"         "sqlite3 :memory: 'select sqlite_version()'"
echo "== clawbook-webapi"
check "httpie"          http --version
check "xh"              xh --version
check "hurl"            "hurl --version | head -n 1"
echo "== clawbook-modeling"
check "plantuml"        "plantuml -version | head -n 1"
check "plantuml render" "printf '@startuml\nA -> B: test\n@enduml\n' | plantuml -pipe -tpng | head -c 4 | od -An -c | tr -d ' ' | grep -q PNG && echo PNG ok"
check "graphviz"        "dot -V 2>&1"
echo "== clawbook-embedded"
check "pio"             pio --version
check "esptool"         "(command -v esptool || command -v esptool.py) && (esptool version 2>/dev/null || esptool.py version) | tail -n 1"
check "pyserial"        "python3 -c 'import serial; print(\"pyserial\", serial.__version__)'"
echo "== clawbook-iot"
check "mosquitto_pub"   "mosquitto_pub --help | head -n 1"
check "paho-mqtt"       "python3 -c 'import paho.mqtt; print(\"paho-mqtt\", paho.mqtt.__version__)'"
echo "== clawbook-nodered"
if wait_for 60 curl -fs http://127.0.0.1:1880/; then ok "node-red http 200 on 127.0.0.1:1880"; else bad "node-red not answering"; fi
listen=$(ss -ltn 2>/dev/null | awk '$4 ~ /:1880$/ { print $4 }')
if [ "$listen" = "127.0.0.1:1880" ]; then ok "node-red listens only on $listen"; else bad "node-red listens on '$listen'"; fi
check "node-red user dir" "test -d ~/.node-red && echo ~/.node-red"
echo "== clawbook-security"
check "nmap"            "nmap --version | head -n 1"
check "dumpcap caps"    "/usr/sbin/getcap /usr/bin/dumpcap"
check "student in wireshark" "id -nG | tr ' ' '\n' | grep -x wireshark"
check "tshark -D"       "tshark -D | head -n 1"
check "capture as student" "timeout 10 tshark -i lo -c 1 -f 'tcp port 1880' -q -w /tmp/cap.pcap & sleep 2; curl -s http://127.0.0.1:1880/ >/dev/null; wait; test -s /tmp/cap.pcap && echo captured"
apt-get install -y -q --reinstall wireshark-common >/dev/null 2>&1
if getcap /usr/bin/dumpcap | grep -q 'cap_net_raw=eip' && [ "$(stat -c %U:%G:%a /usr/bin/dumpcap)" = root:wireshark:754 ]; then
  ok "trigger after reinstall of wireshark-common: $(getcap /usr/bin/dumpcap), $(stat -c %U:%G:%a /usr/bin/dumpcap)"
else
  bad "trigger: $(getcap /usr/bin/dumpcap) $(stat -c %U:%G:%a /usr/bin/dumpcap)"
fi
echo "== clawbook-modelica"
check "omc"             "omc --version"
check "omc: TwoMasses"  "mkdir -p /tmp/om-zm && cd /tmp/om-zm && omc /usr/share/clawbook-modelica/beispiele/ZweiMassen.mos | grep -m1 'finished successfully'"
check "omc: heating system" "mkdir -p /tmp/om-hz && cd /tmp/om-hz && omc /usr/share/clawbook-modelica/beispiele/heizung.mos > out.log 2>&1; grep -q 'simulation finished successfully' out.log && grep -E '^6000 +[0-9.]+ +[0-9.]+' out.log | sed 's/^/t, forward, return: /'"
check "OMPython (system python)" "python3 -c 'import OMPython, sys; print(OMPython.__file__)' | grep /opt/ompython/"
check "OMPython: heating system" "cd /tmp && python3 /usr/share/clawbook-modelica/beispiele/heizung.py > heizung.out 2> heizung.err || { tail -n 3 heizung.err; exit 1; }; test \$(grep -c -E '^ *6000 +[0-9.]+ +[0-9.]+\$' heizung.out) = 1 && tail -n 1 heizung.out | sed 's/^ */t, forward, return: /'"
# OMEdit on the RDP screen (XWayland): it has to survive 20 seconds.
if ! wait_for 30 have_display; then
  skip "OMEdit starts under XWayland: no display :0 (/tmp/.X11-unix/X0 missing)"
else
check "OMEdit starts under XWayland" "DISPLAY=:0 timeout 20 OMEdit /usr/share/clawbook-modelica/beispiele/Heizung.mo >/tmp/omedit.log 2>&1; rc=\$?; test \$rc = 124 && echo 'ran 20 s without crash' || { tail -n 3 /tmp/omedit.log; false; }"
fi
echo "== clawbook-ifc"
check "ifcopenshell (system python)" "python3 -c 'import ifcopenshell; print(\"ifcopenshell\", ifcopenshell.version, ifcopenshell.__file__)' | grep /opt/ifcopenshell/"
check "IfcSpace and IfcSpaceHeater" "python3 /usr/share/clawbook-ifc/beispiele/raeume-und-heizkoerper.py > /tmp/ifc.out && grep -q 'IfcSpace): 3' /tmp/ifc.out && grep -q 'IfcSpaceHeater): 3' /tmp/ifc.out && grep -c -E 'R0[123]' /tmp/ifc.out"
check "write the example building" "cd /tmp && python3 /usr/share/clawbook-ifc/beispiele/beispielhaus-erzeugen.py /tmp/haus.ifc"
check "IfcConvert"      "IfcConvert --version"
check "IfcConvert to obj" "rm -f /tmp/haus.obj /tmp/haus.mtl; IfcConvert /usr/share/clawbook-ifc/beispiele/beispielhaus.ifc /tmp/haus.obj >/dev/null 2>&1; grep -c '^v ' /tmp/haus.obj"
check "both libraries in one script" "python3 -c 'import ifcopenshell, OMPython, numpy; print(\"numpy\", numpy.__version__, numpy.__file__)'"
check "venv with system packages" "rm -rf /tmp/venv-ew && python3 -m venv --system-site-packages /tmp/venv-ew && /tmp/venv-ew/bin/python -c 'import ifcopenshell, OMPython; print(\"ok\")'"
echo "== clawbook-craft-anything"
check "craft-anything-cli --version" "craft-anything-cli --version | grep -E '^craft-anything-cli [0-9]+\.[0-9]+'"
# doctor: the exit code counts. Its JSON report is evaluated only while it
# has the layout of 0.6.1 (the tool is an early alpha and changes often).
if runuser -l student -c "craft-anything-cli doctor" > /tmp/doctor.json 2> /tmp/doctor.err; then
  ok "doctor exit code 0"
else
  bad "doctor exit code $?: $(tail -n 2 /tmp/doctor.err | tr '\n' ' ')"
fi
doctor=$(python3 - /tmp/doctor.json <<'PYEOF'
import json, sys
try:
    d = json.load(open(sys.argv[1], encoding="utf-8"))
    checks = d["checks"]
    fits = (isinstance(d["healthy"], bool) and isinstance(checks, list) and bool(checks)
            and all(isinstance(c, dict) and "name" in c and "status" in c for c in checks))
except Exception:
    fits = False
if not fits:
    print("SCHEMA")
    sys.exit(0)
failed = [c["name"] for c in checks if c["status"] not in ("ok", "info", "warn")]
print("OK" if d["healthy"] and not failed else "BAD",
      "healthy", d["healthy"], len(checks), "checks", " ".join(failed))
PYEOF
)
case $doctor in
  OK*)    ok "doctor report: ${doctor#OK }" ;;
  SCHEMA) skip "doctor report: output is not the JSON layout of 0.6.1 (checks, healthy); adapt this test" ;;
  *)      bad "doctor report: ${doctor#BAD }" ;;
esac
if [ "$(cat /usr/share/clawbook/update-beim-start.d/clawbook-craft-anything 2>/dev/null)" = craft-anything ]; then
  ok "update-beim-start.d/clawbook-craft-anything: craft-anything"
else
  bad "update-beim-start.d/clawbook-craft-anything missing or wrong"
fi
if ! wait_for 30 have_display; then
  skip "craft-anything window under XWayland: no display :0 (/tmp/.X11-unix/X0 missing)"
else
check "craft-anything window under XWayland" "DISPLAY=:0 timeout 20 craft-anything >/tmp/craft.log 2>&1; rc=\$?; test \$rc = 124 && echo 'ran 20 s without crash' || { tail -n 3 /tmp/craft.log; false; }"
fi
echo "== VS Code lists and course descriptions"
ls /usr/share/clawbook/vscode-extensions.d/
check "clawbook stand"  "clawbook stand --json | python3 -c 'import json,sys; d=json.load(sys.stdin); print(len(d[\"pakete\"]), \"Pakete,\", len(d[\"vscode\"][\"container\"][\"erweiterungen\"]), \"Erweiterungen\")'"
for k in kurs-inf kurs-swe kurs-iot kurs-energiewender; do
  check "clawbook kurs vscode $k" "clawbook kurs vscode $k | head -n 1"
done

echo "== removal of the service packages"
apt-get remove -y -q clawbook-db-postgres clawbook-nodered kurs-swe kurs-iot >/dev/null 2>&1
sleep 3
if [ ! -e /run/service/postgresql ] && [ ! -e /run/service/node-red ]; then ok "services unregistered"; else bad "service dirs still in /run/service"; fi
if ! pgrep -x postgres >/dev/null && ! pgrep -f node-red/red.js >/dev/null; then ok "services stopped"; else bad "processes still running"; fi
# Again without end marker: removal takes only the lines of the package.
sed -i '/^# <<< clawbook-dotnet <<<$/d' /etc/environment
echo "CLAWBOOK_SMOKE_KEEP=2" >> /etc/environment
apt-get remove -y -q clawbook-dotnet >/dev/null 2>&1
if ! grep -q -e clawbook-dotnet -e '^DOTNET_' /etc/environment; then ok "dotnet block removed from /etc/environment"; else bad "dotnet block left in /etc/environment"; fi
if [ "$(grep -c '^CLAWBOOK_SMOKE_KEEP=' /etc/environment)" = 2 ]; then ok "removal with a damaged block keeps the rest of /etc/environment"; else bad "removal with a damaged block: $(tr '\n' '|' < /etc/environment)"; fi
sed -i '/^CLAWBOOK_SMOKE_KEEP=/d' /etc/environment

echo "== removal of the Python environments"
# root imports once, so Python leaves __pycache__ directories behind.
python3 -c 'import OMPython, ifcopenshell' 2>/dev/null
pyc=$(find /opt/ompython /opt/ifcopenshell -name '*.pyc' 2>/dev/null | wc -l)
apt-get remove -y -q kurs-energiewender clawbook-modelica clawbook-ifc >/dev/null 2>&1
if [ ! -e /opt/ompython ] && [ ! -e /opt/ifcopenshell ] && [ ! -e /opt/ifcconvert ]; then
  ok "/opt/ompython, /opt/ifcopenshell and /opt/ifcconvert removed ($pyc compiled files before)"
else
  bad "left behind: $(ls -d /opt/ompython /opt/ifcopenshell /opt/ifcconvert 2>/dev/null | tr '\n' ' ')"
fi
if python3 -c 'import sys; sys.exit(any("/opt/" in p for p in sys.path))'; then ok ".pth entries gone"; else bad ".pth entry left in sys.path"; fi

echo "== result: $FAILS failure(s), $SKIPS skipped"
[ "$FAILS" = 0 ]
