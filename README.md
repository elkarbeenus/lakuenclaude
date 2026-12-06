# Lakuen Claude

Claude Desktop als **AppImage für SteamOS** (und andere Linux-Systeme), gebaut aus
**Anthropics offiziellem Linux-Paket**, ohne Änderungen an der App.

Anthropic liefert Claude Desktop für Linux nur als `.deb` für Ubuntu/Debian.
SteamOS kann das nicht installieren. Dieses Repo packt genau dieses offizielle
Paket in ein AppImage, das du einfach herunterlädst und startest.

## Installation auf SteamOS

1. In den **Desktop-Modus** wechseln.
2. Unter [Releases](https://github.com/elkarbeenus/lakuenclaude/releases/latest)
   die Datei **`Lakuen-Claude-x86_64.AppImage`** herunterladen.
3. Die Datei nach `~/Applications` verschieben (Ordner ggf. anlegen).
4. Rechtsklick → **Eigenschaften** → **Berechtigungen** → **Ausführbar** anhaken.
5. Doppelklick. Danach steht **Lakuen Claude** im Startmenü.

Oder in der Konsole:

```bash
mkdir -p ~/Applications && cd ~/Applications
curl -LO https://github.com/elkarbeenus/lakuenclaude/releases/latest/download/Lakuen-Claude-x86_64.AppImage
chmod +x Lakuen-Claude-x86_64.AppImage
./Lakuen-Claude-x86_64.AppImage
```

Anmelden: In der App auf Login klicken. Der Standardbrowser öffnet sich, dort
mit Google anmelden, danach springt der Browser zurück in die App.

## Updates

- Bei jedem Start fragt die App kurz bei GitHub nach, ob es ein neueres Release gibt.
- Wenn ja, erscheint ein Fenster: **Aktualisieren** oder **Später**.
- **Aktualisieren** lädt die neue Version, prüft ihre SHA-256-Prüfsumme, ersetzt
  das AppImage und startet neu. Stimmt die Prüfsumme nicht, bleibt alles beim Alten.
- Offline oder bei Fehlern startet einfach die vorhandene Version.

Neue Releases entstehen automatisch: GitHub schaut **täglich** bei Anthropic nach
einer neuen Version und baut dann selbst ein Release.

## Was ist drin, was nicht?

| Bestandteil | Herkunft |
|---|---|
| Die App (`usr/lib/claude-desktop/`) | Anthropics offizielles `.deb`, **unverändert** |
| `AppRun` (Starter + Updater) | dieses Repo, ca. 170 Zeilen, lesbar |
| AppImage-Runtime + appimagetool | AppImage-Projekt, per SHA-256 festgenagelt |

Anthropics Installationsskripte aus dem `.deb` werden **nicht** ausgeführt.

### Prüfkette beim Bauen (`build.sh`)

1. Anthropics Signaturschlüssel muss den Fingerprint
   `31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE` haben (aus Anthropics Linux-Doku).
2. Der Paketindex (`InRelease`) muss mit genau diesem Schlüssel signiert sein.
3. Paketliste und `.deb` müssen per SHA-256 zum signierten Index passen.
4. Erst dann wird gebaut. Bei jedem Fehler bricht der Build ab.

Jedes Release hat einen Herkunftsnachweis von GitHub. Prüfen mit:

```bash
gh attestation verify Lakuen-Claude-x86_64.AppImage -R elkarbeenus/lakuenclaude
```

## Was in der Linux-Version (noch) nicht geht

- **Computer Use** (Bildschirmsteuerung) und **Diktieren**: von Anthropic für Linux noch nicht freigegeben.
- **Cowork** braucht QEMU/KVM auf dem System. SteamOS bringt QEMU nicht mit,
  daher meldet Cowork dort voraussichtlich, dass Voraussetzungen fehlen.
  **Chat** und **Code** funktionieren.

## Schalter

| Umgebungsvariable | Wirkung |
|---|---|
| `LAKUEN_NO_UPDATE=1` | keine Update-Prüfung |
| `LAKUEN_FLAGS="--disable-gpu"` | zusätzliche Startparameter, z. B. bei Grafikproblemen |

## Testen und selbst bauen

```bash
./test.sh             # schnell: shellcheck + 20 Updater-Tests (ohne Internet)
./test.sh --full      # komplett: + verifizierter Build + Start-Test mit Fensterprüfung
./build.sh            # nur bauen, Ergebnis in ./dist
```

Benötigt: `bash curl gpg sha256sum bsdtar awk python3`, für `--full` zusätzlich
`Xvfb xdotool xprop`.

### Automatische Tests vor jedem Release (CI)

Der GitHub-Workflow hat zwei Stufen:

1. **Testen**: bei jedem Push, täglich und von Hand. Führt `./test.sh --full` aus.
2. **Release**: läuft **nur, wenn „Testen“ grün ist**, und veröffentlicht genau das
   getestete AppImage. Schlägt ein Test fehl, gibt es kein Release und damit auch
   kein kaputtes Update.

## Release von Hand auslösen

- Im Tab **Actions** → *Testen und Release* → **Run workflow**, oder
- einen Commit auf `main` mit `[release]` in der Nachricht pushen.

## Deinstallieren

```bash
rm ~/Applications/Lakuen-Claude-x86_64.AppImage
rm ~/.local/share/applications/lakuen-claude.desktop
rm ~/.local/share/icons/hicolor/256x256/apps/lakuen-claude.png
# Anmeldung und Einstellungen der App:
rm -r ~/.config/Claude
```

---

Inoffizielles Projekt, nicht von Anthropic. Die App selbst unterliegt den
[Nutzungsbedingungen von Anthropic](https://www.anthropic.com/legal/consumer-terms).
Die Skripte in diesem Repo: MIT-Lizenz.
