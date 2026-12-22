#!/usr/bin/env bash
# Prüft ein fertig gebautes AppImage: Aufbau, Version und ob die App wirklich startet.
# Aufruf: tests/smoke-test.sh dist/Lakuen-Claude-x86_64.AppImage
set -euo pipefail
[[ -n ${GITHUB_ACTIONS:-} ]] && trap 'echo "::error::${BASH_SOURCE[0]##*/} Zeile $LINENO: $BASH_COMMAND"' ERR

APPIMAGE_FILE=$(readlink -f "$1")
T=$(mktemp -d)
# Alle Prozesse dieses Tests tragen diese Markierung in ihrer Umgebung. So
# werden beim Aufräumen genau sie beendet – auch Hintergrundprozesse der App,
# und nie eine Claude-Instanz, die du selbst gerade offen hast.
export LAKUEN_SMOKE_MARK="$T"
xvfb_pid=''

marked_pids() {
	local p
	for p in /proc/[0-9]*; do
		[[ ${p#/proc/} == "$$" ]] && continue
		grep -qzx "LAKUEN_SMOKE_MARK=$T" "$p/environ" 2>/dev/null && echo "${p#/proc/}"
	done
	return 0
}
stop_all() {
	local pids i
	mapfile -t pids < <(marked_pids)
	[[ ${#pids[@]} -gt 0 ]] && { kill "${pids[@]}" 2>/dev/null || true; }
	for i in $(seq 20); do
		mapfile -t pids < <(marked_pids)
		[[ ${#pids[@]} -eq 0 ]] && break
		[[ $i -eq 15 ]] && { kill -9 "${pids[@]}" 2>/dev/null || true; }
		sleep 0.5
	done
	if [[ -n $xvfb_pid ]]; then kill "$xvfb_pid" 2>/dev/null || true; fi
	return 0
}
cleanup() {
	stop_all
	local i
	for i in 1 2 3 4 5; do
		rm -rf "$T" 2>/dev/null && return 0
		sleep 1
	done
	echo "    Hinweis: Testordner $T konnte nicht ganz gelöscht werden" >&2
	return 0
}
trap cleanup EXIT
export APPIMAGE_EXTRACT_AND_RUN=1   # CI hat kein FUSE
for c in Xvfb xdotool xprop; do command -v "$c" >/dev/null || { echo "::error::$c fehlt"; exit 1; }; done
fail() { echo "::error::$*"; exit 1; }

echo '--> Version'
ver=$("$APPIMAGE_FILE" --version)
echo "    $ver"
[[ $ver =~ ^Lakuen\ Claude\ v[0-9A-Za-z.+~-]+-r[0-9]+$ ]] || fail "Unerwartete Version: $ver"

echo '--> Aufbau'
(cd "$T" && "$APPIMAGE_FILE" --appimage-extract >/dev/null)
R="$T/squashfs-root"
for f in AppRun lakuen-release lakuen-wmclass lakuen-claude.desktop lakuen-claude.png \
	usr/lib/claude-desktop/claude-desktop usr/lib/claude-desktop/resources/app.asar; do
	[[ -e $R/$f ]] || fail "fehlt im AppImage: $f"
done
cmp -s "$R/AppRun" "$(dirname "$0")/../AppRun" || fail 'AppRun im Image weicht vom Repo ab'
[[ -z $(find "$R" -perm -4000) ]] || fail 'SUID-Datei im Image'
echo '    ok'

echo '--> Startet die App und öffnet sie ein Fenster? (max. 45 s)'
wm_class=$(cat "$R/lakuen-wmclass")
mkdir -p "$T/home"
# GitHub-Runner setzen XDG-Pfade global – für den Test fest auf das Test-Home
export XDG_CONFIG_HOME="$T/home/.config" XDG_DATA_HOME="$T/home/.local/share" \
	XDG_STATE_HOME="$T/home/.local/state" XDG_CACHE_HOME="$T/home/.cache"
display=":$((90 + RANDOM % 9))"
Xvfb "$display" -screen 0 1280x800x24 -nolisten tcp >/dev/null 2>&1 &
xvfb_pid=$!
sleep 1
DISPLAY=$display HOME="$T/home" LAKUEN_NO_UPDATE=1 \
	"$APPIMAGE_FILE" >"$T/app.log" 2>&1 &
app_pid=$!

found=''
for _ in $(seq 45); do
	if ! kill -0 "$app_pid" 2>/dev/null; then
		tail -n 40 "$T/app.log" | sed 's/^/    /'
		stop_all
		fail "App hat sich vorzeitig beendet. Log: $(tail -n 5 "$T/app.log" | tr '\n' ' ')"
	fi
	found=$(DISPLAY=$display xdotool search --onlyvisible --class "^${wm_class}\$" 2>/dev/null | head -n1 || true)
	[[ -n $found ]] && break
	sleep 1
done
if [[ -z $found ]]; then
	echo '    Sichtbare Fenster:'
	for w in $(DISPLAY=$display xdotool search --onlyvisible --name '.' 2>/dev/null); do
		echo "      $(DISPLAY=$display xprop -id "$w" WM_CLASS 2>/dev/null) $(DISPLAY=$display xdotool getwindowname "$w" 2>/dev/null)"
	done
	tail -n 20 "$T/app.log" | sed 's/^/    /'
	stop_all
	fail "Kein Fenster mit Klasse '$wm_class' erschienen (Taskleisten-Icon würde nicht passen)"
fi
echo "    Fenster gefunden: \"$(DISPLAY=$display xdotool getwindowname "$found" 2>/dev/null)\" (Klasse $wm_class)"
sleep 5
kill -0 "$app_pid" 2>/dev/null || { stop_all; fail 'App ist kurz nach dem Öffnen abgestürzt'; }
echo '    ok'

echo '--> Zweites Profil parallel (eigener Account)'
DISPLAY=$display HOME="$T/home" LAKUEN_NO_UPDATE=1 \
	"$APPIMAGE_FILE" --profile CI >"$T/app2.log" 2>&1 &
app2_pid=$!
windows=0
for _ in $(seq 45); do
	kill -0 "$app2_pid" 2>/dev/null || {
		tail -n 20 "$T/app2.log" | sed 's/^/    /'
		stop_all
		fail 'Zweites Profil hat sich beendet (läuft nicht parallel zum ersten)'
	}
	windows=$( (DISPLAY=$display xdotool search --onlyvisible --class "^${wm_class}\$" 2>/dev/null || true) | wc -l)
	[[ $windows -ge 2 ]] && break
	sleep 1
done
profile_dir="$T/home/.config/lakuen-claude/profiles/CI"
profile_files=$( (find "$profile_dir" -mindepth 1 2>/dev/null || true) | wc -l)
echo "    Fenster: $windows, Dateien im Profilordner: $profile_files"
if [[ $windows -lt 2 || $profile_files -eq 0 ]]; then
	tail -n 20 "$T/app2.log" | sed 's/^/    /'
	stop_all
	fail "Profil-Test fehlgeschlagen (Fenster: $windows, Profildateien: $profile_files)"
fi
[[ -d $T/home/.config/Claude ]] || { stop_all; fail 'Standardprofil hat keinen eigenen Datenordner'; }
echo '    ok'

echo '--> Beenden und Aufräumen'
stop_all
left=$(marked_pids)
[[ -z $left ]] || fail "Prozesse lassen sich nicht beenden: $left"
[[ -f $T/home/.local/share/applications/lakuen-claude.desktop ]] || fail 'Startmenü-Eintrag wurde nicht angelegt'
echo '    ok'
echo 'Smoke-Test bestanden.'
