# kurs-energiewender — Energie-Wender

Dieses Kurs-Paket richtet Ihren clawbook-Container für die Arbeit an
Gebäude und Heizung ein: Gebäudemodelle (BIM/IFC) auslesen und
Heizungsanlagen mit Modelica simulieren.

## Was drin ist

Der Kurs bringt diese Technikpakete mit; deren Dokus erklären die
Werkzeuge mit Beispielen:

| Technikpaket | Wofür |
|---|---|
| [clawbook-modelica](https://github.com/schlingensiepen/clawbook-apt/blob/main/packages/clawbook-modelica/README.md) | OpenModelica: `omc`, OMEdit, OMPython, Modelica-Standardbibliothek |
| [clawbook-ifc](https://github.com/schlingensiepen/clawbook-apt/blob/main/packages/clawbook-ifc/README.md) | IfcOpenShell: `ifcopenshell` für Python, `IfcConvert` |
| [clawbook-python](https://github.com/schlingensiepen/clawbook-apt/blob/main/packages/clawbook-python/README.md) | `pytest`, `ruff` |

Dazu kommt die Kursbeschreibung für das VSCodePack „Energie-Wender":
ein eigenes VS Code unter Windows mit den Erweiterungen aller
Technikpakete.

## Installieren

**Unter Windows (empfohlen):**

1. PowerShell öffnen und den Befehl von der Startseite von clawbook
   ausführen (im selben Fenster genügt später Pfeiltaste nach oben und
   Enter):

   ```powershell
   irm https://raw.githubusercontent.com/schlingensiepen/clawbook-lehre/main/get-clawbook.ps1 | iex
   ```

2. Menüpunkt **[11] Kurse und Technikpakete** wählen. Das Skript öffnet
   jetzt das Menü **im Container**: Die Zeilen, die Sie sehen, kommen
   von clawbook im Container, nicht mehr von Windows.
3. Die Nummer von `kurs-energiewender` eingeben, Enter; die Rückfrage der
   Paketverwaltung mit Enter bestätigen. Der Download umfasst etwa
   0,6 GB, installiert belegt der Kurs etwa 2,7 GB; je nach
   Verbindung dauert das 2 bis 20 Minuten.
4. Mit Enter das Menü im Container verlassen. Sie sind zurück im
   Verwaltungs-Skript unter Windows; es fragt, ob es das VSCodePack
   „Energie-Wender“ einrichten soll — Enter bestätigt.

**Im Container** geht es auch, im clawbook-Menü **6 Pakete und Kurse**
oder direkt mit `clawbook pakete add kurs-energiewender`. Das VSCodePack richtet
aber nur das Verwaltungs-Skript unter Windows ein (dort **[10] VSCodePacks
einrichten**, dann **[1]**).

Ausführlich beschreibt das die Seite
[Kurse und Technikpakete](https://github.com/schlingensiepen/clawbook-lehre/blob/main/docs/kurse-und-pakete.md).
Diese Doku zeigt Ihnen im Container auch `clawbook pakete info kurs-energiewender`.

## Erste Schritte

**Wo Sie tippen:** Die Befehle unten tippen Sie im Terminal des
Containers, nicht in Windows. Starten Sie VS Code über das VSCodePack
„Energie-Wender“ — im Verwaltungs-Skript **[9] VS Code starten** oder über den
Startmenü-Eintrag „clawbook VS Code – Energie-Wender“ — und öffnen Sie im Menü
**Terminal → Neues Terminal** (englisch *Terminal → New Terminal*).
Alternativ in PowerShell `ssh clawbook`. Ihre Projekte gehören nach
`~/source`, den Projektordner in Ihrem Home. Begriffe wie Container,
Home oder VSCodePack erklärt das [Glossar](https://github.com/schlingensiepen/clawbook-lehre/blob/main/docs/README.md#begriffe).

Prüfen Sie, ob alles da ist:

```bash
clawbook kurse          # kurs-energiewender  Energie-Wender  (…)
omc --version           # OpenModelica 1.27.2
python3 -c "import ifcopenshell, OMPython; print(ifcopenshell.version)"   # 0.9.0.post1
IfcConvert --version    # IfcOpenShell IfcConvert 0.9.0post1…
ruff --version
```

Der Weg vom Gebäudemodell zur Simulation in zwei Schritten:

```bash
# 1. Räume und Heizkörper aus einer IFC-Datei lesen
python3 /usr/share/clawbook-ifc/beispiele/raeume-und-heizkoerper.py
# 2. Eine Heizungsanlage simulieren und Temperaturen ausgeben
python3 /usr/share/clawbook-modelica/beispiele/heizung.py
```

Für OMEdit, die grafische Oberfläche von OpenModelica, öffnen Sie den
Bildschirm des Containers (`mstsc /v:localhost:3390`); die Schritte
stehen in der Doku von
[clawbook-modelica](https://github.com/schlingensiepen/clawbook-apt/blob/main/packages/clawbook-modelica/README.md).

## Wer macht was

**Das erledigt clawbook:** alle Technikpakete installieren, sie nach
einer Aktualisierung von clawbook wiederherstellen und das VSCodePack
zum Kurs einrichten (das Verwaltungs-Skript fragt danach).

**Das tun Sie selbst:** den Kurs einmal auswählen und das VSCodePack
bestätigen. Die Materialien holen Sie aus dem Kurs-Repository (unten).

**Falls die Automatik nicht geht:** Fehlt das VSCodePack oder fehlen
Erweiterungen, im Verwaltungs-Skript **[10] VSCodePacks einrichten**,
dann **[1]** wählen.

## Wenn etwas nicht geht

- **`clawbook kurse` zeigt den Kurs nicht** — die Installation wurde
  abgebrochen. Den Kurs im Menü erneut wählen; Geladenes lädt `apt`
  nicht noch einmal.
- **Kein VSCodePack „Energie-Wender"** — Verwaltungs-Skript
  **[10]**, dann **[1]**.
- **Nach einer Aktualisierung fehlen Werkzeuge** — die
  Wiederherstellung läuft noch im Hintergrund; `clawbook status` zeigt
  den Fortschritt.
- Probleme mit einem einzelnen Werkzeug: siehe „Wenn etwas nicht geht"
  in der Doku des jeweiligen Technikpakets (Tabelle oben).

## Links

- Kurs-Repository: <https://github.com/schlingensiepen/kurs-energiewender>
- Alle Kurse: <https://github.com/schlingensiepen/lehre>
