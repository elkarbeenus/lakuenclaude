<div align="center">

# 🦊 Lakuen Claude

**Claude Desktop als AppImage für SteamOS – gebaut aus Anthropics offiziellem Linux-Paket.**<br>
**Claude Desktop as an AppImage for SteamOS – built from Anthropic's official Linux package.**

[![Release](https://img.shields.io/github/v/release/elkarbeenus/lakuenclaude?label=Release&color=d97757)](https://github.com/elkarbeenus/lakuenclaude/releases/latest)
[![Tests](https://img.shields.io/github/actions/workflow/status/elkarbeenus/lakuenclaude/release.yml?branch=main&label=Tests)](https://github.com/elkarbeenus/lakuenclaude/actions/workflows/release.yml)
[![Downloads](https://img.shields.io/github/downloads/elkarbeenus/lakuenclaude/total?label=Downloads&color=blue)](https://github.com/elkarbeenus/lakuenclaude/releases)
![SteamOS](https://img.shields.io/badge/SteamOS-ready-1a9fff?logo=steam&logoColor=white)
[![License: MIT](https://img.shields.io/badge/Skripte%20%2F%20Scripts-MIT-green)](LICENSE)

### [🇩🇪 Deutsch](#deutsch) &nbsp;•&nbsp; [🇬🇧 English](#english)

</div>

---

<a name="deutsch"></a>

## 🇩🇪 Deutsch

> [🇬🇧 Switch to English](#english)

Anthropic liefert Claude Desktop für Linux nur als `.deb` für Ubuntu/Debian. SteamOS kann
das nicht installieren. **Lakuen Claude** packt genau dieses offizielle Paket in ein
AppImage, das du herunterlädst und startest. **An der App wird nichts verändert.**

### ✨ Auf einen Blick

| | |
|---|---|
| 📦 **Original-App** | Anthropics offizielles Linux-`.deb`, unverändert |
| 🔐 **Geprüfte Herkunft** | Signatur und Prüfsummen werden bei jedem Build kontrolliert |
| 🔄 **Auto-Update** | Beim Start: „Neue Version – Aktualisieren / Später“ |
| 👥 **Mehrere Accounts** | Profile laufen parallel, jedes mit eigener Anmeldung |
| 🤖 **Automatische Releases** | GitHub prüft täglich auf neue Claude-Versionen |
| ✅ **Getestet** | Kein Release, wenn ein Test fehlschlägt |
| 🎮 **SteamOS** | Einfach herunterladen, ausführbar machen, starten |

### 🚀 Installation auf SteamOS

1. In den **Desktop-Modus** wechseln.
2. **[Lakuen-Claude-x86_64.AppImage herunterladen](https://github.com/elkarbeenus/lakuenclaude/releases/latest/download/Lakuen-Claude-x86_64.AppImage)**
3. Datei nach `~/Applications` verschieben (Ordner ggf. anlegen).
4. Rechtsklick → **Eigenschaften** → **Berechtigungen** → **Ausführbar** anhaken.
5. Doppelklick. Ab jetzt steht **Lakuen Claude** im Startmenü.

<details>
<summary>💻 Oder per Konsole</summary>

```bash
mkdir -p ~/Applications && cd ~/Applications
curl -LO https://github.com/elkarbeenus/lakuenclaude/releases/latest/download/Lakuen-Claude-x86_64.AppImage
chmod +x Lakuen-Claude-x86_64.AppImage
./Lakuen-Claude-x86_64.AppImage
```
</details>

**Anmelden:** Auf Login klicken. Der Standardbrowser öffnet sich, dort z. B. mit Google
anmelden, danach springt der Browser automatisch zurück in die App.

### 📁 Claude Zugriff auf Ordner geben

1. In der App auf **Code** wechseln.
2. Neue Sitzung starten und den **Projektordner** auswählen.
3. Claude arbeitet in diesem Ordner: Dateien lesen und ändern, Befehle ausführen, Code testen.
   Vor Änderungen fragt Claude nach. Wie viel ohne Rückfrage erlaubt ist, regelt der
   **Berechtigungsmodus** der Sitzung.

### 👥 Mehrere Accounts gleichzeitig

Jedes **Profil** hat einen eigenen Datenordner, also eigene Anmeldung, Einstellungen und
Verläufe. Profile laufen **parallel** in eigenen Fenstern. Du meldest dich einmal pro Profil
an, danach musst du nie wieder ab- und anmelden.

**Profil anlegen:** Im Startmenü **Rechtsklick auf „Lakuen Claude“** → **Neues Profil
(weiterer Account) …** → Namen eingeben, z. B. `Arbeit`. Danach gibt es im Startmenü
**„Lakuen Claude (Arbeit)“**.

**Im neuen Profil anmelden:** **Zuerst** das neue Profil starten, **dann** auf Login klicken.
Der Rücksprung aus dem Browser landet immer im zuletzt gestarteten Profil.

<details>
<summary>💻 Profile per Konsole</summary>

```bash
cd ~/Applications
./Lakuen-Claude-x86_64.AppImage --new-profile Arbeit      # anlegen + Startmenü-Eintrag
./Lakuen-Claude-x86_64.AppImage --profile Arbeit          # starten
./Lakuen-Claude-x86_64.AppImage --list-profiles           # auflisten
./Lakuen-Claude-x86_64.AppImage --remove-profile Arbeit   # Startmenü-Eintrag entfernen
./Lakuen-Claude-x86_64.AppImage --check-update            # nach Updates suchen
```

Daten der Profile liegen in `~/.config/lakuen-claude/profiles/<Name>`, das Standardprofil in
`~/.config/Claude`. Erlaubt sind Namen aus Buchstaben, Zahlen, Leerzeichen, `_` und `-`.
</details>

### 🔄 Updates

- Bei jedem Start schaut die App kurz auf GitHub nach einem neueren Release.
- Gibt es eins, erscheint ein Fenster: **Aktualisieren** oder **Später**.
- **Aktualisieren** lädt die neue Version, prüft die **SHA-256-Prüfsumme**, ersetzt das
  AppImage und startet im selben Profil neu. Passt die Prüfsumme nicht, bleibt alles beim Alten.
- Offline oder bei Fehlern startet einfach die vorhandene Version.
- **Läuft Claude schon** (auch nur im Tray), wird trotzdem geprüft. Beim Aktualisieren werden
  alle Claude-Fenster sauber geschlossen und die neue Version gestartet.
- **Von Hand prüfen:** Rechtsklick auf „Lakuen Claude“ im Startmenü → **Nach Updates suchen**.
  Du bekommst immer eine Antwort: neueste Version, Update verfügbar oder GitHub nicht erreichbar.

<details>
<summary>🩺 Kein Update-Fenster?</summary>

1. Rechtsklick auf „Lakuen Claude“ → **Nach Updates suchen**. Das meldet immer ein Ergebnis.
2. Installierte Version anzeigen: `~/Applications/Lakuen-Claude-x86_64.AppImage --version`
3. Neueste Version auf GitHub: [Releases](https://github.com/elkarbeenus/lakuenclaude/releases/latest)
4. Ältere Versionen (bis r16) prüfen nicht, solange Claude im Hintergrund läuft: Claude über das
   Tray-Symbol **komplett beenden** und neu starten.
5. Notfalls einfach das neueste AppImage herunterladen und die alte Datei ersetzen – Anmeldung
   und Einstellungen bleiben erhalten.
</details>

### 🛡️ Datenschutz & Netzwerk – ehrlich erklärt

| Wer | Spricht mit | Wozu |
|---|---|---|
| **Unser Code** (`AppRun`: Starter, Updater, Profile) | **nur** `api.github.com` und `github.com` | Update-Check und Update-Download |
| **Die App** (Anthropics Original) | Anthropics Server und von Anthropic eingesetzte Dienste | genau wie die offizielle App |

- **Wir fügen keine Telemetrie hinzu** und senden keine Daten an uns oder an Dritte.
  Der Update-Check ist eine einfache Anfrage an GitHub, ohne Nutzerdaten.
- **Wir entfernen und blockieren auch nichts.** Die App verhält sich exakt wie Anthropics
  offizielles Linux-Paket. Dazu gehören auch dessen eigene Fehlerberichte über Drittanbieter
  (im Code ist z. B. **Sentry** hinterlegt). Was Anthropic erhebt, regelt die
  [Datenschutzerklärung von Anthropic](https://www.anthropic.com/legal/privacy).
- Alles hier ist offen und nachprüfbar: [`AppRun`](AppRun) ist ein lesbares Shell-Skript,
  [`build.sh`](build.sh) zeigt jeden Schritt.

### 🔐 Woher kommt die App? (Prüfkette)

Bei **jedem** Build, sonst bricht er ab:

1. 🔑 Anthropics Signaturschlüssel muss den Fingerprint
   `31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE` haben (aus Anthropics Linux-Doku).
2. ✍️ Der Paketindex des offiziellen Repos muss gültig mit genau diesem Schlüssel signiert sein
   (Regel wie bei apt). Ungültig signierte Varianten werden verworfen, abgelaufene oder
   widerrufene Schlüssel abgelehnt.
3. 🧮 Paketliste und `.deb` müssen per SHA-256 zum signierten Index passen.
4. 📦 Erst dann wird gebaut. Anthropics Installationsskripte werden **nicht** ausgeführt.

Jedes Release hat zusätzlich einen **Herkunftsnachweis** von GitHub:

```bash
gh attestation verify Lakuen-Claude-x86_64.AppImage -R elkarbeenus/lakuenclaude
```

### ⚠️ Was (noch) nicht geht

- **Computer Use** (Bildschirmsteuerung) und **Diktieren**: von Anthropic für Linux noch nicht freigegeben.
- **Cowork** braucht QEMU/KVM. SteamOS bringt QEMU nicht mit, daher läuft Cowork dort
  voraussichtlich nicht. **Chat** und **Code** funktionieren.

### ⚙️ Schalter

| Umgebungsvariable | Wirkung |
|---|---|
| `LAKUEN_NO_UPDATE=1` | keine Update-Prüfung |
| `LAKUEN_PROFILE=Name` | mit diesem Profil starten (wie `--profile`) |
| `LAKUEN_FLAGS="--disable-gpu"` | zusätzliche Startparameter, z. B. bei Grafikproblemen |

### 🧪 Testen & selbst bauen

```bash
./test.sh             # schnell: shellcheck + 44 Updater-/Profil-Tests + 13 Signatur-Tests (ohne Internet)
./test.sh --full      # komplett: + verifizierter Build + Start-Test (Fenster, 2 Profile parallel)
./build.sh            # nur bauen, Ergebnis in ./dist
```

Benötigt: `bash curl gpg sha256sum bsdtar awk python3`, für `--full` zusätzlich `Xvfb xdotool xprop`.

**Automatisch vor jedem Release (CI):**

1. **Testen**: bei jedem Push, täglich und von Hand. Führt `./test.sh --full` aus.
2. **Release**: läuft **nur, wenn „Testen“ grün ist**, und veröffentlicht genau das getestete
   AppImage. So kommt kein kaputtes Update bei dir an.

Release von Hand auslösen: **Actions** → *Testen und Release* → **Run workflow**, oder einen
Commit mit `[release]` in der Nachricht auf `main` pushen.

### 🗑️ Deinstallieren

```bash
rm ~/Applications/Lakuen-Claude-x86_64.AppImage
rm ~/.local/share/applications/lakuen-claude*.desktop
rm ~/.local/share/icons/hicolor/256x256/apps/lakuen-claude.png
rm -r ~/.local/state/lakuen-claude
rm -r ~/.config/Claude ~/.config/lakuen-claude   # Anmeldungen + Einstellungen aller Profile
```

<div align="right"><a href="#lakuen-claude">⬆️ nach oben</a></div>

---

<a name="english"></a>

## 🇬🇧 English

> [🇩🇪 Zu Deutsch wechseln](#deutsch)

Anthropic ships Claude Desktop for Linux only as a `.deb` for Ubuntu/Debian, which SteamOS
can't install. **Lakuen Claude** wraps that exact official package into an AppImage you
just download and run. **The app itself is not modified.**

### ✨ At a glance

| | |
|---|---|
| 📦 **Original app** | Anthropic's official Linux `.deb`, unmodified |
| 🔐 **Verified origin** | Signature and checksums are checked on every build |
| 🔄 **Auto-update** | On launch: "New version – Update / Later" |
| 👥 **Multiple accounts** | Profiles run side by side, each with its own sign-in |
| 🤖 **Automatic releases** | GitHub checks for new Claude versions daily |
| ✅ **Tested** | No release if any test fails |
| 🎮 **SteamOS** | Download, make executable, run |

### 🚀 Installing on SteamOS

1. Switch to **Desktop Mode**.
2. **[Download Lakuen-Claude-x86_64.AppImage](https://github.com/elkarbeenus/lakuenclaude/releases/latest/download/Lakuen-Claude-x86_64.AppImage)**
3. Move the file to `~/Applications` (create the folder if needed).
4. Right-click → **Properties** → **Permissions** → tick **Is executable**.
5. Double-click. **Lakuen Claude** now shows up in your app menu.

<details>
<summary>💻 Or via terminal</summary>

```bash
mkdir -p ~/Applications && cd ~/Applications
curl -LO https://github.com/elkarbeenus/lakuenclaude/releases/latest/download/Lakuen-Claude-x86_64.AppImage
chmod +x Lakuen-Claude-x86_64.AppImage
./Lakuen-Claude-x86_64.AppImage
```
</details>

**Signing in:** Click login. Your default browser opens, sign in (e.g. with Google), and the
browser hands you straight back to the app.

### 📁 Giving Claude access to folders

1. Switch to the **Code** tab in the app.
2. Start a new session and pick a **project folder**.
3. Claude works inside that folder: reading and editing files, running commands, testing code.
   It asks before making changes. How much it may do without asking is set by the
   session's **permission mode**.

### 👥 Several accounts at once

Each **profile** has its own data folder, so its own sign-in, settings and history. Profiles
run **side by side** in separate windows. You sign in once per profile and never have to
sign out and back in again.

**Create a profile:** In the app menu, **right-click "Lakuen Claude"** → **Neues Profil
(weiterer Account) …** → enter a name, e.g. `Work`. You'll then find **"Lakuen Claude (Work)"**
in the menu.

**Sign in to the new profile:** **First** start the new profile, **then** click login. The
browser always hands back to the most recently started profile.

<details>
<summary>💻 Profiles via terminal</summary>

```bash
cd ~/Applications
./Lakuen-Claude-x86_64.AppImage --new-profile Work      # create + menu entry
./Lakuen-Claude-x86_64.AppImage --profile Work          # launch
./Lakuen-Claude-x86_64.AppImage --list-profiles         # list
./Lakuen-Claude-x86_64.AppImage --remove-profile Work   # remove menu entry
./Lakuen-Claude-x86_64.AppImage --check-update          # check for updates
```

Profile data lives in `~/.config/lakuen-claude/profiles/<name>`, the default profile in
`~/.config/Claude`. Names may contain letters, digits, spaces, `_` and `-`.
</details>

### 🔄 Updates

- On every launch the app quickly checks GitHub for a newer release.
- If there is one, a dialog appears: **Update** or **Later**.
- **Update** downloads the new version, verifies its **SHA-256 checksum**, replaces the
  AppImage and restarts in the same profile. If the checksum doesn't match, nothing changes.
- Offline or on errors, your current version simply starts.
- **If Claude is already running** (even just in the tray), it still checks. Updating closes all
  Claude windows cleanly and starts the new version.
- **Check by hand:** right-click "Lakuen Claude" in the app menu → **Nach Updates suchen**
  (check for updates). You always get an answer: up to date, update available, or GitHub unreachable.

<details>
<summary>🩺 No update dialog?</summary>

1. Right-click "Lakuen Claude" → **Nach Updates suchen**. It always reports a result.
2. Show the installed version: `~/Applications/Lakuen-Claude-x86_64.AppImage --version`
3. Newest version on GitHub: [Releases](https://github.com/elkarbeenus/lakuenclaude/releases/latest)
4. Older versions (up to r16) don't check while Claude runs in the background: **fully quit**
   Claude via its tray icon and start it again.
5. If all else fails, download the newest AppImage and replace the old file – your sign-in and
   settings are kept.
</details>

### 🛡️ Privacy & network – the honest version

| Who | Talks to | Why |
|---|---|---|
| **Our code** (`AppRun`: launcher, updater, profiles) | **only** `api.github.com` and `github.com` | update check and download |
| **The app** (Anthropic's original) | Anthropic's servers and services Anthropic uses | exactly like the official app |

- **We add no telemetry** and send no data to us or any third party. The update check is a
  plain request to GitHub without any user data.
- **We also don't remove or block anything.** The app behaves exactly like Anthropic's
  official Linux package, including its own error reporting via third-party services
  (e.g. **Sentry** is configured in the code). What Anthropic collects is covered by
  [Anthropic's privacy policy](https://www.anthropic.com/legal/privacy).
- Everything here is open and auditable: [`AppRun`](AppRun) is a readable shell script,
  [`build.sh`](build.sh) shows every step.

### 🔐 Where does the app come from? (chain of trust)

On **every** build, or it aborts:

1. 🔑 Anthropic's signing key must have the fingerprint
   `31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE` (from Anthropic's Linux docs).
2. ✍️ The official repository index must carry a valid signature from exactly that key (same
   rule as apt). Variants with an invalid signature are discarded; expired or revoked keys are
   rejected.
3. 🧮 The package list and the `.deb` must match the signed index via SHA-256.
4. 📦 Only then is it built. Anthropic's maintainer scripts are **not** executed.

Every release also carries a GitHub **build provenance attestation**:

```bash
gh attestation verify Lakuen-Claude-x86_64.AppImage -R elkarbeenus/lakuenclaude
```

### ⚠️ Not available (yet)

- **Computer Use** (screen control) and **dictation**: not yet enabled by Anthropic on Linux.
- **Cowork** needs QEMU/KVM. SteamOS doesn't ship QEMU, so Cowork most likely won't run
  there. **Chat** and **Code** work.

### ⚙️ Switches

| Environment variable | Effect |
|---|---|
| `LAKUEN_NO_UPDATE=1` | skip the update check |
| `LAKUEN_PROFILE=Name` | launch with this profile (same as `--profile`) |
| `LAKUEN_FLAGS="--disable-gpu"` | extra launch flags, e.g. for graphics issues |

### 🧪 Testing & building yourself

```bash
./test.sh             # quick: shellcheck + 44 updater/profile tests + 13 signature tests (offline)
./test.sh --full      # full: + verified build + launch test (window, 2 profiles side by side)
./build.sh            # build only, output in ./dist
```

Requires: `bash curl gpg sha256sum bsdtar awk python3`, plus `Xvfb xdotool xprop` for `--full`.

**Automatically before every release (CI):**

1. **Test**: on every push, daily and on demand. Runs `./test.sh --full`.
2. **Release**: runs **only if "Test" passed** and publishes exactly the tested AppImage,
   so a broken update never reaches you.

Trigger a release manually: **Actions** → *Testen und Release* → **Run workflow**, or push a
commit to `main` with `[release]` in its message.

### 🗑️ Uninstall

```bash
rm ~/Applications/Lakuen-Claude-x86_64.AppImage
rm ~/.local/share/applications/lakuen-claude*.desktop
rm ~/.local/share/icons/hicolor/256x256/apps/lakuen-claude.png
rm -r ~/.local/state/lakuen-claude
rm -r ~/.config/Claude ~/.config/lakuen-claude   # sign-ins + settings of all profiles
```

<div align="right"><a href="#lakuen-claude">⬆️ back to top</a></div>

---

<div align="center">
<sub>
Inoffizielles Community-Projekt, nicht von Anthropic. · Unofficial community project, not affiliated with Anthropic.<br>
Die App unterliegt den <a href="https://www.anthropic.com/legal/consumer-terms">Nutzungsbedingungen von Anthropic</a>. ·
The app is subject to <a href="https://www.anthropic.com/legal/consumer-terms">Anthropic's terms</a>.<br>
Skripte in diesem Repo / scripts in this repo: <a href="LICENSE">MIT</a>
</sub>
</div>
