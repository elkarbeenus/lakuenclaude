#!/usr/bin/env bash
# build.sh – baut "Lakuen Claude" als AppImage aus Anthropics OFFIZIELLEM .deb.
#
# Die App selbst wird 1:1 übernommen (keine Patches). Dazu kommen nur:
#   - AppRun            (Starter + Updater, siehe AppRun im Repo)
#   - .desktop + Icon   (für appimagetool / Startmenü)
#   - lakuen-release    (eigene Versionsnummer für den Updater)
#
# Prüfkette, bevor irgendetwas gebaut wird:
#   1. Signaturschlüssel  -> Fingerprint muss exakt Anthropics sein
#   2. InRelease          -> GPG-Signatur von genau diesem Schlüssel
#   3. Packages           -> SHA-256 aus dem signierten Index
#   4. claude-desktop.deb -> SHA-256 aus der Packages-Liste
#   5. appimagetool + Runtime -> fest eingetragene SHA-256
#
# Benötigt: bash, curl, gpg, sha256sum, bsdtar, awk, python3
#
# Aufruf:  ./build.sh [AUSGABEORDNER]          (Standard: ./dist)
# Umgebungsvariablen:
#   BUILD_NUMBER   wird an die Version angehängt (Tag: v<anthropic>-r<N>), Standard 0
#   CHECK_ONLY=1   nur verifizieren und neueste Anthropic-Version ausgeben, nicht bauen
#
# Ausgabe in AUSGABEORDNER:
#   Lakuen-Claude-x86_64.AppImage, SHA256SUMS, release-tag, anthropic-version

set -euo pipefail

# --- Feste Vertrauensanker ----------------------------------------------------
REPO='https://downloads.claude.ai/claude-desktop/apt/stable'
KEY_URL='https://downloads.claude.ai/claude-desktop/key.asc'
ANTHROPIC_FPR='31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE'   # aus Anthropics Linux-Doku

APPIMAGETOOL_URL='https://github.com/AppImage/appimagetool/releases/download/1.9.1/appimagetool-x86_64.AppImage'
APPIMAGETOOL_SHA256='ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0'
RUNTIME_URL='https://github.com/AppImage/type2-runtime/releases/download/20251108/runtime-x86_64'
RUNTIME_SHA256='2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d'
# ------------------------------------------------------------------------------

ARCH_DEB='amd64'
ASSET_NAME='Lakuen-Claude-x86_64.AppImage'
SRC_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
OUT_DIR=$(mkdir -p "${1:-$SRC_DIR/dist}" && cd "${1:-$SRC_DIR/dist}" && pwd)
BUILD_NUMBER=${BUILD_NUMBER:-0}

die() { echo "FEHLER: $*" >&2; exit 1; }
step() { echo; echo "==> $*"; }

for cmd in curl gpg sha256sum bsdtar awk python3; do
	command -v "$cmd" >/dev/null || die "'$cmd' fehlt"
done
[[ $BUILD_NUMBER =~ ^[0-9]+$ ]] || die "BUILD_NUMBER muss eine Zahl sein"

WORK=$(mktemp -d "${TMPDIR:-/tmp}/lakuen-build.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"
export GNUPGHOME="$WORK/gnupg"
mkdir -m 700 "$GNUPGHOME"

check_sha256() { # datei erwarteter_hash
	local actual
	actual=$(sha256sum "$1" | awk '{print $1}')
	[[ $actual == "$2" ]] || die "SHA-256 von $1 stimmt nicht (erwartet $2, ist $actual)"
	echo "    SHA-256 ok: $1"
}

step 'Anthropics Signaturschlüssel laden und Fingerprint prüfen'
curl -fsSL -o key.asc "$KEY_URL"
mapfile -t fprs < <(gpg --show-keys --with-colons key.asc | awk -F: '$1=="fpr"{print $10}')
[[ ${#fprs[@]} -ge 1 && ${fprs[0]} == "$ANTHROPIC_FPR" ]] \
	|| die "Unerwarteter Schlüssel: ${fprs[*]:-keiner}"
gpg --quiet --import key.asc
echo "    Schlüssel ok: $ANTHROPIC_FPR"

step 'Signierten Repo-Index (InRelease) prüfen'
curl -fsSL -o InRelease "$REPO/dists/stable/InRelease"
status=$(gpg --status-fd 1 --output Release --decrypt InRelease 2>/dev/null) \
	|| die 'InRelease: Signaturprüfung fehlgeschlagen'
# VALIDSIG: letztes Feld = Fingerprint des Hauptschlüssels
grep -qE "^\[GNUPG:\] VALIDSIG .* ${ANTHROPIC_FPR}\$" <<<"$status" \
	|| die 'InRelease ist nicht von Anthropics Schlüssel signiert'
echo '    Signatur ok'

step 'Paketliste laden und gegen signierten Index prüfen'
pkgs_path="main/binary-${ARCH_DEB}/Packages"
pkgs_sha=$(awk -v p="$pkgs_path" '
	/^SHA256:/ {s=1; next}
	/^[^ ]/    {s=0}
	s && $3==p {print $1; exit}' Release)
[[ -n $pkgs_sha ]] || die "Kein SHA-256 für $pkgs_path im signierten Index"
curl -fsSL -o Packages "$REPO/dists/stable/$pkgs_path"
check_sha256 Packages "$pkgs_sha"

step 'Neueste claude-desktop-Version suchen'
entry=$(awk -v RS= -F'\n' '
	{
		pkg=ver=file=sha=""
		for (i=1; i<=NF; i++) {
			if ($i ~ /^Package: /)  pkg=substr($i,10)
			if ($i ~ /^Version: /)  ver=substr($i,10)
			if ($i ~ /^Filename: /) file=substr($i,11)
			if ($i ~ /^SHA256: /)   sha=substr($i,9)
		}
		if (pkg=="claude-desktop" && ver!="" && file!="" && sha!="")
			print ver "\t" file "\t" sha
	}' Packages | sort -t$'\t' -k1,1V | tail -n1)
[[ -n $entry ]] || die 'claude-desktop nicht in der Paketliste gefunden'
IFS=$'\t' read -r VERSION DEB_FILE DEB_SHA <<<"$entry"
[[ $VERSION =~ ^[0-9A-Za-z.+~-]+$ ]] || die "Seltsame Version: $VERSION"
[[ $DEB_FILE =~ ^pool/[A-Za-z0-9/._+~-]+\.deb$ ]] || die "Seltsamer Paketpfad: $DEB_FILE"
echo "    Anthropic-Version: $VERSION"
echo "$VERSION" > "$OUT_DIR/anthropic-version"

if [[ ${CHECK_ONLY:-0} == 1 ]]; then
	echo "$VERSION"
	exit 0
fi

TAG="v${VERSION}-r${BUILD_NUMBER}"

step "Paket laden und prüfen ($DEB_FILE)"
curl -fsSL -o claude.deb "$REPO/$DEB_FILE"
check_sha256 claude.deb "$DEB_SHA"

step 'Paket entpacken'
mkdir deb root
bsdtar -xf claude.deb -C deb
data_tar=$(find deb -maxdepth 1 -name 'data.tar*' | head -n1)
[[ -n $data_tar ]] || die 'data.tar fehlt im .deb'
bsdtar -xf "$data_tar" -C root
# Wartungsskripte (postinst usw.) aus control.tar werden bewusst NICHT verwendet.

app_dir='root/usr/lib/claude-desktop'
[[ -x $app_dir/claude-desktop && -f $app_dir/resources/app.asar ]] \
	|| die "Unerwarteter Paketaufbau: $app_dir/claude-desktop oder app.asar fehlt"

step 'Fenster-Klasse aus package.json lesen (für Taskleisten-Icon)'
# Liest nur – app.asar bleibt unverändert.
WM_CLASS=$(python3 -I - "$app_dir/resources/app.asar" <<'PY' || true
import json, struct, sys
with open(sys.argv[1], 'rb') as f:
    head = f.read(16)
    header_size = struct.unpack('<I', head[4:8])[0]
    json_len = struct.unpack('<I', head[12:16])[0]
    header = json.loads(f.read(json_len))
    entry = header['files']['package.json']
    f.seek(8 + header_size + int(entry['offset']))
    pkg = json.loads(f.read(entry['size']))
name = pkg.get('desktopName') or ''
if name.endswith('.desktop'):
    name = name[:-len('.desktop')]
print(name)
PY
)
[[ $WM_CLASS =~ ^[A-Za-z0-9._-]+$ ]] || WM_CLASS='claude-desktop'
echo "    WM_CLASS: $WM_CLASS"

step 'AppDir zusammenstellen'
APPDIR="$WORK/AppDir"
mkdir -p "$APPDIR/usr/lib" "$APPDIR/usr/share"
cp -a "$app_dir" "$APPDIR/usr/lib/"
[[ -d root/usr/share/icons ]] && cp -a root/usr/share/icons "$APPDIR/usr/share/"
# Ein AppImage kann nie SUID-Dateien enthalten. Chromium nutzt stattdessen
# den User-Namespace-Sandbox (auf SteamOS verfügbar).
chmod u-s "$APPDIR/usr/lib/claude-desktop/chrome-sandbox" 2>/dev/null || true

install -m 755 "$SRC_DIR/AppRun" "$APPDIR/AppRun"
printf '%s\n' "$TAG" > "$APPDIR/lakuen-release"
printf '%s\n' "$WM_CLASS" > "$APPDIR/lakuen-wmclass"

icon_src=''
for s in 256x256 128x128 48x48; do
	f=$(find "$APPDIR/usr/share/icons/hicolor/$s/apps" -name '*.png' 2>/dev/null | head -n1 || true)
	[[ -n $f ]] && { icon_src=$f; break; }
done
[[ -n $icon_src ]] || die 'Kein Icon im Paket gefunden'
cp "$icon_src" "$APPDIR/lakuen-claude.png"

cat > "$APPDIR/lakuen-claude.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Lakuen Claude
Comment=Claude Desktop (offizielles Anthropic-Paket als AppImage)
Exec=lakuen-claude %U
Icon=lakuen-claude
Terminal=false
Categories=Office;Utility;
MimeType=x-scheme-handler/claude;
StartupWMClass=$WM_CLASS
X-AppImage-Version=$TAG
EOF

step 'AppImage-Werkzeuge laden und prüfen'
curl -fsSL -o appimagetool "$APPIMAGETOOL_URL"
check_sha256 appimagetool "$APPIMAGETOOL_SHA256"
curl -fsSL -o runtime "$RUNTIME_URL"
check_sha256 runtime "$RUNTIME_SHA256"
chmod +x appimagetool

step "AppImage bauen ($TAG)"
OUT="$OUT_DIR/$ASSET_NAME"
rm -f "$OUT"
APPIMAGE_EXTRACT_AND_RUN=1 ARCH=x86_64 ./appimagetool --no-appstream \
	--runtime-file runtime "$APPDIR" "$OUT" >/dev/null 2>&1 \
	|| die 'appimagetool fehlgeschlagen'
chmod +x "$OUT"

(cd "$OUT_DIR" && sha256sum "$ASSET_NAME" > SHA256SUMS)
printf '%s\n' "$TAG" > "$OUT_DIR/release-tag"

echo
echo "Fertig: $OUT"
echo "Tag:    $TAG"
cat "$OUT_DIR/SHA256SUMS"
