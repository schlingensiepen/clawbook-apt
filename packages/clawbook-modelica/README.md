# clawbook-modelica — Simulation mit OpenModelica

Dieses Paket bringt OpenModelica mit: den Compiler `omc`, die grafische
Oberfläche OMEdit, das Plotprogramm OMPlot, die
Modelica-Standardbibliothek und OMPython, mit dem Sie Simulationen aus
Python steuern.

## Was drin ist

| Werkzeug | Version | Befehl | Herkunft |
|---|---|---|---|
| OpenModelica Compiler | 1.27.2 | `omc` | OpenModelica (Herausgeber), unveränderte Pakete |
| OMEdit | 1.27.2 | `OMEdit` | OpenModelica (Herausgeber) |
| OMPlot | 1.27.2 | `OMPlot` | OpenModelica (Herausgeber) |
| Modelica-Standardbibliothek | 4.1.0 (dazu 4.0.0 und 3.2.3) | (Bibliothek `Modelica`) | OpenModelica (Herausgeber) |
| OMPython | 4.1.0 | (Python-Bibliothek `OMPython`) | PyPI, unter `/opt/ompython` |
| Beispiele | – | `/usr/share/clawbook-modelica/beispiele` | dieses Paket |

VS-Code-Erweiterungen im Container: Modelica Language Server
(`OpenModelica.modelica-language-server`).

Das Paket ist groß: Der Download umfasst etwa 0,5 GB, installiert belegt
es etwa 2,2 GB. OpenModelica übersetzt jedes Modell in ein C-Programm
und zieht deshalb Compiler (`clang`, `gcc`, `cmake`) und für OMEdit die
Qt-Bibliotheken mit.

## Installieren

Das Paket kommt mit dem Kurs `kurs-energiewender`. Einzeln installieren
Sie es auf einem dieser Wege:

- **Unter Windows** im Verwaltungs-Skript: PowerShell öffnen und den
  Befehl von der Startseite von clawbook ausführen:

  ```powershell
  irm https://raw.githubusercontent.com/schlingensiepen/clawbook-lehre/main/get-clawbook.ps1 | iex
  ```

  Dann Menüpunkt **[11] Kurse und Technikpakete**, `t` und die Nummer
  von `clawbook-modelica`.
- **Im Container** (Terminal, siehe „Erste Schritte“):

  ```bash
  clawbook pakete add clawbook-modelica
  ```

Ausführlich beschreibt das die Seite
[Kurse und Technikpakete](https://github.com/schlingensiepen/clawbook-lehre/blob/main/docs/kurse-und-pakete.md).
Diese Doku zeigt Ihnen im Container auch `clawbook pakete info clawbook-modelica`.

## Erste Schritte

**Wo Sie tippen:** Die Befehle ohne Oberfläche tippen Sie im Terminal
des Containers, nicht in Windows. Am einfachsten in VS Code: VS Code
über das Verwaltungs-Skript (**[9] VS Code starten**) oder den
Startmenü-Eintrag „clawbook VS Code“ öffnen, dann im Menü **Terminal →
Neues Terminal** (englisch *Terminal → New Terminal*). Alternativ in
PowerShell `ssh clawbook`. OMEdit hat Fenster und braucht den
**Bildschirm** des Containers (Remotedesktop); dazu unten mehr. Ihre
Projekte legen Sie unter `~/source` an, dem Projektordner in Ihrem Home
(`~` steht für `/home/student`). Begriffe wie Container, Home oder
VSCodePack erklärt das
[Glossar](https://github.com/schlingensiepen/clawbook-lehre/blob/main/docs/README.md#begriffe).

### Ohne Oberfläche: `omc`

Ein kleines Beispiel zum Prüfen, zwei Wärmespeicher gleichen ihre
Temperatur aus:

```bash
mkdir -p ~/source/modelica && cd ~/source/modelica
omc /usr/share/clawbook-modelica/beispiele/ZweiMassen.mos
```

Beim allerersten Aufruf kopiert `omc` die Bibliotheken nach
`~/.openmodelica/libraries` (etwa 150 MB, einmalig, einige Sekunden).
Am Ende stehen „The simulation finished successfully.“ und die
Temperaturen beider Massen. Jede Simulation legt im aktuellen Ordner
rund 60 Dateien an (das übersetzte Programm und die Ergebnisdatei
`…_res.mat`); arbeiten Sie deshalb immer in einem eigenen Ordner.

Jetzt die Heizungsanlage aus der Standardbibliothek
(`Modelica.Fluid.Examples.HeatingSystem`: Kessel, Pumpe, Ventil,
Heizkörper, Ausdehnungsgefäß):

```bash
omc /usr/share/clawbook-modelica/beispiele/heizung.mos
```

Die Ausgabe zeigt Vorlauf- und Rücklauftemperatur. Bei 2000 s öffnet das
Ventil; der Rücklauf steigt von etwa 23 °C auf etwa 40 °C. Das Ergebnis
liegt als `Heizung_res.mat` im aktuellen Ordner.

### Mit Python: OMPython

```bash
python3 /usr/share/clawbook-modelica/beispiele/heizung.py
```

Das Skript lädt dasselbe Modell, simuliert es und gibt die beiden
Temperaturen als Tabelle aus. Kopieren Sie es als Vorlage in Ihr
Projekt. `import OMPython` geht mit dem `python3` des Containers ohne
weitere Einrichtung.

### Mit Oberfläche: OMEdit

1. Verbinden Sie sich mit dem Bildschirm des Containers: unter Windows
   in PowerShell `mstsc /v:localhost:3390`, die Zertifikatsfrage mit
   „Ja“ beantworten; ein Passwort gibt es nicht. Ausführlich steht das
   in der Installationsanleitung, Abschnitt
   [6. Den Bildschirm des Containers sehen](https://github.com/schlingensiepen/clawbook-lehre/blob/main/docs/installation.md#6-den-bildschirm-des-containers-sehen).
2. Öffnen Sie dort das **Terminal** (Symbol in der Leiste oben, neben
   Chromium) und starten Sie:

   ```bash
   OMEdit /usr/share/clawbook-modelica/beispiele/Heizung.mo
   ```

   Der erste Start dauert etwa eine halbe Minute.
3. Links im **Libraries Browser** doppelt auf `Heizung` klicken. Das
   Schaltbild der Anlage erscheint.
4. In der Werkzeugleiste auf **Simulate** klicken (grüner Pfeil).
5. OMEdit wechselt in die Ansicht **Plotting**. Rechts im **Variables
   Browser** `sensor_T_forward` aufklappen und `T` ankreuzen: Der
   Verlauf der Vorlauftemperatur erscheint. Ebenso `sensor_T_return`.

Ein Terminal, das nicht auf dem Bildschirm läuft (VS Code, `ssh
clawbook`), kann OMEdit auch dorthin schicken: `DISPLAY=:0 OMEdit`.

### Warum `Heizung.mo` und nicht direkt das Beispiel der Bibliothek

OpenModelica 1.27 findet für `Modelica.Fluid.Examples.HeatingSystem` mit
seiner Standardeinstellung keinen Anfangszustand und bricht ab mit
„Iteration variable `m_flow` is inf or nan“. Mit der Übersetzungsoption
`--tearingHeuristic=MC2` gelingt es. `Heizung.mo` ist das unveränderte
Beispiel (`extends Modelica.Fluid.Examples.HeatingSystem`) und setzt nur
diese Option. Dieselbe Technik hilft bei eigenen Modellen mit
Wasserkreisen:

```modelica
model MeineAnlage
  // ...
  annotation (__OpenModelica_commandLineOptions="--tearingHeuristic=MC2");
end MeineAnlage;
```

Für alle Modelle auf einmal stellen Sie die Option in OMEdit ein:
**Tools → Options → Simulation → Translation Flags → Additional
Translation Flags**. In `omc`-Skripten:
`setCommandLineOptions("--tearingHeuristic=MC2");`.

## Wer macht was

**Das erledigt clawbook:** OpenModelica, die Bibliotheken und OMPython
installieren und nach einer Aktualisierung von clawbook
wiederherstellen; die VS-Code-Erweiterung kommt in Ihre VSCodePacks,
sobald Sie im Verwaltungs-Skript **[10] VSCodePacks einrichten**, dann
**[1]** wählen.

**Das tun Sie selbst:** Für OMEdit den Bildschirm des Containers öffnen.
Eigene Modelle unter `~/source` speichern. Weitere Bibliotheken holen
Sie in OMEdit über **File → Manage Libraries → Install Library**; sie
landen in `~/.openmodelica/libraries` und überstehen damit ein neues
Image.

**Falls die Automatik nicht geht:** Für eine eigene Python-Umgebung, die
OMPython sehen soll, legen Sie sie mit Zugriff auf die Pakete des
Systems an: `python3 -m venv --system-site-packages .venv` oder
`uv venv --system-site-packages`.

## Wenn etwas nicht geht

- **„Iteration variable … is inf or nan“ bei der Initialisierung** —
  die Übersetzungsoption `--tearingHeuristic=MC2` setzen (oben). Hilft
  das nicht, fehlen dem Modell meist Startwerte.
- **„Warning: The model contains alias variables with redundant start
  and/or conflicting nominal values“** — harmlos. Die Meldung stammt
  aus dem Heizungsbeispiel der Bibliothek und erscheint auch bei
  `heizung.py`; das Ergebnis stimmt.
- **OMEdit: „could not connect to display“ oder „no Qt platform plugin
  could be initialized“** — das Terminal läuft nicht auf dem Bildschirm.
  Mit `DISPLAY=:0 OMEdit` starten und den Bildschirm öffnen
  (`mstsc /v:localhost:3390`).
- **OMEdit startet, aber das Fenster ist nicht zu sehen** — es liegt auf
  dem Bildschirm des Containers: `mstsc /v:localhost:3390`.
- **Der erste Aufruf von `omc` meldet „Downloaded package index“ oder
  wartet** — `omc` holt einmalig das Verzeichnis der Bibliotheken aus
  dem Netz. Ohne Internet arbeitet es mit den mitgelieferten
  Bibliotheken weiter.
- **`ModuleNotFoundError: No module named 'OMPython'`** — Sie arbeiten
  in einer eigenen Python-Umgebung ohne Zugriff auf die Pakete des
  Systems (siehe „Falls die Automatik nicht geht“).
- **Nach `sudo apt install python3-…` schlägt `import OMPython` fehl**
  (meist mit einer Meldung zu `numpy`, `zmq` oder `pyparsing`) — Pakete
  aus Debian haben Vorrang vor den Bibliotheken dieses Pakets und können
  eine andere Version haben. Entfernen Sie das Debian-Paket wieder, zum
  Beispiel `sudo apt remove python3-numpy`, oder arbeiten Sie in einer
  eigenen Umgebung ohne die Pakete des Systems: `python3 -m venv .venv`,
  `. .venv/bin/activate`, `pip install OMPython`.
- **Das Home wird voll** — jede Simulation schreibt ein übersetztes
  Programm und eine Ergebnisdatei in den aktuellen Ordner. Löschen Sie
  alte Ordner; `du -sh ~/source/*` zeigt, wo der Platz liegt.
