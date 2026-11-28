# clawbook-apt

Signiertes apt-Repository mit **Technikpaketen** und **Kursen** für
[clawbook-lehre](https://github.com/schlingensiepen/clawbook-lehre), den
Arbeitsrechner im Container für die Arbeit mit KI-Agenten (Debian 13
„trixie“, amd64).

clawbook selbst ist der allgemeine Kern. Was eine Technik oder ein Kurs
zusätzlich braucht, kommt als Debian-Paket aus diesem Repository:

- Ein **Technikpaket** (`clawbook-…`) bringt die Werkzeuge einer Technik
  mit: Abhängigkeiten auf Debian-Pakete und, wo Debian nichts Passendes
  hat, Dateien des Herausgebers mit fester Version und Prüfsumme. Dazu kommt
  die Liste der VS-Code-Erweiterungen, die im Container gebraucht werden.
- Ein **Kurs** (`kurs-…`) ist ein Meta-Paket, das nur von Technikpaketen
  abhängt. Es liefert die Kursbeschreibung für das VSCodePack unter Windows.
  Mehrere Kurse lassen sich nebeneinander installieren; apt vereinigt ihre
  Abhängigkeiten.

Im Container installieren Sie Pakete am einfachsten mit dem Menü von
`clawbook`. Mit apt geht es direkt so: `sudo apt install kurs-inf`.

Jedes Paket hat eine Nutzer-Doku unter `packages/<paket>/README.md`
(verlinkt in den Tabellen unten). Sie liegt im Paket auch unter
`/usr/share/doc/<paket>/README.md`; im Container zeigt sie
`clawbook pakete info <paket>`. (Debian-Slim-Images lassen
`/usr/share/doc` beim Installieren weg; das clawbook-Image nimmt die
READMEs dieser Pakete mit einer dpkg-Regel wieder auf. Fehlt die Datei,
zeigt `clawbook` die Adresse im Netz.)

Das Repository liegt auf GitHub Pages:
<https://schlingensiepen.github.io/clawbook-apt/>

## Einbindung

Der öffentliche Schlüssel und die Quelle gehören ins Image (im clawbook-Image
ist beides schon eingetragen). Von Hand:

```sh
sudo curl -fsSLo /usr/share/keyrings/clawbook-apt.gpg \
  https://schlingensiepen.github.io/clawbook-apt/clawbook-apt.gpg
sudo tee /etc/apt/sources.list.d/clawbook.sources >/dev/null <<'EOF'
Types: deb
URIs: https://schlingensiepen.github.io/clawbook-apt
Suites: trixie
Components: main
Architectures: amd64
Signed-By: /usr/share/keyrings/clawbook-apt.gpg
EOF
sudo apt update
```

Prüfen Sie nach dem Herunterladen den Fingerabdruck des Schlüssels mit
`gpg --show-keys /usr/share/keyrings/clawbook-apt.gpg`. Er muss so lauten:

```
BCE0 078E 3FAE 6F4D 0F37  060F F521 38F6 DF26 721B
clawbook-apt signing key <noreply@github.com>   (ed25519, gültig bis 2029-10-11)
```

Der Schlüssel liegt auch in diesem Repository unter `keys/`, einmal als
Text (`clawbook-apt.asc`) und einmal binär (`clawbook-apt.gpg`).

## Pakete

| Paket | Inhalt | Herkunft der Bestandteile | VS-Code-Erweiterungen im Container |
|---|---|---|---|
| [`clawbook-python`](packages/clawbook-python/README.md) | pytest, ruff | Debian; ruff vom Herausgeber (Astral) | ms-python.python, ms-python.debugpy, ms-python.vscode-pylance, charliermarsh.ruff |
| [`clawbook-java`](packages/clawbook-java/README.md) | OpenJDK 25, Maven, Gradle 9 | Debian; Gradle von gradle.org nach `/opt/gradle` | vscjava.vscode-java-pack |
| [`clawbook-spring`](packages/clawbook-spring/README.md) | Spring-Boot-CLI (`spring`), hängt von `clawbook-java` ab | Maven Central nach `/opt/spring` | vmware.vscode-boot-dev-pack |
| [`clawbook-dotnet`](packages/clawbook-dotnet/README.md) | .NET SDK 10.0 (LTS), `dotnet-ef` | Microsoft-Tarball, umgepackt nach `/usr/lib/dotnet`; dotnet-ef von nuget.org | ms-dotnettools.csharp, ms-dotnettools.csdevkit |
| [`clawbook-db-postgres`](packages/clawbook-db-postgres/README.md) | PostgreSQL 17 als Dienst für `student` | Debian | ms-ossdata.vscode-pgsql |
| [`clawbook-db-sqlite`](packages/clawbook-db-sqlite/README.md) | sqlite3 | Debian | zknpr.sqlite-explorer |
| [`clawbook-webapi`](packages/clawbook-webapi/README.md) | httpie, xh, hurl, curl | Debian; hurl vom Herausgeber (Orange) | humao.rest-client, anweber.vscode-httpyac |
| [`clawbook-modeling`](packages/clawbook-modeling/README.md) | PlantUML (`plantuml`), Graphviz, Java-25-Laufzeit | Debian; PlantUML-Jar (MIT-Fassung) nach `/opt/plantuml` | jebbs.plantuml |
| [`clawbook-embedded`](packages/clawbook-embedded/README.md) | PlatformIO Core (`pio`), esptool, pyserial | Debian; PlatformIO von PyPI in einer festen Python-Umgebung unter `/opt/platformio` | platformio.platformio-ide |
| [`clawbook-iot`](packages/clawbook-iot/README.md) | mosquitto-clients, paho-mqtt | Debian | – |
| [`clawbook-nodered`](packages/clawbook-nodered/README.md) | Node-RED als Dienst für `student` | npm (Lockfile) nach `/usr/lib/clawbook/node-red` | – |
| [`clawbook-security`](packages/clawbook-security/README.md) | nmap, tshark, gnupg; Mitschneiden ohne sudo | Debian | – |
| [`clawbook-modelica`](packages/clawbook-modelica/README.md) | OpenModelica 1.27 (`omc`, OMEdit, OMPlot, Modelica-Standardbibliothek), OMPython | Pakete des Herausgebers (OSMC), unverändert; OMPython von PyPI in einer festen Python-Umgebung unter `/opt/ompython` | OpenModelica.modelica-language-server |
| [`clawbook-ifc`](packages/clawbook-ifc/README.md) | IfcOpenShell: `ifcopenshell` für Python, `IfcConvert`, Beispielhaus | PyPI in einer festen Python-Umgebung unter `/opt/ifcopenshell`; IfcConvert vom Herausgeber nach `/opt/ifcconvert` | – |
| [`clawbook-craft-anything`](packages/clawbook-craft-anything/README.md) | Craft Anything (`craft-anything`, `craft-anything-cli`), frühe Alpha | Paket des Herausgebers (ArtCraft), unverändert | – |
| `hurl` | unverändertes Paket des Herausgebers | GitHub-Release von Orange | – |
| `omc`, `omc-common`, `libomc`, `libomcsimulation`, `libomccpp`, `omplot`, `libomplot`, `omedit`, `libomsimulator`, `libomsensplugin`, `omlibrary` | unveränderte Pakete des Herausgebers (OpenModelica 1.27.2) | build.openmodelica.org, Suite `trixie`, Komponente `release` | – |
| `craft-anything` | unverändertes Paket des Herausgebers | GitHub-Release von storytold/craft-anything | – |

| Kurs | Titel | Technikpakete |
|---|---|---|
| [`kurs-inf`](packages/kurs-inf/README.md) | Ingenieurinformatik | clawbook-spring (mit clawbook-java), clawbook-webapi, clawbook-db-sqlite |
| [`kurs-swe`](packages/kurs-swe/README.md) | Softwareengineering | clawbook-spring, clawbook-dotnet, clawbook-db-postgres, clawbook-db-sqlite, clawbook-webapi, clawbook-modeling |
| [`kurs-iot`](packages/kurs-iot/README.md) | IoT | clawbook-embedded, clawbook-iot, clawbook-nodered, clawbook-security, clawbook-webapi |
| [`kurs-energiewender`](packages/kurs-energiewender/README.md) | Energie-Wender | clawbook-modelica, clawbook-ifc, clawbook-python |

Die Versionen der Fremdbestandteile stehen in `packages/<paket>/versions.env`
und in den Lockfiles (`requirements.txt`, `package-lock.json`), die der
unverändert übernommenen Pakete in `upstream/<paket>.env`.

### Hinweise zu einzelnen Paketen

- **Dienste** (`clawbook-db-postgres`, `clawbook-nodered`) laufen unter
  s6-overlay als Benutzer `student`. Das Paket meldet den Dienst beim
  Installieren sofort an und beim Entfernen wieder ab. s6-overlay liest
  `/etc/services.d` sonst nur beim Containerstart.
- **PostgreSQL:** Die Daten liegen in `~/.local/share/postgresql/17` und
  überstehen damit ein neues Image. Beim ersten Start legt der Dienst die
  Datenbank `student` an (dauert einige Sekunden); danach genügt `psql`.
  Über TCP (`localhost:5432`, etwa für VS Code) geht es ohne Passwort, weil
  der Container nur einen Benutzer hat. Der Port darf deshalb nicht nach
  außen veröffentlicht werden. Den Standard-Cluster unter
  `/var/lib/postgresql` entfernt das Paket. Bei einer neuen Hauptversion
  (künftiges Debian) braucht es `pg_upgrade`.
- **Node-RED:** Der Editor hat keine Anmeldung und hört deshalb nur auf
  `127.0.0.1:1880`. In VS Code erreichen Sie ihn über „Ports“ →
  Weiterleitung. Die Flows liegen in `~/.node-red`. Node.js (ab 22.9) kommt
  aus dem clawbook-Image und ist darum keine Paketabhängigkeit.
- **.NET:** `DOTNET_CLI_TELEMETRY_OPTOUT=1` und `DOTNET_NOLOGO=1` stehen in
  `/etc/profile.d/clawbook-dotnet.sh` und in einem markierten Block in
  `/etc/environment`. So gelten sie auch für SSH-Sitzungen ohne Login-Shell,
  wie VS Code sie startet. `dotnet-ef` liegt unter `/usr/lib/dotnet-tools`.
- **tshark:** `dumpcap` bekommt nur die Fähigkeit `cap_net_raw`, gehört
  `root:wireshark` (Modus 0754), und `student` kommt in die Gruppe
  `wireshark`. Debians eigener Weg setzt zusätzlich `cap_net_admin`; Docker
  erlaubt diese Fähigkeit standardmäßig nicht, deshalb würde `dumpcap` dann
  gar nicht starten. Ein dpkg-Trigger setzt die Rechte nach jedem Update von
  `wireshark-common` neu. Die neue Gruppe gilt ab der nächsten Anmeldung.
- **PlatformIO:** Plattformen und Toolchains (für ESP32 mit pioarduino etwa 6 GB, nur auf Nachfrage vorgeladen) lädt
  PlatformIO selbst nach `~/.platformio`, beim ersten Build oder durch
  `clawbook`. Ein gemeinsames, schreibgeschütztes Verzeichnis unterstützt
  PlatformIO nicht. Die Kursbeschreibung von `kurs-iot` stellt die
  Erweiterung auf den mitgelieferten `pio` um
  (`platformio-ide.useBuiltinPIOCore: false`).
- **Python-Bibliotheken unter `/opt`** (`clawbook-modelica`,
  `clawbook-ifc`): OMPython und ifcopenshell liegen je in einer festen
  Python-Umgebung. Eine `.pth`-Datei in
  `/usr/lib/python3/dist-packages` hängt deren `site-packages` ans Ende
  des Suchpfads von `python3`. So gehen `import OMPython` und
  `import ifcopenshell` ohne Aktivieren, auch beide im selben Skript;
  Pakete aus Debian behalten Vorrang. Eigene Umgebungen sehen die
  Bibliotheken mit `--system-site-packages`. Beide Lockfiles halten
  `numpy` und `pyparsing` auf derselben Version.
- **OpenModelica:** Das Image bekommt keine fremde Paketquelle und keinen
  fremden Schlüssel. Die elf Pakete des Herausgebers liegen unverändert
  in diesem Repository; ihre Prüfsummen stammen aus dem Index des
  Herausgebers, dessen Signatur beim Übernehmen geprüft wurde. Mit den
  Abhängigkeiten aus Debian (Compiler, Qt 6) belegt die Installation
  etwa 2,2 GB. `Modelica.Fluid.Examples.HeatingSystem` braucht in
  OpenModelica 1.27.2 die Übersetzungsoption `--tearingHeuristic=MC2`;
  das Beispiel `Heizung.mo` im Paket setzt sie.
- **Craft Anything:** Das Werkzeug ändert sich fast wöchentlich.
  `clawbook-craft-anything` legt deshalb
  `/usr/share/clawbook/update-beim-start.d/clawbook-craft-anything` an
  (ein Paketname je Zeile, hier `craft-anything`); das clawbook-Image
  bietet für diese Pakete beim Start eine Aktualisierung an. Eine neue
  Version kommt erst an, wenn `upstream/craft-anything.env` hier
  angehoben ist.
- **Gradle, Maven:** `maven` zieht in Debian zusätzlich OpenJDK 21 mit; `java`
  zeigt trotzdem auf 25.

## Aufbau dieses Repositorys

```
build.sh                    baut alle Pakete und das signierte Repository nach public/
lib/                        Hilfsfunktionen (Download mit Prüfsumme, index.html),
                            Versions-Bericht, Anheben von Herausgeber-Paketen
keys/                       öffentlicher Signaturschlüssel
packages/<paket>/
  control                   Paketfelder, u. a. X-Clawbook-Art: technik | kurs
  README.md                 Nutzer-Doku (landet unter /usr/share/doc/<paket>/)
  copyright                 Lizenzen (landet unter /usr/share/doc/<paket>/)
  vscode-extensions.list    VS-Code-Erweiterungen im Container (Technikpakete)
  vscode.json               Kursbeschreibung, Format 1 (nur Kurse)
  files/                    mitgelieferte Dateien, so wie sie im System liegen
  versions.env, fetch.sh    Fremdbestandteile: Version, Prüfsumme, Einbau
  postinst, prerm, ...      Maintainer-Skripte, wo nötig
upstream/<paket>.env        unverändert übernommene .deb von Herausgebern (Version, Prüfsumme)
upstream/auto-update.txt    Herausgeber-Pakete, für die ein Workflow Pull Requests anlegt
test/                       Test mit Docker (Bau und Installation), lokal und in der CI
.github/workflows/          test.yml (Bau und Installationstest), check.yml (Pull
                            Requests), publish.yml (main → Pages),
                            check-versions.yml, upstream-update.yml (wöchentlich)
```

`build.sh` legt die Dateien eines Pakets so ab:

- `vscode-extensions.list` → `/usr/share/clawbook/vscode-extensions.d/<paket>.list`
- `vscode.json` → `/usr/share/clawbook/kurse/<kennung>/vscode.json`

Die Pakete baut `dpkg-deb`, den Index `apt-ftparchive`, signiert wird mit
`gpg` (`InRelease` und `Release.gpg`). Komponente `main`, Architektur
`amd64`. Der Index liegt unter `dists/trixie/`; die Datei `Release`
nennt Codename `trixie` und Suite `stable`. Eingebunden wird er über den
Codename (`Suites: trixie`, wie oben).

## Bauen und testen

Die CI veröffentlicht nur geprüfte Pakete. Bei jedem Push nach `main`
läuft sie in drei Schritten:

1. **Bauen und testen** (`test.yml`): Sie baut alle Pakete in einem
   Debian-trixie-Container und signiert das Ergebnis mit einem
   Wegwerf-Schlüssel. Dann startet sie einen Container aus dem
   clawbook-Image (`ghcr.io/schlingensiepen/clawbook-lehre:latest`),
   installiert dort alle Pakete aus dem frisch gebauten Repository und
   führt `test/smoke.sh` aus. Dieser Schritt kennt keine Secrets.
2. **Signieren:** Nur wenn der Test bestanden ist, prüft
   `./build.sh --sign-only` die getesteten Dateien gegen ihren Index und
   ersetzt Schlüssel und Signaturen durch die echten (Secrets
   `APT_SIGNING_KEY` und `APT_SIGNING_FPR`). Veröffentlicht werden also
   genau die Dateien, die getestet wurden.
3. **Veröffentlichen** nach GitHub Pages.

Schlägt der Test fehl, bleibt der veröffentlichte Stand, wie er war. Bei
Pull Requests läuft nur Schritt 1 (`check.yml`). Ein Lauf bis zur
Veröffentlichung dauert etwa zehn bis fünfzehn Minuten.

Lokal mit Docker, mit denselben Skripten wie in der CI:

```sh
test/run-docker.sh                 # bauen (Testschlüssel) und in clawbook-lehre:local testen
./build.sh --check                 # nur die Paketdefinitionen prüfen
test/dotnet-environment.sh         # /etc/environment-Block von clawbook-dotnet (ohne Docker)
```

Der lokale Bau signiert mit einem Wegwerf-Schlüssel. Das Ergebnis in
`public/` darf deshalb nicht veröffentlicht werden. `build.sh` prüft, dass
der Signaturschlüssel zu `keys/clawbook-apt.asc` passt; nur der Test setzt
dafür ausdrücklich `PUBLIC_KEY` auf den Testschlüssel. `clawbook-embedded`,
`clawbook-modelica` und `clawbook-ifc` müssen als root in einem frischen
Container gebaut werden: Die Python-Umgebung entsteht an ihrem
endgültigen Ort (`/opt/platformio`, `/opt/ompython`, `/opt/ifcopenshell`),
denn eine venv lässt sich nicht verschieben.

## Versionen aktualisieren

Zwei Workflows melden montags, was sich bei den Herausgebern getan hat.
Beide veröffentlichen nichts:

- **`check-versions`** vergleicht alle festgelegten Versionen
  (`packages/*/versions.env`, `upstream/*.env`) mit den neuesten Releases.
  Der Bericht steht in der Zusammenfassung des Laufs und in einem Issue
  „Versions-Bericht“, das der Workflow jede Woche neu schreibt. Lokal:
  `lib/check-versions.py`. Eine neue Variable `…_VERSION` braucht einen
  Eintrag in `CHECKS` in diesem Skript; ein Herausgeber-Paket aus einem
  apt-Repository braucht in seiner `.env` die Zeile
  `CHECK_INDEX=<Adresse der Packages-Datei>`. Die Abhängigkeiten in den
  Lockfiles prüft der Bericht nicht.
- **`upstream-update`** legt für die Herausgeber-Pakete aus
  `upstream/auto-update.txt` einen Pull Request an, wenn es ein neueres
  GitHub-Release gibt. Er hebt VERSION, URL und SHA256 an. Vorher prüft
  `lib/update-upstream.sh` die Prüfsumme gegen den Digest des Releases und
  gegen `SHA256SUMS.txt` und dessen Signatur gegen den Schlüssel, dessen
  Fingerabdruck in `auto-update.txt` steht. Gemergt wird von Hand. Den
  Installationstest startet der Workflow für den Branch selbst; er steht
  unter „Actions“ (Pull Requests eines Workflows lösen `check` nicht von
  allein aus). Lehnen Sie einen solchen Pull Request ab, lassen Sie den
  Branch stehen; sonst legt der Workflow ihn in der nächsten Woche neu an.

Von Hand:

1. In `packages/<paket>/versions.env` Version **und** Prüfsumme des
   Herausgebers eintragen. Bei PlatformIO, OMPython und ifcopenshell
   `requirements.txt` neu erzeugen
   (`uv pip compile --generate-hashes --python-version 3.13`; bei OMPython
   mit `numpy` und `pyparsing` in den Versionen von `clawbook-ifc` als
   Vorgabe, Option `-c`), bei Node-RED `package.json` und
   `package-lock.json`. Weicht eine Prüfsumme ab, bricht der Bau ab.
   Bei unverändert übernommenen Paketen (`upstream/<paket>.env`) `VERSION`,
   `URL` und `SHA256` eintragen und vorher die Signatur des Herausgebers
   prüfen: bei OpenModelica die des Index (`Release.gpg`), bei Craft
   Anything die der Datei (`.deb.asc`). OpenModelica besteht aus elf
   Paketen derselben Version; alle zusammen anheben.
2. Im `control` die Paketversion erhöhen, z. B. `0.8.0-1` → `0.8.0-2`. Ohne
   neue Version spielt apt die Änderung nicht ein.
3. Pull Request; nach dem Merge veröffentlicht die CI.

## Einen Kurs ergänzen (Pull Request)

Kurs-Repositories ergänzen ihren Kurs per Pull Request hier, nicht über eine
eigene Paketquelle.

1. Verzeichnis `packages/kurs-<kürzel>/` anlegen. Die Kennung heißt wie das
   Kurs-Repository.
2. `control` nach dem Muster von `packages/kurs-inf/control`:
   `Package` = Kennung, `Architecture: all`, `X-Clawbook-Art: kurs`,
   `Depends:` nur auf `clawbook-…`-Pakete. Kurzbeschreibung `Kurs <Titel>`.
3. `copyright` wie bei den anderen Kursen, `README.md` (Nutzer-Doku)
   nach dem Muster von `packages/kurs-inf/README.md`.
4. `vscode.json` (Format 1) mit diesen Feldern:
   - `kennung` = Paketname
   - `titel`
   - `ordner` (`/home/student/source`)
   - `links`: zuerst das Kurs-Repository, dann
     `https://github.com/schlingensiepen/lehre`
   - `windows.erweiterungen` (mindestens `ms-vscode-remote.remote-ssh`)
   - `container.erweiterungen`: nur Zusätze, die kein Technikpaket schon
     mitbringt
   - `einstellungen`
5. `./build.sh --check` ausführen.

Ein Kurs-Paket enthält keine eigenen Dateien außer der Kursbeschreibung
und der Doku,
keine Maintainer-Skripte, keine fremden Quellen und keine fremden
Schlüssel; `build.sh --check` prüft das. Fehlt ein Werkzeug, gehört es in
ein (neues) Technikpaket.

## Lizenz

Die Paketierung (Skripte, Paketdefinitionen) steht unter der Apache
License 2.0 (`LICENSE`). Die mitgelieferten Fremdbestandteile behalten ihre
eigenen Lizenzen; sie stehen in `/usr/share/doc/<paket>/copyright` des
jeweiligen Pakets.
