#!/bin/bash
# Tahta Ayar · kilitsiz tahtada uzaktan ekran testi (2.30.0): imzalı istek, kodun inmesi, anahtar, oturum. Sahte kök + sahte yedek hat.
# İsteği panelin kodu atar (../digitalpano), paket tahta-kilit'ten üretilir (../tahta-kilit, npm ci yapılmış olmalı).
# Kullanım: sudo bash testler/uzak-ekran.sh <tahta-kilit-X.Y.Z.tar.gz>
# © 2026-2027 Mehmet Karadeniz
set -u
DEPO="$(cd "$(dirname "$0")/.." && pwd)"; PANO="${DIGITALPANO:-$DEPO/../digitalpano}"; KILIT="${TAHTA_KILIT:-$DEPO/../tahta-kilit}"; PAKET="${1:?paket gerekli}"
[ "$(id -u)" -eq 0 ] || { echo "root gerekir"; exit 1; }
KOK="$(mktemp -d)"; export TAHTA_TEST_KOK="$KOK"; id ogretmen >/dev/null 2>&1 || useradd -m ogretmen
GECTI=0; KALDI=0
dogrula() { if eval "$2"; then echo "  [GEÇTİ] $1"; GECTI=$((GECTI+1)); else echo "  [KALDI] $1"; KALDI=$((KALDI+1)); fi; }
mkdir -p "$KOK/fs"; cp "$PAKET" "$KOK/fs/iyi.paket"; PORT=$((20000 + RANDOM % 20000))
python3 - "$KOK/fs" "$PORT" <<'PY' & SUNUCU=$!
import http.server, os, sys
K = sys.argv[1]
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        y = os.path.join(K, os.path.basename(self.path)); open(K + "/okunan", "a").write(self.path + "\n")
        if not os.path.exists(y): self.send_response(404); self.end_headers(); return
        b = open(y, "rb").read(); self.send_response(200); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_POST(self):
        b = self.rfile.read(int(self.headers["Content-Length"])); open(os.path.join(K, "yanit-" + os.path.basename(self.path)), "wb").write(b); self.send_response(200); self.end_headers()
http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[2])), H).serve_forever()
PY
runuser -u ogretmen -- env DISPLAY=:77 DBUS_SESSION_BUS_ADDRESS=unix:path=/yok sleep 600 & OTURUM=$!
trap 'kill $SUNUCU 2>/dev/null; pkill -u ogretmen -x sleep; rm -rf "$KOK"' EXIT
export TAHTA_TEST_ZIL="http://127.0.0.1:$PORT/"; sleep 1
read -r GIZLI ACIK BASKA < <(cd "$PANO" && node --input-type=module -e "import { anahtarUret } from './src/tahta/imza.js'; const a = anahtarUret(); console.log(a.gizli, a.acik, anahtarUret().gizli)")
mkdir -p "$KOK/etc/tahta-ayar" "$KOK/usr/local/bin"; echo "{\"okul\":\"o\",\"tahta\":\"t-1\",\"anahtar\":\"$ACIK\"}" > "$KOK/etc/tahta-ayar/uzak.json"; cp "$DEPO/tahta-kurulum.sh" "$KOK/usr/local/bin/tahta-ayar"
SHA="$(sha256sum "$PAKET" | cut -d' ' -f1)"; BOY="$(stat -c %s "$PAKET")"
# $1: kip, $2: ek JSON (istek), $3: panelin gizlisi → yanıtın kendisi SON'a
iste() { local y; rm -f "$KOK"/fs/yanit-*
  (cd "$PANO" && KIP="$1" EK="${2:-}" K="${3:-$GIZLI}" S="$SHA" B="$BOY" Z="$KOK/fs/zil" P="$PORT" node --input-type=module -e "
import { writeFileSync } from 'node:fs'
import { betikUzakIstegi } from './src/tahta/betikUzak.js'
import { kutuyaKoy } from './src/tahta/ogretmen.js'
import { uzakOdaUret } from './src/tahta/uzak.js'
const e = process.env, ek = JSON.parse(e.EK || '{}')
if (ek.acik) { ek.kutu = kutuyaKoy({ anahtar: Buffer.alloc(32, 7).toString('base64'), oda: uzakOdaUret(), bilet: 'a'.repeat(86) }, ek.acik); delete ek.acik }
const paket = { enAz: '1.0.81', surum: '1.0.81', sha256: e.S, boyut: Number(e.B), adres: 'http://127.0.0.1:' + e.P + '/iyi.paket', ...(ek.paket || {}) }; delete ek.paket
writeFileSync(e.Z, betikUzakIstegi({ okul: 'o', tahta: 't-1', kip: e.KIP, paket, ...ek }, e.K).govde.slice(5))") || return
  bash "$KOK/usr/local/bin/tahta-ayar" --uzak-iste < "$KOK/fs/zil" > "$KOK/cikti" 2>&1; SON="$(cat "$KOK"/fs/yanit-* 2>/dev/null)"; }
al() { python3 -c 'import json,sys; print(json.loads(sys.argv[1] or "{}").get(sys.argv[2],""))' "$SON" "$1"; }

iste ekran; dogrula "kurulum deposu yoksa söyler" '[ "$(al uzak)" = depo-yok ]'
mkdir -p "$KOK/var/lib/tahta-kilit-depo/kaynak"; ln -s "$(realpath "$KILIT/node_modules/electron/dist")" "$KOK/var/lib/tahta-kilit-depo/electron"; echo '{"version":"1.0.60"}' > "$KOK/var/lib/tahta-kilit-depo/kaynak/package.json"
iste ekran '{}' "$BASKA"; dogrula "yanlış imza yanıt almaz" '[ -z "$SON" ] && grep -q "imza tutmadı" "$KOK/cikti"'
iste ekran '{"tahta":"t-2"}'; dogrula "başka tahtanın isteği yanıt almaz" '[ -z "$SON" ]'
iste ekran "{\"zaman\":$(( ($(date +%s) - 1200) * 1000 ))}"; dogrula "20 dakikalık istek reddedilir" '[ "$(al uzak)" = saat ]'
iste ekran '{"paket":{"sha256":"'"$(printf '0%.0s' {1..64})"'"}}'; dogrula "eski kodlu tahta hazırlanır" '[ "$(al uzak)" = hazirlaniyor ]'
iste ekran; dogrula "özeti tutmayan paket kurulmaz, nedeni bir kez bildirilir" '[ "$(al uzak)" = paket ] && [ ! -e "$KOK/var/lib/tahta-ayar-uzak/kod" ]'
iste ekran; [ "$(al uzak)" = hazirlaniyor ]; iste ekran; A="$(al acik)"
dogrula "paket iner, tahta anahtarını verir" '[ "$(al uzak)" = hazir ] && [ ${#A} = 44 ] && [ -f "$KOK/var/lib/tahta-ayar-uzak/kod/uzak/uzak.py" ]'
dogrula "gizli anahtar yalnız root'a açık, kod yazılamaz" '[ "$(stat -c %U:%a "$KOK/etc/tahta-ayar/uzak-kutu.json")" = root:600 ] && [ -z "$(find "$KOK/var/lib/tahta-ayar-uzak/kod" -perm /022 -not -type l | head -1)" ]'
N="$(grep -c paket "$KOK/fs/okunan")"; iste ekran; dogrula "anahtar değişmez, paket yeniden inmez" '[ "$(al acik)" = "$A" ] && [ "$(grep -c paket "$KOK/fs/okunan")" = "$N" ]'
bash "$KOK/usr/local/bin/tahta-ayar" --uzak-iste < "$KOK/fs/zil" > "$KOK/cikti"; dogrula "aynı istek ikinci kez alınmaz" 'grep -q "eski istek" "$KOK/cikti"'
iste ekran "{\"acik\":\"$(head -c 32 /dev/urandom | base64)\"}"; dogrula "başka anahtara kapatılmış kutu açılmaz" '[ "$(al uzak)" = anahtar ]'
iste ekran "{\"acik\":\"$A\"}"; O="$KOK/run/tahta-ayar/uzak-oturum.json"
dogrula "oturum: ogretmen, ekranı ve uzak.py; dosya yalnız root'a açık" '[ "$(al uzak)" = tamam ] && [ "$(stat -c %U:%a "$O")" = root:600 ] && python3 -c "import json,sys; o=json.load(open(sys.argv[1])); b=json.loads(o[\"basla\"]); assert o[\"kullanici\"]==\"ogretmen\" and o[\"ortam\"][\"DISPLAY\"]==\":77\" and b[\"kip\"]==\"ekran\" and b[\"t\"]==\"basla\" and b[\"arkaKok\"] is None" "$O"'
pkill -u ogretmen -x sleep; sleep 0.5; iste ekran "{\"acik\":\"$A\"}"; dogrula "oturum açık değilse söyler" '[ "$(al uzak)" = oturum-yok ]'
mkdir -p "$KOK/var/lib/tahta-ayar-uzak/arka/kok"; touch "$KOK/var/lib/tahta-ayar-uzak/arka/tamam"; rm -f "$O"; iste arka "{\"acik\":\"$A\"}"
dogrula "arka masaüstü oturum istemez: giriş ekranında ogretmen ile açılır (2.30.1)" '[ "$(al uzak)" = tamam ] && python3 -c "import json,sys; o=json.load(open(sys.argv[1])); assert o[\"kullanici\"]==\"ogretmen\" and \"DISPLAY\" not in o[\"ortam\"] and json.loads(o[\"basla\"])[\"arkaKok\"]" "$O"'
mkdir -p "$KOK/opt/tahta-kilit"; iste ekran; dogrula "kilit kuruluysa yanıt vermez" '[ -z "$SON" ]'; rm -rf "$KOK/opt"
echo; echo "Geçti: $GECTI, kaldı: $KALDI"; [ "$KALDI" -eq 0 ]
