#!/usr/bin/env bash
# Testet die Updater- und Integrationslogik von AppRun ohne echte App:
# Fake-App, Fake-GitHub (lokaler HTTP-Server) und Dialog-Attrappen.
# shellcheck disable=SC2015,SC2016  # Test-Kurzschreibweise / bewusst wörtliches $0
set -euo pipefail
[[ -n ${GITHUB_ACTIONS:-} ]] && trap 'echo "::error::${BASH_SOURCE[0]##*/} Zeile $LINENO: $BASH_COMMAND"' ERR

SRC=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d)
SERVER_PID=''
cleanup() { [[ -n $SERVER_PID ]] && kill "$SERVER_PID" 2>/dev/null; rm -rf "$T"; }
trap cleanup EXIT

PORT=$((20000 + RANDOM % 20000))
ASSET='Lakuen-Claude-x86_64.AppImage'
pass=0 fail=0
ok()  { echo "  ok   $1"; pass=$((pass + 1)); }
bad() {
	echo "  FAIL $1"
	[[ -n ${GITHUB_ACTIONS:-} ]] && echo "::error::Test fehlgeschlagen: $1"
	fail=$((fail + 1))
}

# Fake-AppDir für Version $1 – "App" gibt nur Version + Argumente aus
make_appdir() {
	local d="$T/appdir-$1"
	mkdir -p "$d/usr/lib/claude-desktop"
	cp "$SRC/AppRun" "$d/AppRun"
	echo "$1" > "$d/lakuen-release"
	echo 'claude-test' > "$d/lakuen-wmclass"
	printf 'PNG' > "$d/lakuen-claude.png"
	printf '#!/bin/sh\necho "RUN %s args:$*"\n' "$1" > "$d/usr/lib/claude-desktop/claude-desktop"
	chmod +x "$d/AppRun" "$d/usr/lib/claude-desktop/claude-desktop"
}
# Fake-"AppImage": setzt APPIMAGE wie die echte Runtime und startet AppRun
make_appimage() { # version ziel
	printf '#!/usr/bin/env bash\nAPPIMAGE="$(readlink -f "$0")" exec %q "$@"\n' \
		"$T/appdir-$1/AppRun" > "$2"
	chmod +x "$2"
}

make_appdir v1.0.0-r1
make_appdir v1.1.0-r2

# Fake-GitHub
SRV="$T/srv"
mkdir -p "$SRV/api" "$SRV/download/v1.1.0-r2" "$SRV/download/v1.1.0-r3"
make_appimage v1.1.0-r2 "$SRV/download/v1.1.0-r2/$ASSET"
(cd "$SRV/download/v1.1.0-r2" && sha256sum "$ASSET" > SHA256SUMS)
# r3: absichtlich falsche Prüfsumme
cp "$SRV/download/v1.1.0-r2/$ASSET" "$SRV/download/v1.1.0-r3/$ASSET"
echo "0000000000000000000000000000000000000000000000000000000000000000  $ASSET" \
	> "$SRV/download/v1.1.0-r3/SHA256SUMS"
set_latest() { printf '{"url":"x","tag_name": "%s","name":"x"}' "$1" > "$SRV/api/latest"; }
(cd "$SRV" && exec python3 -m http.server "$PORT" --bind 127.0.0.1 >/dev/null 2>&1) &
SERVER_PID=$!
for _ in $(seq 50); do curl -fs "http://127.0.0.1:$PORT/" >/dev/null 2>&1 && break; sleep 0.1; done

# Dialog-Attrappen: Antwort steht in $T/answer (0 = Aktualisieren, 1 = Später)
BIN="$T/bin"
mkdir -p "$BIN"
cat > "$BIN/kdialog" <<EOF
#!/bin/sh
echo "kdialog \$*" >> "$T/dialog.log"
case "\$*" in *--yesno*) exit \$(cat "$T/answer");; esac
exit 0
EOF
printf '#!/bin/sh\necho "xdg-mime $*" >> %q\n' "$T/xdg.log" > "$BIN/xdg-mime"
chmod +x "$BIN"/*

export PATH="$BIN:$PATH"
export HOME="$T/home" XDG_DATA_HOME="$T/home/.local/share"
# GitHub-Runner setzen XDG_CONFIG_HOME u. a. global – für die Tests fest auf $HOME
export XDG_CONFIG_HOME="$T/home/.config" XDG_STATE_HOME="$T/home/.local/state"
export LAKUEN_UPDATE_API="http://127.0.0.1:$PORT/api/latest"
export LAKUEN_DOWNLOAD_BASE="http://127.0.0.1:$PORT/download"
export no_proxy='127.0.0.1' NO_PROXY='127.0.0.1'
mkdir -p "$HOME/Applications"
INST="$HOME/Applications/$ASSET"

fresh() { make_appimage v1.0.0-r1 "$INST"; rm -f "$T/dialog.log" "$T/xdg.log"; }
run() { "$INST" "$@" 2>/dev/null; }

echo 'Updater-Tests'

fresh; set_latest v1.1.0-r2; echo 0 > "$T/answer"
out=$(run)
[[ $out == 'RUN v1.1.0-r2 '* ]] && ok 'neues Release + Aktualisieren -> neue Version startet' || bad "Update angenommen: $out"
cmp -s "$INST" "$SRV/download/v1.1.0-r2/$ASSET" && ok 'AppImage wurde ersetzt' || bad 'AppImage nicht ersetzt'
[[ ! -e $INST.update && ! -e $INST.sha256sums ]] && ok 'keine Reste nach Update' || bad 'Temp-Dateien übrig'
out=$(run)
[[ $out == 'RUN v1.1.0-r2 '* && $(grep -c -- --yesno "$T/dialog.log") == 1 ]] \
	&& ok 'nach Update keine erneute Nachfrage' || bad "zweiter Start: $out"

fresh; set_latest v1.1.0-r2; echo 1 > "$T/answer"
out=$(run)
[[ $out == 'RUN v1.0.0-r1 '* ]] && ok 'Später -> alte Version startet' || bad "Später: $out"
grep -q 'appdir-v1.0.0-r1' "$INST" && ok 'Später -> AppImage unverändert' || bad 'Später hat ersetzt'

fresh; set_latest v1.0.0-r1
out=$(run)
[[ $out == 'RUN v1.0.0-r1 '* && ! -s $T/dialog.log ]] && ok 'gleiche Version -> kein Dialog' || bad "gleiche Version: $out"

fresh; set_latest v0.9.0-r9
out=$(run)
[[ $out == 'RUN v1.0.0-r1 '* && ! -s $T/dialog.log ]] && ok 'ältere Version -> kein Dialog' || bad "ältere Version: $out"

fresh; set_latest v1.1.0-r3; echo 0 > "$T/answer"
out=$(run)
[[ $out == 'RUN v1.0.0-r1 '* ]] && ok 'falsche Prüfsumme -> alte Version startet' || bad "Prüfsumme: $out"
grep -q 'appdir-v1.0.0-r1' "$INST" && [[ ! -e $INST.update ]] && ok 'falsche Prüfsumme -> nichts ersetzt' || bad 'Prüfsumme: ersetzt/Reste'
grep -q -- '--error' "$T/dialog.log" && ok 'falsche Prüfsumme -> Fehlermeldung' || bad 'keine Fehlermeldung'

fresh; set_latest v1.1.0-r2
out=$(run 'claude://login/callback?x=1')
[[ $out == 'RUN v1.0.0-r1 args:'*'claude://login/callback?x=1' && ! -s $T/dialog.log ]] \
	&& ok 'Login-Link -> kein Update-Dialog, Link wird durchgereicht' || bad "Login-Link: $out"

fresh; set_latest v1.1.0-r2
out=$(LAKUEN_NO_UPDATE=1 run)
[[ $out == 'RUN v1.0.0-r1 '* && ! -s $T/dialog.log ]] && ok 'LAKUEN_NO_UPDATE=1 -> keine Prüfung' || bad "NO_UPDATE: $out"

fresh; set_latest 'v1.1.0;touch${IFS}pwned'
out=$(run)
[[ $out == 'RUN v1.0.0-r1 '* && ! -s $T/dialog.log ]] && ok 'kaputter Tag -> ignoriert' || bad "kaputter Tag: $out"

fresh
start=$(date +%s)
out=$(LAKUEN_UPDATE_API='http://127.0.0.1:1/nope' run)
[[ $out == 'RUN v1.0.0-r1 '* && $(($(date +%s) - start)) -lt 8 ]] && ok 'offline -> startet sofort normal' || bad "offline: $out"

desk="$XDG_DATA_HOME/applications/lakuen-claude.desktop"
grep -qx "Exec=\"$INST\" %U" "$desk" && grep -qx 'MimeType=x-scheme-handler/claude;' "$desk" \
	&& ok 'Startmenü-Eintrag mit claude://-Handler' || bad 'Desktop-Datei falsch'
grep -qx 'StartupWMClass=claude-test' "$desk" && ok 'Fensterklasse übernommen' || bad 'WM-Klasse fehlt'
fresh; run >/dev/null
[[ ! -e $T/xdg.log ]] && ok 'Startmenü-Eintrag unverändert -> nicht neu registriert' || bad 'unnötig neu registriert'
rm -f "$desk"; run >/dev/null
grep -q 'default lakuen-claude.desktop x-scheme-handler/claude' "$T/xdg.log" \
	&& ok 'claude://-Handler wird bei xdg-mime registriert' || bad 'xdg-mime nicht aufgerufen'

echo
echo 'Profil-Tests'
PDIR="$HOME/.config/lakuen-claude/profiles"
STATE="$HOME/.local/state/lakuen-claude/last-profile"

fresh; set_latest v1.0.0-r1
out=$(run)
[[ $out != *--user-data-dir* ]] && ok 'Standardprofil -> normaler Datenordner' || bad "Standard: $out"
[[ -f $STATE && -z $(cat "$STATE") ]] && ok 'Standardprofil wird als zuletzt genutzt gemerkt' || bad 'last-profile (Standard)'

out=$(run --profile Arbeit)
[[ $out == *"--user-data-dir=$PDIR/Arbeit"* ]] && ok '--profile Arbeit -> eigener Datenordner' || bad "Profil: $out"
[[ -d $PDIR/Arbeit && $(cat "$STATE") == Arbeit ]] && ok 'Profilordner angelegt + gemerkt' || bad 'Profilordner/State'

out=$(run 'claude://login?code=1')
[[ $out == *"--user-data-dir=$PDIR/Arbeit"*'claude://login?code=1' ]] \
	&& ok 'Login-Link geht an zuletzt gestartetes Profil' || bad "Login-Routing: $out"
[[ $(cat "$STATE") == Arbeit ]] && ok 'Login-Link ändert gemerktes Profil nicht' || bad 'State durch Link geändert'

out=$("$INST" --profile 'Zwei Wörter' 2>&1 || true)
[[ $out == *'Ungültiger Profilname'* && $out != RUN* ]] && ok 'ungültiger Profilname -> abgelehnt' || bad "ungültig: $out"
out=$("$INST" --profile '../../etc' 2>&1 || true)
[[ $out == *'Ungültiger Profilname'* ]] && ok 'Pfad im Profilnamen -> abgelehnt' || bad "Pfad: $out"

run --new-profile 'Uni 2' >/dev/null 2>&1
pf="$XDG_DATA_HOME/applications/lakuen-claude-profile-uni-2.desktop"
grep -qx "Exec=\"$INST\" --profile \"Uni 2\" %U" "$pf" 2>/dev/null && grep -qx 'Name=Lakuen Claude (Uni 2)' "$pf" \
	&& ok '--new-profile legt Startmenü-Eintrag an' || bad 'new-profile Desktop-Datei'
! grep -q MimeType "$pf" && ok 'Profil-Eintrag übernimmt keinen claude://-Handler' || bad 'MimeType im Profil'
out=$(run --profile 'Uni 2')
[[ $out == *"--user-data-dir=$PDIR/Uni 2"* ]] && ok 'Profil mit Leerzeichen startet' || bad "Uni 2: $out"
out=$(run --list-profiles)
[[ $out == *'(Standard)'*Arbeit*'Uni 2'* ]] && ok '--list-profiles' || bad "list: $out"
run --remove-profile 'Uni 2' >/dev/null
[[ ! -e $pf && -d "$PDIR/Uni 2" ]] && ok '--remove-profile: Eintrag weg, Daten bleiben' || bad 'remove-profile'
grep -q 'new-profile;' "$desk" && ok 'Rechtsklick-Aktion „Neues Profil“ im Startmenü' || bad 'Desktop Action fehlt'

fresh; set_latest v1.1.0-r2; echo 0 > "$T/answer"
out=$(run --profile Arbeit)
[[ $out == 'RUN v1.1.0-r2 '*"--user-data-dir=$PDIR/Arbeit"* ]] && ok 'Update im Profil -> Neustart im selben Profil' || bad "Update+Profil: $out"

echo
echo 'Manuelle Suche und laufende Instanzen'

fresh; set_latest v1.0.0-r1
out=$(run --check-update)
[[ -z $out ]] && grep -q -- '--msgbox Du hast die neueste Version: v1.0.0-r1' "$T/dialog.log" \
	&& ok '--check-update aktuell -> Meldung, App startet nicht' || bad "check-update aktuell: $out"

fresh
out=$(LAKUEN_UPDATE_API='http://127.0.0.1:1/nope' run --check-update)
[[ -z $out ]] && grep -q -- '--error GitHub ist gerade nicht erreichbar' "$T/dialog.log" \
	&& ok '--check-update offline -> Fehlermeldung' || bad "check-update offline: $out"

fresh; set_latest v1.1.0-r2; echo 0 > "$T/answer"
out=$(run --check-update)
[[ $out == 'RUN v1.1.0-r2 '* ]] && cmp -s "$INST" "$SRV/download/v1.1.0-r2/$ASSET" \
	&& ok '--check-update mit Update -> installiert + neue Version startet' || bad "check-update Update: $out"

# läuft der Prozess wirklich? (Zombies zählen nicht)
alive() { local st; st=$(ps -o stat= -p "$1" 2>/dev/null) && [[ $st != Z* ]]; }
# Fake "laufende Instanz": eine Kopie von sleep, die claude-desktop heißt
fake_running() { # verzeichnis programm args...
	local dir="$T/$1/usr/lib/claude-desktop"; shift
	mkdir -p "$dir"
	cp "$(command -v "$1")" "$dir/claude-desktop"; shift
	"$dir/claude-desktop" "$@" >/dev/null 2>&1 &
	echo $!
}

fresh; set_latest v1.1.0-r2; echo 1 > "$T/answer"
pid=$(fake_running mount-a sleep 300); sleep 0.3
out=$(run)
grep -q 'läuft gerade' "$T/dialog.log" && ok 'laufende Instanz -> Update wird trotzdem angeboten' || bad 'kein Dialog bei laufender App'
[[ $out == 'RUN v1.0.0-r1 '* ]] && alive "$pid" \
	&& ok 'laufende Instanz + Später -> nichts beendet' || bad "laufend+Später: $out"
kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true

fresh; set_latest v1.1.0-r2; echo 0 > "$T/answer"
pid=$(fake_running mount-b sleep 300); sleep 0.3
out=$(run --profile Arbeit)
sleep 0.3
! alive "$pid" && ok 'laufende Instanz + Aktualisieren -> sauber beendet' || bad 'laufende Instanz nicht beendet'
[[ $out == 'RUN v1.1.0-r2 '*"--user-data-dir=$PDIR/Arbeit"* ]] \
	&& ok '… und neue Version startet im selben Profil' || bad "laufend+Update: $out"
kill -9 "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true

fresh; set_latest v1.1.0-r2; echo 0 > "$T/answer"
pid=$(fake_running mount-c bash -c 'trap "" TERM; while :; do sleep 0.2; done'); sleep 0.3
out=$(LAKUEN_STOP_TIMEOUT=1 run)
[[ -z $out ]] && grep -q 'ließ sich nicht automatisch beenden' "$T/dialog.log" \
	&& cmp -s "$INST" "$SRV/download/v1.1.0-r2/$ASSET" \
	&& ok 'hängende Instanz -> Update installiert, Hinweis, kein Doppelstart' || bad "hängend: $out"
kill -9 "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true

grep -q 'Actions=check-update;new-profile;' "$desk" && grep -qx "Exec=\"$INST\" --check-update" "$desk" \
	&& ok 'Rechtsklick-Aktion „Nach Updates suchen“ im Startmenü' || bad 'check-update Aktion fehlt'

out=$("$T/appdir-v1.0.0-r1/AppRun" --version)
[[ $out == 'Lakuen Claude v1.0.0-r1' ]] && ok '--version' || bad "--version: $out"

echo
echo "$pass bestanden, $fail fehlgeschlagen"
[[ $fail -eq 0 ]]
