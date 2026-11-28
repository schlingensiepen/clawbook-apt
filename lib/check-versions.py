#!/usr/bin/env python3
"""Compares the pinned publisher versions with the newest releases.

Reads packages/*/versions.env and upstream/*.env and prints a German
Markdown report. The exit code is always 0: the report informs, raising a
version is a deliberate change (see "Versionen aktualisieren" in README.md).

  lib/check-versions.py [REPOSITORY-ROOT]

Every variable *_VERSION in a versions.env needs an entry in CHECKS below;
a variable without one shows up in the report as "kein Prüfweg hinterlegt".
An upstream/*.env is checked through its URL when that is a GitHub release
asset, or through CHECK_INDEX=<URL of a Packages, Packages.gz or
Packages.xz file> in the env file when the publisher runs an apt
repository.

GH_TOKEN (or GITHUB_TOKEN) raises the rate limit of the GitHub API.
Only the standard library is used.
"""

import gzip
import json
import lzma
import os
import re
import subprocess
import sys
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

TIMEOUT = 30
AGENT = "clawbook-apt-check-versions"
OUTDATED = "**neuer verfügbar**"


def get(url, github=False):
    headers = {"User-Agent": AGENT}
    token = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN")
    if github:
        headers["Accept"] = "application/vnd.github+json"
        if token:
            headers["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(req, timeout=TIMEOUT) as r:
        return r.read()


def get_json(url, github=False):
    return json.loads(get(url, github))


def numeric(version):
    """Sort key for dotted versions; pre-releases (with a letter) sort out."""
    return tuple(int(p) for p in re.findall(r"\d+", version))


def github_latest(repo):
    tag = get_json(f"https://api.github.com/repos/{repo}/releases/latest", github=True)["tag_name"]
    return tag[1:] if tag.startswith("v") else tag


def dotnet_sdk(pinned):
    channel = ".".join(pinned.split(".")[:2])
    data = get_json(f"https://builds.dotnet.microsoft.com/dotnet/release-metadata/{channel}/releases.json")
    return data["latest-sdk"]


def nuget_same_major(package):
    def check(pinned):
        data = get_json(f"https://api.nuget.org/v3-flatcontainer/{package}/index.json")
        major = pinned.split(".")[0]
        stable = [v for v in data["versions"] if "-" not in v and v.split(".")[0] == major]
        return max(stable, key=numeric)
    return check


def pypi(package):
    return lambda pinned: get_json(f"https://pypi.org/pypi/{package}/json")["info"]["version"]


def npm(package):
    return lambda pinned: get_json(f"https://registry.npmjs.org/{package}/latest")["version"]


def github(repo):
    return lambda pinned: github_latest(repo)


def gradle(pinned):
    return get_json("https://services.gradle.org/versions/current")["version"]


def node_same_major(pinned):
    major = "v" + pinned.split(".")[0] + "."
    for entry in get_json("https://nodejs.org/dist/index.json"):
        if entry["version"].startswith(major):
            return entry["version"][1:]
    raise LookupError("no release of this major version")


def maven_central(group, artifact):
    def check(pinned):
        url = f"https://repo1.maven.org/maven2/{group.replace('.', '/')}/{artifact}/maven-metadata.xml"
        versions = [v.text for v in ET.fromstring(get(url)).iter("version")]
        stable = [v for v in versions if re.fullmatch(r"[0-9.]+", v)]
        return max(stable, key=numeric)
    return check


# variable in versions.env -> (name in the report, function pinned -> newest, hint)
CHECKS = {
    "DOTNET_SDK_VERSION": (".NET SDK", dotnet_sdk, "gleiche Reihe (Major.Minor)"),
    "DOTNET_EF_VERSION": ("dotnet-ef", nuget_same_major("dotnet-ef"), "gleiche Hauptversion"),
    "PLATFORMIO_VERSION": ("PlatformIO Core", pypi("platformio"), "dazu `requirements.txt` neu erzeugen"),
    "GRADLE_VERSION": ("Gradle", gradle, ""),
    "PLANTUML_VERSION": ("PlantUML", github("plantuml/plantuml"), ""),
    "NODE_RED_VERSION": ("Node-RED", npm("node-red"), "dazu `package.json` und `package-lock.json`"),
    "NODE_VERSION": ("Node.js (zum Bauen)", node_same_major, "gleiche Hauptversion wie im clawbook-Image"),
    "RUFF_VERSION": ("ruff", github("astral-sh/ruff"), ""),
    "SPRING_CLI_VERSION": ("Spring Boot CLI", maven_central("org.springframework.boot", "spring-boot-cli"), ""),
}


def read_env(path):
    values = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        m = re.match(r"([A-Za-z_][A-Za-z0-9_]*)=(.*)$", line)
        if m:
            values[m.group(1)] = m.group(2).strip().strip("\"'")
    return values


def debian_newest(versions):
    """Highest Debian version; uses dpkg when it is there."""
    best = None
    for v in versions:
        if best is None:
            best = v
            continue
        try:
            newer = subprocess.run(["dpkg", "--compare-versions", v, "gt", best], check=False).returncode == 0
        except OSError:
            newer = numeric(v) > numeric(best)
        if newer:
            best = v
    return best


def apt_index_latest(url, package, arch):
    raw = get(url)
    if url.endswith(".gz"):
        raw = gzip.decompress(raw)
    elif url.endswith(".xz"):
        raw = lzma.decompress(raw)
    found = []
    for block in raw.decode("utf-8", "replace").split("\n\n"):
        fields = dict(re.findall(r"^(Package|Version|Architecture): (.*)$", block, re.M))
        if fields.get("Package") == package and fields.get("Architecture") in (arch, "all"):
            found.append(fields["Version"])
    if not found:
        raise LookupError("package not in the index")
    return debian_newest(found)


def upstream_check(env):
    """-> (pinned, function -> newest, source text) for an upstream/*.env"""
    url = env.get("URL", "")
    if env.get("CHECK_INDEX"):
        return (env.get("VERSION", ""),
                lambda: apt_index_latest(env["CHECK_INDEX"], env.get("PACKAGE", ""), env.get("ARCH", "")),
                "Paketindex des Herausgebers")
    m = re.match(r"https://github\.com/([^/]+/[^/]+)/releases/download/([^/]+)/", url)
    if m:
        repo, tag = m.group(1), m.group(2)
        return (tag[1:] if tag.startswith("v") else tag, lambda: github_latest(repo), f"GitHub-Release {repo}")
    return (env.get("VERSION", ""), None, "")


def cell(text):
    return str(text).replace("|", "\\|").replace("\n", " ")


def main():
    root = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent)
    rows, outdated, unknown = [], 0, 0

    def add(name, where, pinned, newest_fn, hint):
        nonlocal outdated, unknown
        newest, note = "–", ""
        if newest_fn is None:
            note = "kein Prüfweg hinterlegt"
            unknown += 1
        else:
            try:
                newest = newest_fn()
            except Exception as e:  # network, format: report and go on
                note = f"nicht ermittelbar ({type(e).__name__})"
                print(f"check-versions: {name}: {e}", file=sys.stderr)
                unknown += 1
            else:
                if newest != pinned:
                    outdated += 1
                    note = OUTDATED + (f"; {hint}" if hint else "")
        rows.append(f"| {cell(name)} | `{cell(where)}` | {cell(pinned)} | {cell(newest)} | {note} |")

    for path in sorted(root.glob("packages/*/versions.env")):
        for var, pinned in read_env(path).items():
            if not var.endswith("_VERSION"):
                continue
            where = path.relative_to(root).as_posix()
            if var in CHECKS:
                name, fn, hint = CHECKS[var]
                add(name, where, pinned, lambda fn=fn, pinned=pinned: fn(pinned), hint)
            else:
                add(var, where, pinned, None, "")

    for path in sorted(root.glob("upstream/*.env")):
        env = read_env(path)
        pinned, fn, source = upstream_check(env)
        add(f"{env.get('PACKAGE', path.stem)} (Paket des Herausgebers)", path.relative_to(root).as_posix(),
            pinned, fn, source)

    print("## Versions-Bericht clawbook-apt")
    print()
    if outdated:
        print(f"{outdated} Bestandteil(e) haben eine neuere Version beim Herausgeber.")
    else:
        print("Alle prüfbaren Bestandteile sind auf dem Stand des Herausgebers.")
    if unknown:
        print(f"{unknown} Bestandteil(e) ließen sich nicht prüfen.")
    print()
    print("| Bestandteil | Datei | festgelegt | neueste | Hinweis |")
    print("|---|---|---|---|---|")
    print("\n".join(rows))
    print()
    print("Der Bericht ändert nichts. Eine Version heben Sie nach dem Abschnitt")
    print("„Versionen aktualisieren“ im README an: Version und Prüfsumme eintragen,")
    print("Paketversion im `control` erhöhen, Pull Request. Die Abhängigkeiten in den")
    print("Lockfiles (`requirements.txt`, `package-lock.json`) prüft dieser Bericht nicht.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
