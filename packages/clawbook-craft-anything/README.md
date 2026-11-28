# clawbook-craft-anything — Software untersuchen und nachbauen lassen

Dieses Paket bringt Craft Anything mit. Sie zeigen dem Werkzeug eine
Website, ein Programm oder ein Spiel und sagen, was Sie haben wollen;
es untersucht das Original, lässt einen Coding-Agenten ein neues
Projekt bauen, vergleicht das Ergebnis mit dem Original und bessert
nach.

Craft Anything ist eine **frühe Alpha**: Es ändert sich fast
wöchentlich, und nicht alles funktioniert schon.

## Was drin ist

| Werkzeug | Version | Befehl | Herkunft |
|---|---|---|---|
| Craft Anything (Oberfläche) | 0.6.1 | `craft-anything` | ArtCraft (Herausgeber), unverändertes Paket |
| Craft Anything (Kommandozeile, MCP-Server) | 0.6.1 | `craft-anything-cli` | ArtCraft (Herausgeber) |

Das Paket bringt keine VS-Code-Erweiterungen mit. Der Download umfasst
etwa 0,1 GB, installiert belegt das Paket etwa 0,3 GB.

Zum Bauen braucht Craft Anything einen **angemeldeten Coding-Agenten**.
Die Agenten sind im clawbook-Image schon installiert (Claude Code, Codex,
GitHub Copilot, OpenCode und andere); anmelden müssen Sie sich selbst.
Am weitesten ist die Zusammenarbeit mit Claude Code. Zum reinen
Untersuchen braucht es keinen Agenten.

## Installieren

Das Paket ist in keinem Kurs enthalten. Sie installieren es auf einem
dieser Wege:

- **Unter Windows** im Verwaltungs-Skript: PowerShell öffnen und den
  Befehl von der Startseite von clawbook ausführen:

  ```powershell
  irm https://raw.githubusercontent.com/schlingensiepen/clawbook-lehre/main/get-clawbook.ps1 | iex
  ```

  Dann Menüpunkt **[11] Kurse und Technikpakete**, `t` und die Nummer
  von `clawbook-craft-anything`.
- **Im Container** (Terminal, siehe „Erste Schritte“):

  ```bash
  clawbook pakete add clawbook-craft-anything
  ```

Ausführlich beschreibt das die Seite
[Kurse und Technikpakete](https://github.com/schlingensiepen/clawbook-lehre/blob/main/docs/kurse-und-pakete.md).
Diese Doku zeigt Ihnen im Container auch `clawbook pakete info clawbook-craft-anything`.

## Erste Schritte

**Wo Sie tippen:** Die Befehle der Kommandozeile tippen Sie im Terminal
des Containers, nicht in Windows. Am einfachsten in VS Code: VS Code
über das Verwaltungs-Skript (**[9] VS Code starten**) oder den
Startmenü-Eintrag „clawbook VS Code“ öffnen, dann im Menü **Terminal →
Neues Terminal** (englisch *Terminal → New Terminal*). Alternativ in
PowerShell `ssh clawbook`. Die Oberfläche hat Fenster und braucht den
**Bildschirm** des Containers (Remotedesktop). Begriffe wie Container,
Home oder VSCodePack erklärt das
[Glossar](https://github.com/schlingensiepen/clawbook-lehre/blob/main/docs/README.md#begriffe).

**1. Prüfen, was da ist und was fehlt:**

```bash
craft-anything-cli --version              # craft-anything-cli 0.6.1
craft-anything-cli doctor --format text
```

`doctor` listet die Installation, die gefundenen Agenten und die
optionalen Zusatzwerkzeuge. Zeilen mit `info` sind Hinweise, keine
Fehler: Direkt nach der Installation steht dort bei jedem Agenten
„installed but not connected“.

**2. Einen Agenten anmelden**, falls noch nicht geschehen, zum Beispiel
Claude Code: `claude` starten und der Anmeldung folgen. Schritt für
Schritt steht das auf der Seite
[Anthropic: Claude Code](https://github.com/schlingensiepen/clawbook-lehre/blob/main/docs/setup/anthropic.md);
die anderen Agenten finden Sie über
[Zugänge einrichten: Übersicht](https://github.com/schlingensiepen/clawbook-lehre/blob/main/docs/setup/README.md).

**3. Craft Anything mit dem Agenten verbinden:**

```bash
craft-anything-cli setup --client claude_code --dry-run --format text   # zeigt, was sich ändern würde
craft-anything-cli setup --client claude_code --yes
```

Das trägt Craft Anything als MCP-Server in `~/.claude.json` ein und
legt einen Skill unter `~/.claude/skills` ab. Danach kann der Agent die
Werkzeuge von Craft Anything selbst aufrufen. Für alle gefundenen
Agenten auf einmal: `craft-anything-cli setup --all-detected --yes`.

**4. Etwas bauen lassen**, ohne Vorlage, damit der erste Versuch klein
bleibt:

```bash
mkdir -p ~/source/craft && cd ~/source/craft
craft-anything-cli rebuild - "Ein Snake-Spiel für den Browser" --projects-dir ~/source/craft --rounds 1
```

Fragen stellt das Programm im Terminal. Im neuen Projektordner liegen
danach `craft.json` (Auftrag, Stand, Verlauf), `app/` (das erzeugte
Projekt) und `checks/` (die Vergleiche). Mit einer Vorlage geben Sie
statt `-` eine Adresse oder einen Pfad an:
`craft-anything-cli rebuild https://example.com "Diese Seite nachbauen"`.

**Mit Oberfläche:** Verbinden Sie sich mit dem Bildschirm des
Containers: unter Windows in PowerShell `mstsc /v:localhost:3390`, die
Zertifikatsfrage mit „Ja“ beantworten (Installationsanleitung, Abschnitt
[6. Den Bildschirm des Containers sehen](https://github.com/schlingensiepen/clawbook-lehre/blob/main/docs/installation.md#6-den-bildschirm-des-containers-sehen)).
Öffnen Sie dort das **Terminal** (Symbol in der Leiste oben, neben
Chromium) und starten Sie `craft-anything`. Aus einem anderen Terminal
geht es mit `DISPLAY=:0 craft-anything`.

Alle Werkzeuge listet `craft-anything-cli commands`; die Anleitung des
Herausgebers liegt unter `/usr/share/doc/craft-anything/README.md` und
auf <https://github.com/storytold/craft-anything>.

## Aktualisieren

Weil sich Craft Anything so oft ändert, achtet clawbook auf neue
Versionen, solange dieses Paket installiert ist. Gibt es eine, fragt
`clawbook` beim Start seines Menüs im Container: „Für Craft Anything
gibt es eine neue Version. Jetzt aktualisieren?“ Antworten Sie `j`.
Das Menü sehen Sie, wenn Sie sich im Terminal mit `ssh clawbook`
verbinden oder `clawbook` eingeben. Von Hand geht es im Container so:

```bash
clawbook pakete aktualisieren
```

Die Frage setzt ein clawbook-Image ab Version 0.10 voraus. In einem
älteren Image aktualisieren Sie mit
`sudo apt update && sudo apt install craft-anything`.

Neue Versionen kommen aus dem Repository von clawbook, sobald sie dort
geprüft und übernommen sind; das kann einige Tage hinter der
Veröffentlichung des Herausgebers liegen.

## Wer macht was

**Das erledigt clawbook:** Craft Anything installieren, nach einer
Aktualisierung von clawbook wiederherstellen und beim Start die
Aktualisierung anbieten.

**Das tun Sie selbst:** einen Coding-Agenten anmelden und Craft Anything
mit ihm verbinden (Schritte 2 und 3). Die Verbindung liegt in Ihrem
Home und übersteht ein neues Image. Beim Bauen fragt Craft Anything,
bevor es Befehle einer neuen Art ausführt (`npm`, `cargo` …); lesen Sie
die Frage, bevor Sie zustimmen, denn solche Befehle laden und starten
fremden Code.

**Falls die Automatik nicht geht:** Die Verbindung zu einem Agenten
nehmen Sie mit `craft-anything-cli uninstall` zurück und legen sie mit
`setup` neu an.

## Wenn etwas nicht geht

- **`doctor` meldet „Several copies are on PATH: /usr/bin/…, /bin/…“** —
  das ist dieselbe Datei; in Debian zeigt `/bin` auf `/usr/bin`. Die
  Warnung können Sie übergehen.
- **`doctor` meldet „installed but not connected“** — Schritt 3 fehlt.
- **`rebuild` bricht ab, weil der Agent nicht angemeldet ist** — den
  Agenten einmal von Hand starten (`claude`) und anmelden, dann
  wiederholen. Mit `--continue-in <Projektordner> --resume` setzt
  Craft Anything ein angefangenes Projekt fort.
- **Die Oberfläche startet nicht („could not connect to display“)** —
  das Terminal läuft nicht auf dem Bildschirm des Containers. Mit
  `DISPLAY=:0 craft-anything` starten und den Bildschirm öffnen
  (`mstsc /v:localhost:3390`).
- **Die Oberfläche ist träge** — der Container hat keine
  Grafikkarte, gezeichnet wird in Software. Für längere Arbeit ist die
  Kommandozeile die bessere Wahl.
- **Etwas ging in der letzten Woche noch und jetzt nicht mehr** — frühe
  Alpha. Aktualisieren (oben) und die Notizen zur Version lesen:
  <https://github.com/storytold/craft-anything/releases>.
