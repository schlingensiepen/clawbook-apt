# clawbook-ifc — Gebäudemodelle (BIM/IFC) mit IfcOpenShell

Dieses Paket bringt IfcOpenShell mit. Damit lesen und schreiben Sie
IFC-Dateien, das offene Austauschformat für Gebäudemodelle (BIM): Räume,
Wände, Heizkörper, Leitungen und ihre Eigenschaften.

## Was drin ist

| Werkzeug | Version | Befehl | Herkunft |
|---|---|---|---|
| IfcOpenShell für Python | 0.9.0.post1 | (Python-Bibliothek `ifcopenshell`) | PyPI, unter `/opt/ifcopenshell` |
| IfcConvert | 0.9.0post1 | `IfcConvert` | IfcOpenShell (Herausgeber), unter `/opt/ifcconvert` |
| Beispielhaus und Skripte | – | `/usr/share/clawbook-ifc/beispiele` | dieses Paket |

Mit `ifcopenshell` kommen die Bibliotheken `numpy` und `shapely`. Das
Paket bringt keine VS-Code-Erweiterungen mit; die für Python kommen mit
[clawbook-python](https://github.com/schlingensiepen/clawbook-apt/blob/main/packages/clawbook-python/README.md).

Der Download umfasst etwa 0,1 GB, installiert belegt das Paket etwa
0,5 GB.

## Installieren

Das Paket kommt mit dem Kurs `kurs-energiewender`. Einzeln installieren
Sie es auf einem dieser Wege:

- **Unter Windows** im Verwaltungs-Skript: PowerShell öffnen und den
  Befehl von der Startseite von clawbook ausführen:

  ```powershell
  irm https://raw.githubusercontent.com/schlingensiepen/clawbook-lehre/main/get-clawbook.ps1 | iex
  ```

  Dann Menüpunkt **[11] Kurse und Technikpakete**, `t` und die Nummer
  von `clawbook-ifc`.
- **Im Container** (Terminal, siehe „Erste Schritte“):

  ```bash
  clawbook pakete add clawbook-ifc
  ```

Ausführlich beschreibt das die Seite
[Kurse und Technikpakete](https://github.com/schlingensiepen/clawbook-lehre/blob/main/docs/kurse-und-pakete.md).
Diese Doku zeigt Ihnen im Container auch `clawbook pakete info clawbook-ifc`.

## Erste Schritte

**Wo Sie tippen:** Alle Befehle auf dieser Seite tippen Sie im
Terminal des Containers, nicht in Windows. Am einfachsten in VS Code:
VS Code über das Verwaltungs-Skript (**[9] VS Code starten**) oder den
Startmenü-Eintrag „clawbook VS Code“ öffnen, dann im Menü **Terminal →
Neues Terminal** (englisch *Terminal → New Terminal*). Weitere
Terminals öffnet das Plus-Symbol im Terminalbereich. Alternativ in
PowerShell `ssh clawbook`. Ihre Projekte legen Sie unter `~/source` an,
dem Projektordner in Ihrem Home (`~` steht für `/home/student`).
Begriffe wie Container, Home oder VSCodePack erklärt das
[Glossar](https://github.com/schlingensiepen/clawbook-lehre/blob/main/docs/README.md#begriffe).

Das Paket enthält ein kleines Beispielhaus mit drei Räumen und je
einem Heizkörper. Listen Sie beides auf:

```bash
python3 /usr/share/clawbook-ifc/beispiele/raeume-und-heizkoerper.py
```

```text
Räume (IfcSpace): 3
  R01    Wohnen       20.0 m², 20 °C
  R02    Schlafen     14.0 m², 18 °C
  R03    Bad          8.8 m², 24 °C

Heizkörper (IfcSpaceHeater): 3
  HK-R01   in R01    1500 W
  HK-R02   in R02    800 W
  HK-R03   in R03    600 W
```

Mit einer eigenen Datei: den Pfad anhängen, zum Beispiel
`python3 /usr/share/clawbook-ifc/beispiele/raeume-und-heizkoerper.py ~/source/haus.ifc`.

Der Kern des Skripts sind wenige Zeilen. Probieren Sie sie in einem
eigenen Projekt:

```bash
mkdir -p ~/source/ifc-test && cd ~/source/ifc-test
cp /usr/share/clawbook-ifc/beispiele/beispielhaus.ifc .
cat > raeume.py <<'PY'
import ifcopenshell
import ifcopenshell.util.element

model = ifcopenshell.open("beispielhaus.ifc")
for space in model.by_type("IfcSpace"):
    print(space.Name, space.LongName)
for heater in model.by_type("IfcSpaceHeater"):
    room = ifcopenshell.util.element.get_container(heater)
    psets = ifcopenshell.util.element.get_psets(heater)
    print(heater.Name, "in", room.Name, psets["Pset_SpaceHeaterTypeCommon"]["OutputCapacity"], "W")
PY
python3 raeume.py
```

`import ifcopenshell` geht mit dem `python3` des Containers ohne
weitere Einrichtung.

**Umwandeln mit IfcConvert:** aus der IFC-Datei die Geometrie in ein
anderes Format schreiben, zum Beispiel Wavefront OBJ oder glTF:

```bash
IfcConvert beispielhaus.ifc beispielhaus.obj
IfcConvert beispielhaus.ifc beispielhaus.glb
```

Räume (`IfcSpace`) lässt IfcConvert standardmäßig weg; im Beispielhaus
bleiben deshalb die drei Heizkörper. Mit `--include entities IfcSpace`
wandeln Sie nur die Räume um. Alle Optionen zeigt `IfcConvert --help`.

**Eine IFC-Datei schreiben:** Das Beispielhaus ist mit
`/usr/share/clawbook-ifc/beispiele/beispielhaus-erzeugen.py` entstanden.
Das Skript zeigt, wie Sie Räume, Heizkörper, Geometrie und Eigenschaften
anlegen. Kopieren Sie es als Vorlage in Ihr Projekt.

## Wer macht was

**Das erledigt clawbook:** IfcOpenShell und IfcConvert installieren und
nach einer Aktualisierung von clawbook wiederherstellen.

**Das tun Sie selbst:** Ihre IFC-Dateien nach `~/source` bringen, zum
Beispiel über den Austauschordner oder `git`.

**Falls die Automatik nicht geht:** Für eine eigene Python-Umgebung, die
`ifcopenshell` sehen soll, legen Sie sie mit Zugriff auf die Pakete des
Systems an: `python3 -m venv --system-site-packages .venv` oder
`uv venv --system-site-packages`. Oder Sie installieren die Bibliothek
in Ihre Umgebung: `pip install ifcopenshell`.

## Wenn etwas nicht geht

- **`ModuleNotFoundError: No module named 'ifcopenshell'`** — Sie
  arbeiten in einer eigenen Python-Umgebung ohne Zugriff auf die Pakete
  des Systems (siehe „Falls die Automatik nicht geht“).
- **Nach `sudo apt install python3-…` schlägt `import ifcopenshell`
  fehl** (meist mit einer Meldung zu `numpy` oder `shapely`) — Pakete
  aus Debian haben Vorrang vor den Bibliotheken dieses Pakets und können
  eine andere Version haben. Entfernen Sie das Debian-Paket wieder, zum
  Beispiel `sudo apt remove python3-numpy`, oder arbeiten Sie in einer
  eigenen Umgebung ohne die Pakete des Systems: `python3 -m venv .venv`,
  `. .venv/bin/activate`, `pip install ifcopenshell`.
- **`by_type("IfcSpaceHeater")` liefert nichts** — die Datei enthält
  keine Heizkörper dieses Typs. Manche Programme exportieren sie als
  `IfcFlowTerminal` (IFC2x3) oder als `IfcBuildingElementProxy`.
  `model.schema` zeigt die IFC-Version; diese Zeile zählt alle Typen der
  Datei:
  `python3 -c "import ifcopenshell, collections, sys; print(collections.Counter(e.is_a() for e in ifcopenshell.open(sys.argv[1])).most_common(20))" datei.ifc`
- **`get_container(…)` liefert `None`** — das Bauteil ist keinem Raum
  und keinem Geschoss zugeordnet. Das kommt in exportierten Dateien vor;
  dann hilft nur die Lage (Geometrie).
- **IfcConvert meldet „Unable to parse input file“** — die Datei ist
  keine IFC-Datei im Textformat (`.ifc`). Gepackte Dateien (`.ifczip`)
  zuerst entpacken.
- **Große Dateien sind langsam** — Geometrie zu berechnen kostet Zeit.
  Zum Auslesen von Eigenschaften brauchen Sie sie nicht; `ifcopenshell.open`
  allein ist schnell.
