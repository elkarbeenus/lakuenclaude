#!/usr/bin/env bash
# Testet die Signaturprüfung von build.sh gegen ein nachgebautes apt-Repo
# mit eigenen Testschlüsseln – ohne Internet. Jede Variante, die Anthropic
# liefern könnte, muss richtig angenommen bzw. abgelehnt werden.
set -euo pipefail
[[ -n ${GITHUB_ACTIONS:-} ]] && trap 'echo "::error::${BASH_SOURCE[0]##*/} Zeile $LINENO: $BASH_COMMAND"' ERR

SRC=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d)
SERVER_PID=''
cleanup() { [[ -n $SERVER_PID ]] && kill "$SERVER_PID" 2>/dev/null; rm -rf "$T" 2>/dev/null || true; }
trap cleanup EXIT

PORT=$((20000 + RANDOM % 20000))
pass=0 fail=0
ok()  { echo "  ok   $1"; pass=$((pass + 1)); }
bad() {
	echo "  FAIL $1"
	[[ -n ${GITHUB_ACTIONS:-} ]] && echo "::error::Signatur-Test fehlgeschlagen: $1"
	fail=$((fail + 1))
}

# --- Testschlüssel -------------------------------------------------------------
export GNUPGHOME="$T/gnupg"
mkdir -m 700 "$GNUPGHOME"
gen_key() { # name [ablauf]
	gpg -q --batch --passphrase '' --quick-gen-key "$1 <$1@test.invalid>" ed25519 sign "${2:-never}" 2>/dev/null
	gpg --with-colons -k "$1@test.invalid" | awk -F: '$1=="fpr"{print $10; exit}'
}
FPR_A=$(gen_key anthropic)     # spielt "Anthropic"
FPR_B=$(gen_key fremd)         # fremder Schlüssel
FPR_C=$(gen_key ablaufend seconds=3)

# --- Repo-Inhalt (für alle Varianten gleich) -----------------------------------
mkdir -p "$T/base/main/binary-amd64"
cat > "$T/base/main/binary-amd64/Packages" <<'EOF'
Package: claude-desktop
Version: 1.5.0
Architecture: amd64
Filename: pool/main/c/claude-desktop/claude-desktop_1.5.0_amd64.deb
SHA256: 1111111111111111111111111111111111111111111111111111111111111111

Package: claude-desktop
Version: 1.10.0
Architecture: amd64
Filename: pool/main/c/claude-desktop/claude-desktop_1.10.0_amd64.deb
SHA256: 2222222222222222222222222222222222222222222222222222222222222222
EOF
pk_sha=$(sha256sum "$T/base/main/binary-amd64/Packages" | awk '{print $1}')
pk_size=$(stat -c%s "$T/base/main/binary-amd64/Packages")
printf 'Origin: Test\nSuite: stable\nSHA256:\n %s %s main/binary-amd64/Packages\n' \
	"$pk_sha" "$pk_size" > "$T/Release.base"

# Variante anlegen: name, Schlüssel in key.asc, dann Aufbau-Befehle
variant() { # name key-fprs...
	local d="$T/srv/$1"; shift
	mkdir -p "$d/dists/stable"
	cp -r "$T/base/main" "$d/dists/stable/"
	gpg --armor --export "$@" > "$d/key.asc"
	echo "$d/dists/stable"
}
clearsign() { # ziel signer-fprs...
	local out=$1; shift
	local args=()
	for k in "$@"; do args+=(-u "$k"); done
	gpg -q --batch --yes "${args[@]}" --clearsign -o "$out" "$T/Release.base"
}
detach() { # dir signer-fprs...
	local dir=$1; shift
	local args=()
	for k in "$@"; do args+=(-u "$k"); done
	cp "$T/Release.base" "$dir/Release"
	gpg -q --batch --yes "${args[@]}" --armor --detach-sign -o "$dir/Release.gpg" "$dir/Release"
}

d=$(variant inrelease-a "$FPR_A");          clearsign "$d/InRelease" "$FPR_A"
d=$(variant inrelease-a-plus-fremd "$FPR_A"); clearsign "$d/InRelease" "$FPR_A" "$FPR_B"
d=$(variant inrelease-nur-fremd "$FPR_A");   clearsign "$d/InRelease" "$FPR_B"
d=$(variant inrelease-fremd-im-keyfile "$FPR_A" "$FPR_B"); clearsign "$d/InRelease" "$FPR_B"
d=$(variant inrelease-manipuliert "$FPR_A"); clearsign "$d/InRelease" "$FPR_A"
sed -i 's/Origin: Test/Origin: Boese/' "$d/InRelease"
d=$(variant release-gpg-a "$FPR_A");         detach "$d" "$FPR_A"
d=$(variant release-gpg-manipuliert "$FPR_A"); detach "$d" "$FPR_A"
echo 'Extra: 1' >> "$d/Release"
d=$(variant inrelease-kaputt-release-gpg-ok "$FPR_A"); clearsign "$d/InRelease" "$FPR_B"; detach "$d" "$FPR_A"
d=$(variant packages-manipuliert "$FPR_A");  clearsign "$d/InRelease" "$FPR_A"
echo '' >> "$d/main/binary-amd64/Packages"
d=$(variant nichts-signiert "$FPR_A");       cp "$T/Release.base" "$d/Release"
d=$(variant abgelaufen "$FPR_C");            clearsign "$d/InRelease" "$FPR_C"

# Server
(cd "$T/srv" && exec python3 -m http.server "$PORT" --bind 127.0.0.1 >/dev/null 2>&1) &
SERVER_PID=$!
for _ in $(seq 50); do curl -fs "http://127.0.0.1:$PORT/" >/dev/null 2>&1 && break; sleep 0.1; done

check() { # variante fingerprint erwartung(ok|fehler) beschreibung
	local v=$1 fpr=$2 want=$3 desc=$4 script="$T/build-$1.sh" out rc=0
	sed -e "s|^REPO=.*|REPO='http://127.0.0.1:$PORT/$v'|" \
		-e "s|^KEY_URL=.*|KEY_URL='http://127.0.0.1:$PORT/$v/key.asc'|" \
		-e "s|^ANTHROPIC_FPR=.*|ANTHROPIC_FPR='$fpr'|" \
		"$SRC/build.sh" > "$script"
	out=$(env -u GNUPGHOME -u GITHUB_ACTIONS no_proxy=127.0.0.1 NO_PROXY=127.0.0.1 CHECK_ONLY=1 \
		bash "$script" "$T/out-$v" 2>&1) || rc=$?
	if [[ $want == ok && $rc -eq 0 && $(tail -n1 <<<"$out") == 1.10.0 ]]; then
		ok "$desc"
	elif [[ $want == fehler && $rc -ne 0 ]]; then
		ok "$desc"
	else
		bad "$desc (Exit $rc)"
		tail -n 15 <<<"$out" | while IFS= read -r l; do echo "      | $l"; done
	fi
}

sleep 4   # Schlüssel C ist jetzt abgelaufen

echo 'Signatur-Tests'
check inrelease-a                    "$FPR_A" ok     'InRelease, signiert von Anthropic -> angenommen'
check inrelease-a-plus-fremd         "$FPR_A" ok     'InRelease, Anthropic + unbekannter 2. Schlüssel -> angenommen'
check inrelease-nur-fremd            "$FPR_A" fehler 'InRelease nur von unbekanntem Schlüssel -> abgelehnt'
check inrelease-fremd-im-keyfile     "$FPR_A" fehler 'fremder Schlüssel in key.asc signiert -> abgelehnt'
check inrelease-manipuliert          "$FPR_A" fehler 'InRelease manipuliert -> abgelehnt'
check release-gpg-a                  "$FPR_A" ok     'Release + Release.gpg von Anthropic -> angenommen'
check release-gpg-manipuliert        "$FPR_A" fehler 'Release manipuliert (Release.gpg) -> abgelehnt'
check inrelease-kaputt-release-gpg-ok "$FPR_A" ok    'InRelease unbrauchbar, Release.gpg gültig -> angenommen'
check packages-manipuliert           "$FPR_A" fehler 'Paketliste passt nicht zum Index -> abgelehnt'
check nichts-signiert                "$FPR_A" fehler 'gar keine Signatur -> abgelehnt'
check abgelaufen                     "$FPR_C" fehler 'Schlüssel abgelaufen -> abgelehnt'
check inrelease-a                    "$FPR_B" fehler 'falscher Fingerprint erwartet -> abgelehnt'
check inrelease-a                    "$FPR_A" ok     'neueste Version gewählt (1.10.0 > 1.5.0)'

echo
echo "$pass bestanden, $fail fehlgeschlagen"
[[ $fail -eq 0 ]]
