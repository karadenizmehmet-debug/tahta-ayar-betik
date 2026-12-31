#!/bin/bash
# Tahta Ayar · kilitsiz okul: panel paketi çekme testi (2.5.0; tahta paketi 2.6.0). Sahte kök + sahte Firestore + sahte apt.
# İmzayı panelin kodu atar: digitalpano deposu yanında olmalı (DIGITALPANO=../digitalpano), node gerekir.
# Kullanım: sudo bash testler/uzak-cek.sh
# © 2026-2027 Mehmet Karadeniz
set -u
DEPO="$(cd "$(dirname "$0")/.." && pwd)"; BETIK="$DEPO/tahta-kurulum.sh"
PANO="${DIGITALPANO:-$DEPO/../digitalpano}"
[ "$(id -u)" -eq 0 ] || { echo "root gerekir: sudo bash $0"; exit 1; }
[ -f "$PANO/src/tahta/imza.js" ] || { echo "digitalpano bulunamadı: DIGITALPANO=... verin"; exit 1; }
KOK="$(mktemp -d)"; SUNUCU=""
trap '[ -n "$SUNUCU" ] && kill $SUNUCU 2>/dev/null; [ -n "${TUT:-}" ] || rm -rf "$KOK"' EXIT
export TAHTA_TEST_KOK="$KOK" TAHTA_TEST_BEKLE=0 TAHTA_TEST_YUZDE_ARA=0.1
GECTI=0; KALDI=0
dogrula() { if eval "$2"; then echo "  [GEÇTİ] $1"; GECTI=$((GECTI+1)); else echo "  [KALDI] $1"; KALDI=$((KALDI+1)); fi; }
alan() { python3 -c 'import json,sys
v=json.load(open(sys.argv[1]))
for k in sys.argv[2].split("."): v=v.get(k) if isinstance(v,dict) else None
print("" if v is None else (json.dumps(v,ensure_ascii=False) if isinstance(v,(list,dict,bool)) else v))' "$1" "$2"; }

# Sahte Firestore: GET betikPaket/<okul> -> $KOK/fs/paket.json, betikPaket/<okul>--<tahta> -> $KOK/fs/tahta-paket.json,
# PATCH betikDurum/<id> -> $KOK/fs/durum-<id>.json. $KOK/fs/eski-kural varsa tahtaPaket alanlı yazım 403 alır (eski kural).
mkdir -p "$KOK/fs"
cat > "$KOK/fs/sunucu.py" <<'PY'
import http.server, os, sys
K = sys.argv[1]
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        # Sahte yedek hat (2.7.0): /tahta-ayar/<okul>--<tahta>. zil dosyası varsa bir kez döner, yoksa yanıt gecikir (curl zaman aşımı).
        if "/tahta-ayar/" in self.path:
            z = os.path.join(K, "zil")
            if os.path.exists(z):
                b = open(z, "rb").read(); os.remove(z)
                open(os.path.join(K, "zil-yol"), "w").write(self.path)
                self.send_response(200); self.end_headers(); self.wfile.write(b); return
            import time; time.sleep(3); return
        kimlik = self.path.split("/betikPaket/")[-1].split("?")[0]
        y = os.path.join(K, "ad-paket.json" if kimlik.endswith("--ad") else "tahta-paket.json" if "--" in kimlik else "paket.json")
        if "/betikPaket/" not in self.path or not os.path.exists(y):
            self.send_response(404); self.end_headers(); return
        open(os.path.join(K, "okuma"), "a").write("1")
        b = open(y, "rb").read(); self.send_response(200); self.end_headers(); self.wfile.write(b)
    def do_POST(self):   # tahtanın wol yanıtı (2.9.0)
        b = self.rfile.read(int(self.headers["Content-Length"]))
        open(os.path.join(K, "yanit" + self.path.replace("/", "_")), "wb").write(b)
        self.send_response(200); self.end_headers()
    def do_PATCH(self):
        ad = self.path.split("/betikDurum/")[1].split("?")[0]
        b = self.rfile.read(int(self.headers["Content-Length"]))
        if os.path.exists(os.path.join(K, "eski-kural")) and b"tahtaPaket" in b:
            self.send_response(403); self.end_headers(); return
        open(os.path.join(K, "durum-" + ad + ".json"), "wb").write(b)
        self.send_response(200); self.end_headers(); self.wfile.write(b"{}")
http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[2])), H).serve_forever()
PY
PORT=$((20000 + RANDOM % 20000))
python3 "$KOK/fs/sunucu.py" "$KOK/fs" "$PORT" & SUNUCU=$!
export TAHTA_TEST_FIRESTORE="http://127.0.0.1:$PORT" TAHTA_TEST_ZIL="http://127.0.0.1:$PORT/" TAHTA_TEST_ZIL_SURE=1 TAHTA_TEST_ZIL_ARA=0
sleep 0.5

# Panel anahtarı ve paket üretici (panelin imzala + betikPaketYap fonksiyonları)
ANAHTAR_JSON="$(cd "$PANO" && node -e "import('./src/tahta/imza.js').then(m=>console.log(JSON.stringify(m.anahtarUret())))")"
ACIK="$(printf '%s' "$ANAHTAR_JSON" | python3 -c 'import json,sys; print(json.load(sys.stdin)["acik"])')"
GIZLI="$(printf '%s' "$ANAHTAR_JSON" | python3 -c 'import json,sys; print(json.load(sys.stdin)["gizli"])')"
paket() { # $1: govde JSON (okul/surum/adimlar/...), $2: betik dosyası (isteğe bağlı), $3: imzalayan gizli anahtar, $4: çıktı (paket.json)
  (cd "$PANO" && G="$1" D="${2:-}" K="${3:-$GIZLI}" node --input-type=module -e "
import { readFileSync } from 'node:fs'
import { betikPaketYap } from './src/tahta/betikOkul.js'
const g = JSON.parse(process.env.G), d = process.env.D ? readFileSync(process.env.D) : null
const p = await betikPaketYap({ ...g, dosya: d }, process.env.K)
process.stdout.write(JSON.stringify({ fields: Object.fromEntries(Object.entries(p).map(([k, v]) => [k, { stringValue: v }])) }))
") > "$KOK/fs/${4:-paket.json}"
}
SIMDI="$(sed -n 's/^SURUM="\(.*\)"$/\1/p' "$BETIK" | head -1)"
SONRAKI="$(echo "$SIMDI" | awk -F. '{print $1"."$2"."$3+1}')"; SONRAKI2="$(echo "$SIMDI" | awk -F. '{print $1"."$2"."$3+2}')"
oz() { python3 -c "import json,sys; print(json.load(open(sys.argv[1]))['fields'][sys.argv[2]].get('stringValue') or json.load(open(sys.argv[1]))['fields'][sys.argv[2]].get('integerValue'))" "$1" "$2"; }
SAHTE="$KOK/sahte-bin"; mkdir -p "$SAHTE"
printf '#!/bin/bash\ncase " $* " in *" -s "*) echo "Inst eta-ornek (1)";; *Status-Fd=9*) echo "dlstatus:1:100:x" >&9; echo "pmstatus:eta-ornek:amd64:50.0000:Kuruluyor" >&9; sleep 0.5; cat "$TAHTA_TEST_KOK/run/tahta-ayar/sistem-yuzde" > "$TAHTA_TEST_KOK/yuzde-ara" 2>/dev/null;; esac\nexit 0\n' > "$SAHTE/apt-get"
printf '#!/bin/bash\nexit 0\n' > "$SAHTE/dpkg"; chmod +x "$SAHTE"/*
export PATH="$SAHTE:$PATH"
KURULU="$KOK/usr/local/bin/tahta-ayar"

echo "== 1) Panelden indirilen betik: Aracı tahtaya kur uzak.json ve servisi yazar =="
mkdir -p "$KOK/usr/local/bin" "$KOK/etc/systemd/system"
cp "$BETIK" "$KOK/betik.sh"
python3 - "$KOK/betik.sh" "$ACIK" <<'PY'
import re, sys
y, a = sys.argv[1:]; s = open(y).read()
s = re.sub(r"^UZAK_OKUL=''$", "UZAK_OKUL='nimetullah'", s, flags=re.M); s = re.sub(r"^UZAK_ANAHTAR=''$", "UZAK_ANAHTAR='%s'" % a, s, flags=re.M)
open(y, "w").write(s)
PY
cp "$KOK/betik.sh" "$KURULU"; chmod 755 "$KURULU"
bash "$KURULU" --esitle >/dev/null
# oto adımını doğrudan çağırmak gerçek /usr/local/bin'e yazar; burada uzak.json'u aynı biçimde elle koyuyoruz
mkdir -p "$KOK/etc/tahta-ayar"; printf '{"okul":"nimetullah","anahtar":"%s","tahta":"tahta-6a-abc123"}' "$ACIK" > "$KOK/etc/tahta-ayar/uzak.json"
bash "$KURULU" --esitle >/dev/null
dogrula "servis yazıldı (Type=exec, açılışı bekletmez)" 'grep -q "^Type=exec" "$KOK/etc/systemd/system/tahta-ayar-cek.service"'
dogrula "zil dinleyici servisi yazıldı (2.7.0, Restart=always)" 'grep -q "^ExecStart=/bin/bash /usr/local/bin/tahta-ayar --dinle$" "$KOK/etc/systemd/system/tahta-ayar-dinle.service" && grep -q "^Restart=always" "$KOK/etc/systemd/system/tahta-ayar-dinle.service"'
dogrula "durumda uzak okul" '[ "$(bash "$KURULU" --durum | python3 -c "import json,sys; print(json.load(sys.stdin)[\"uzak\"][\"okul\"])")" = nimetullah ]'

echo "== 2) Paket yok: hiçbir şey yazılmaz =="
bash "$KURULU" --cek >/dev/null; RC=$?
dogrula "rc=0, durum yazılmadı" '[ "$RC" -eq 0 ] && ! ls "$KOK"/fs/durum-* >/dev/null 2>&1'

rm -f "$KOK/var/lib/tahta-kurulum/uzak-yeni"   # katılma ayrı sınanır (son bölüm)
echo "== 3) İmzalı paket: yer imleri + ayar + sistem güncellemesi bir kez =="
paket '{"okul":"nimetullah","surum":1,"adimlar":["chrome","firefox"],"yerImleri":[{"ad":"EBA","url":"https://www.eba.gov.tr"},{"ad":"MEBBİS Öğretmen","url":"https://mebbis.meb.gov.tr"}],"sistem":true}'
bash "$KURULU" --cek >/dev/null; RC=$?
D="$KOK/fs/durum-nimetullah--tahta-6a-abc123.json"
dogrula "rc=0" '[ "$RC" -eq 0 ]'
dogrula "durum panele yazıldı" '[ -f "$D" ]'
dogrula "sonuç tamam ya da uyarı" 'grep -qE "\"stringValue\": \"(tamam|uyari)\"" "$D"'
dogrula "paket 1, 1 sistem paketi" 'grep -q "\"paket\": {\"integerValue\": \"1\"}" "$D" && grep -q "\"paketSayisi\": {\"integerValue\": \"1\"}" "$D"'
dogrula "özet: yer imleri, ayarlar, sistem güncellemesi yapıldı" '[ "$(python3 -c "import json,sys; print(json.load(open(sys.argv[1]))[\"fields\"][\"ozet\"][\"stringValue\"])" "$D")" = "yer imleri · ayarlar · sistem güncellemesi" ]'
dogrula "sistem güncellemesinin yüzdesi yazılır, bitince 100 (2.18.0)" '[ "$(cat "$KOK/yuzde-ara")" = 70 ] && [ "$(cat "$KOK/run/tahta-ayar/sistem-yuzde")" = 100 ]'
dogrula "uzak-surum 1" '[ "$(cat "$KOK/var/lib/tahta-kurulum/uzak-surum")" = 1 ]'
cp "$D" "$KOK/d3.json"; rm -f "$D"
bash "$KURULU" --cek >/dev/null
dogrula "aynı paket ikinci açılışta uygulanmaz, yazılmaz" '[ ! -f "$D" ]'

echo "== 4) Başka anahtarla imzalı, başka okulun ya da değiştirilmiş paket uygulanmaz =="
BASKA="$(cd "$PANO" && node -e "import('./src/tahta/imza.js').then(m=>console.log(m.anahtarUret().gizli))")"
paket '{"okul":"nimetullah","surum":2,"adimlar":["chrome"],"sistem":false}' "" "$BASKA"
bash "$KURULU" --cek >/dev/null; RC=$?
dogrula "yanlış anahtar: rc=1, işaretlenmedi" '[ "$RC" -eq 1 ] && [ "$(cat "$KOK/var/lib/tahta-kurulum/uzak-surum")" = 1 ]'
paket '{"okul":"baska-okul","surum":3,"adimlar":["chrome"],"sistem":false}'
bash "$KURULU" --cek >/dev/null; RC=$?
dogrula "başka okul: rc=1" '[ "$RC" -eq 1 ] && [ "$(cat "$KOK/var/lib/tahta-kurulum/uzak-surum")" = 1 ]'
paket '{"okul":"nimetullah","surum":4,"adimlar":["chrome"],"sistem":false}'
python3 - "$KOK/fs/paket.json" <<'PY'
import json, sys
y = sys.argv[1]; d = json.load(open(y)); z = json.loads(d["fields"]["zarf"]["stringValue"])
z["govde"]["sistem"] = True; d["fields"]["zarf"]["stringValue"] = json.dumps(z); json.dump(d, open(y, "w"))
PY
bash "$KURULU" --cek >/dev/null; RC=$?
dogrula "değiştirilmiş paket: rc=1" '[ "$RC" -eq 1 ] && [ "$(cat "$KOK/var/lib/tahta-kurulum/uzak-surum")" = 1 ]'

echo "== 5) Yeni betik sürümü paketle gelir: kurulur, yer imleri ve uzak bölümü korunur =="
sed "s/^SURUM=\"$SIMDI\"$/SURUM=\"$SONRAKI\"/" "$BETIK" > "$KOK/yeni.sh"
paket '{"okul":"nimetullah","surum":5,"adimlar":[],"sistem":false}' "$KOK/yeni.sh"
bash "$KURULU" --cek >/dev/null; RC=$?
dogrula "rc=0, kurulu sürüm $SONRAKI" '[ "$RC" -eq 0 ] && [ "$(bash "$KURULU" --saglik | tail -1)" = "$SONRAKI" ]'
dogrula "yer imleri korundu" 'grep -q "EBA|https://www.eba.gov.tr" "$KURULU"'
dogrula "uzak bölümü korundu" 'grep -q "^UZAK_OKUL=.nimetullah.$" "$KURULU"'
sed "s/^SURUM=\"$SIMDI\"$/SURUM=\"$SONRAKI2\"/" "$BETIK" > "$KOK/yeni2.sh"
paket '{"okul":"nimetullah","surum":6,"adimlar":[],"sistem":false}' "$KOK/yeni2.sh"
python3 - "$KOK/fs/paket.json" <<'PY'
import base64, json, sys
y = sys.argv[1]; d = json.load(open(y)); b = bytearray(base64.b64decode(d["fields"]["dosya"]["stringValue"])); b[-2] ^= 1
d["fields"]["dosya"]["stringValue"] = base64.b64encode(bytes(b)).decode(); json.dump(d, open(y, "w"))
PY
bash "$KURULU" --cek >/dev/null; RC=$?
dogrula "bozuk dosya kurulmaz (özet), sürüm $SONRAKI kalır" '[ "$RC" -eq 1 ] && [ "$(bash "$KURULU" --saglik | tail -1)" = "$SONRAKI" ]'

echo "== 5b) Tahtaya özel paket (2.6.0): okul paketinden sonra, ayrı sürümle =="
D="$KOK/fs/durum-nimetullah--tahta-6a-abc123.json"; rm -f "$D"
paket '{"okul":"nimetullah","tahta":"tahta-6a-abc123","surum":1,"adimlar":["saat"],"yerImleri":[{"ad":"6A Sınıf","url":"https://ornek.meb.k12.tr/6a"}]}' "" "" tahta-paket.json
bash "$KURULU" --cek >/dev/null; RC=$?
dogrula "rc=0, durum yazıldı" '[ "$RC" -eq 0 ] && [ -f "$D" ]'
dogrula "tahtaPaket 1, okul paketi 6 (son işaretlenen)" '[ "$(oz "$D" tahtaPaket)" = 1 ] && [ "$(oz "$D" paket)" = 6 ]'
dogrula "özet tahta işini gösterir" 'oz "$D" ozet | grep -q "tahta: yer imleri" && oz "$D" ozet | grep -q "tahta: ayarlar"'
dogrula "uzak-tahta-surum 1, okul sürümü değişmedi" '[ "$(cat "$KOK/var/lib/tahta-kurulum/uzak-tahta-surum")" = 1 ] && [ "$(cat "$KOK/var/lib/tahta-kurulum/uzak-surum")" = 6 ]'
dogrula "--durum tahtaPaket 1" '[ "$(bash "$KURULU" --durum | python3 -c "import json,sys; print(json.load(sys.stdin)[\"uzak\"][\"tahtaPaket\"])")" = 1 ]'
rm -f "$D"; bash "$KURULU" --cek >/dev/null
dogrula "aynı tahta paketi yeniden uygulanmaz" '[ ! -f "$D" ]'
paket '{"okul":"nimetullah","tahta":"baska-tahta-1","surum":2,"adimlar":["saat"]}' "" "" tahta-paket.json
bash "$KURULU" --cek >/dev/null; RC=$?
dogrula "başka tahtanın paketi: rc=1, uygulanmaz" '[ "$RC" -eq 1 ] && [ ! -f "$D" ] && [ "$(cat "$KOK/var/lib/tahta-kurulum/uzak-tahta-surum")" = 1 ]'
paket '{"okul":"nimetullah","surum":3,"adimlar":["saat"]}' "" "" tahta-paket.json
bash "$KURULU" --cek >/dev/null; RC=$?
dogrula "okul paketi tahta yerine konamaz (tür betik-okul)" '[ "$RC" -eq 1 ] && [ "$(cat "$KOK/var/lib/tahta-kurulum/uzak-tahta-surum")" = 1 ]'
echo "== 5c) Okul + tahta paketi birlikte yeni; eski Firestore kuralı tahtaPaket'i reddederse alansız yazılır =="
paket '{"okul":"nimetullah","surum":7,"adimlar":["chrome"]}'
paket '{"okul":"nimetullah","tahta":"tahta-6a-abc123","surum":4,"adimlar":["saat"]}' "" "" tahta-paket.json
touch "$KOK/fs/eski-kural"
bash "$KURULU" --cek >/dev/null; RC=$?
dogrula "ikisi de uygulandı, durum yazıldı (tahtaPaket alanı yok)" '[ "$RC" -eq 0 ] && [ "$(oz "$D" paket)" = 7 ] && ! grep -q tahtaPaket "$D"'
dogrula "özette önce okul, sonra tahta işi" 'oz "$D" ozet | grep -q "· ayarlar · tahta: ayarlar$"'
rm -f "$KOK/fs/eski-kural" "$KOK/fs/tahta-paket.json"

echo "== 6) Kilit kurulunca servis kalkar, --cek çalışmaz =="
mkdir -p "$KOK/opt/tahta-kilit"
bash "$KURULU" --esitle >/dev/null
dogrula "servis silindi" '[ ! -f "$KOK/etc/systemd/system/tahta-ayar-cek.service" ] && [ ! -f "$KOK/etc/systemd/system/tahta-ayar-dinle.service" ]'
: > "$KOK/fs/okuma"; echo cek > "$KOK/fs/zil"
TAHTA_TEST_DINLE_TUR=3 bash "$KURULU" --dinle >/dev/null
dogrula "kilit varken zil dinlenmez" '[ -f "$KOK/fs/zil" ] && [ ! -s "$KOK/fs/okuma" ]'
rm -f "$KOK/fs/zil"
: > "$KOK/fs/okuma"
bash "$KURULU" --cek >/dev/null
dogrula "kilit varken Firestore okunmadı" '[ ! -s "$KOK/fs/okuma" ]'
rmdir "$KOK/opt/tahta-kilit"; bash "$KURULU" --esitle >/dev/null
dogrula "kilit kalkınca servis geri geldi" '[ -f "$KOK/etc/systemd/system/tahta-ayar-cek.service" ] && [ -f "$KOK/etc/systemd/system/tahta-ayar-dinle.service" ]'

echo "== 7) Zil (2.7.0): panel gönderince hemen uygulanır; 'açılışta' sistem güncellemesi ertelenir =="
D="$KOK/fs/durum-nimetullah--tahta-6a-abc123.json"; rm -f "$D"
BEK="$KOK/var/lib/tahta-kurulum/uzak-sistem-bekleyen"
: > "$KOK/fs/okuma"
TAHTA_TEST_DINLE_TUR=2 bash "$KURULU" --dinle >/dev/null
dogrula "zil yokken Firestore okunmaz" '[ ! -s "$KOK/fs/okuma" ] && [ ! -f "$D" ]'
paket '{"okul":"nimetullah","surum":8,"adimlar":["chrome"],"sistem":true,"sistemZaman":"acilista"}'
echo cek > "$KOK/fs/zil"
TAHTA_TEST_DINLE_TUR=1 bash "$KURULU" --dinle >/dev/null
dogrula "zil doğru kutudan alındı" 'grep -q "^/tahta-ayar/nimetullah--tahta-6a-abc123$" "$KOK/fs/zil-yol"'
dogrula "ekran bildirimi bitti durumunda (2.7.0)" 'grep -q "\"durum\": \"bitti\"" "$KOK/run/tahta-ayar/bildirim.json"'
dogrula "paket 8 hemen uygulandı" '[ -f "$D" ] && [ "$(oz "$D" paket)" = 8 ] && oz "$D" ozet | grep -q "ayarlar"'
dogrula "sistem güncellemesi açılışa bırakıldı" 'oz "$D" ozet | grep -q "sistem güncellemesi açılışta yapılacak" && [ "$(oz "$D" paketSayisi)" = -1 ] && [ -f "$BEK" ]'
dogrula "zil işareti tüketildi, sayaç 1" '[ ! -f "$KOK/run/tahta-ayar/zil" ] && grep -q " 1$" "$KOK/run/tahta-ayar/zil-sayac"'
rm -f "$D"; bash "$KURULU" --cek >/dev/null; RC=$?
dogrula "açılışta bekleyen sistem güncellemesi yapıldı" '[ "$RC" -eq 0 ] && [ "$(oz "$D" paketSayisi)" = 1 ] && [ ! -f "$BEK" ] && [ "$(oz "$D" paket)" = 8 ]'
rm -f "$D"; bash "$KURULU" --cek >/dev/null
dogrula "bir sonraki açılışta tekrar yapılmaz" '[ ! -f "$D" ]'
paket '{"okul":"nimetullah","surum":9,"adimlar":[],"sistem":true,"sistemZaman":"hemen"}'
echo cek > "$KOK/fs/zil"; TAHTA_TEST_DINLE_TUR=1 bash "$KURULU" --dinle >/dev/null
dogrula "'hemen' seçilince zil çalışmasında sistem güncellemesi yapılır" '[ "$(oz "$D" paket)" = 9 ] && [ "$(oz "$D" paketSayisi)" = 1 ] && [ ! -f "$BEK" ]'
rm -f "$D"; : > "$KOK/fs/okuma"
printf '%s 300\n' "$(date +%Y%m%d)" > "$KOK/run/tahta-ayar/zil-sayac"; : > "$KOK/run/tahta-ayar/zil"
bash "$KURULU" --cek >/dev/null
dogrula "günlük zil sınırı dolunca Firestore okunmaz" '[ ! -s "$KOK/fs/okuma" ]'
rm -f "$KOK/run/tahta-ayar/zil-sayac"

echo "== Takılma (2.8.3): simge için açılan tarayıcıdan arkada süreç kalsa da iş biter =="
# Sahte Chrome arkada, çıkışları açık tutan bir süreç bırakır (gerçek tahtada "Tahta güncelleniyor" 10 dk dönüyordu).
cat > "$SAHTE/google-chrome-stable" <<'E2'
#!/bin/bash
echo acildi >> "$TAHTA_TEST_KOK/chrome-acilis"
sleep 45 >/dev/null 2>&1 &
exit 0
E2
printf '#!/bin/bash\nwhile [ $# -gt 0 ] && [ "$1" != "--" ]; do shift; done; shift\nexec "$@"\n' > "$SAHTE/runuser"
chmod +x "$SAHTE/google-chrome-stable" "$SAHTE/runuser"
getent passwd ogretmen >/dev/null || { useradd -m ogretmen && OGRETMEN_ACILDI=1; }
rm -f "$D"; paket '{"okul":"nimetullah","surum":10,"adimlar":[],"yerImleri":[{"ad":"EBA","url":"https://www.eba.gov.tr"},{"ad":"Youtube","url":"https://www.youtube.com"}],"sistem":false}'
BAS=$(date +%s); bash "$KURULU" --cek >"$KOK/takilma.txt" 2>&1; SURE=$(( $(date +%s) - BAS ))
dogrula "yer imleri işi arkada kalan süreci beklemez ($SURE sn)" '[ "$SURE" -lt 30 ] && oz "$D" ozet | grep -q "^yer imleri"'
dogrula "yeni sitelerin simgesi için Chrome 2 kez açıldı" '[ "$(grep -c . "$KOK/chrome-acilis")" = 2 ]'
rm -f "$D"; paket '{"okul":"nimetullah","surum":11,"adimlar":[],"yerImleri":[{"ad":"EBA","url":"https://www.eba.gov.tr"},{"ad":"Youtube","url":"https://www.youtube.com"}],"sistem":false}'
bash "$KURULU" --cek >/dev/null 2>&1
dogrula "aynı liste yeniden gelince Chrome açılmaz" '[ "$(grep -c . "$KOK/chrome-acilis")" = 2 ] && [ "$(oz "$D" sonuc)" != hata ] && [ "$(oz "$D" paket)" = 11 ]'
printf '#!/bin/bash\necho x >> "%s/chrome-acilis"\nsleep 2\n' "$KOK" > "$SAHTE/google-chrome-stable"; chmod +x "$SAHTE/google-chrome-stable"
: > "$KOK/chrome-acilis"
UCSITE='[{"ad":"S1","url":"https://s1.example"},{"ad":"S2","url":"https://s2.example"},{"ad":"S3","url":"https://s3.example"}]'
TAHTA_TEST_SIMGE_SURE=1 bash "$BETIK" --yer-imleri="$UCSITE" >/dev/null 2>&1
dogrula "simge süresi dolunca kalan siteler açılmaz (2.8.6)" '[ "$(grep -c . "$KOK/chrome-acilis")" = 1 ]'
bash "$BETIK" --yer-imleri="$UCSITE" >/dev/null 2>&1
dogrula "kalan siteler sonraki işte alınır (2.8.6)" '[ "$(grep -c . "$KOK/chrome-acilis")" = 3 ]'
[ -n "${OGRETMEN_ACILDI:-}" ] && userdel -r ogretmen 2>/dev/null
rm -f "$SAHTE/google-chrome-stable" "$SAHTE/runuser"

echo "== 8) Tahta kimliği donanımdan (2.7.0): aynı okul + aynı donanım = aynı kimlik =="
# "Aracı tahtaya kur"daki uzak.json yazan parça betikten çıkarılıp sahte /sys ile çalıştırılır
sed -n "/<<'PY2'$/,/^PY2$/p" "$BETIK" | sed '1d;$d' > "$KOK/kimlik.py"
kimlik() { # $1: sahte kök, $2: okul, $3: uzak.json
  U_OKUL="$2" U_ANAHTAR="$ACIK" U_KOK="$1" python3 "$KOK/kimlik.py" "$3" >/dev/null && alan "$3" tahta; }
H="$KOK/hw"; mkdir -p "$H/sys/class/dmi/id" "$H/sys/class/net/enp1s0/device" "$H/sys/class/net/wlp2s0/device" "$H/sys/class/net/wlp2s0/wireless"
echo "4C4C4544-0042-3510-8057-B4C04F4B4E32" > "$H/sys/class/dmi/id/product_uuid"
echo "aa:bb:cc:dd:ee:01" > "$H/sys/class/net/enp1s0/address"; echo "aa:bb:cc:dd:ee:02" > "$H/sys/class/net/wlp2s0/address"
K1="$(kimlik "$H" nimetullah "$KOK/u1.json")"; K2="$(kimlik "$H" nimetullah "$KOK/u2.json")"
dogrula "anakart UUID: biçim t-<10 hex>, yeniden kurulumda aynı" '[[ "$K1" =~ ^t-[0-9a-f]{10}$ ]] && [ "$K1" = "$K2" ]'
dogrula "başka okulda başka kimlik" '[ "$(kimlik "$H" baska-okul "$KOK/u3.json")" != "$K1" ]'
echo "00000000-0000-0000-0000-000000000000" > "$H/sys/class/dmi/id/product_uuid"
M1="$(kimlik "$H" nimetullah "$KOK/u4.json")"; M2="$(kimlik "$H" nimetullah "$KOK/u5.json")"
dogrula "UUID boşsa kablolu ağ kartı MAC'i (kablosuz değil)" '[[ "$M1" =~ ^t-[0-9a-f]{10}$ ]] && [ "$M1" = "$M2" ] && [ "$M1" != "$K1" ]'
rm -rf "$H/sys"
R1="$(kimlik "$H" nimetullah "$KOK/u6.json")"
dogrula "donanım yoksa eski yol (ad + rastgele)" '[[ "$R1" =~ -[0-9a-f]{6}$ ]] && [[ ! "$R1" =~ ^t- ]]'
printf '{"okul":"nimetullah","anahtar":"%s","tahta":"eski-kimlik-123456"}' "$ACIK" > "$KOK/u7.json"
dogrula "aynı okulda var olan kimlik korunur" '[ "$(kimlik "$H" nimetullah "$KOK/u7.json")" = eski-kimlik-123456 ]'

echo "== 9) Okul değişimi ve 45 karakterlik okul kimliği (2.7.2) =="
UZUN=pano-karahuyuk-ali-akkanat-ortaokulu-ilkokulu
echo 7 > "$KOK/s1"; echo 3 > "$KOK/s2"
export U_SURUM="$KOK/s1" U_TAHTA_SURUM="$KOK/s2" U_BEKLEYEN="$KOK/s3"
kimlik "$H" nimetullah "$KOK/u7.json" >/dev/null
dogrula "aynı okulda paket sürümleri korunur" '[ -f "$KOK/s1" ] && [ -f "$KOK/s2" ]'
kimlik "$H" "$UZUN" "$KOK/u7.json" >/dev/null
dogrula "okul değişince eski paket sürümleri silinir" '[ ! -f "$KOK/s1" ] && [ ! -f "$KOK/s2" ]'
unset U_SURUM U_TAHTA_SURUM U_BEKLEYEN
printf '{"okul":"%s","anahtar":"%s","tahta":"t-0123456789"}' "$UZUN" "$ACIK" > "$KOK/etc/tahta-ayar/uzak.json"
rm -f "$KOK/var/lib/tahta-kurulum/uzak-surum" "$KOK/var/lib/tahta-kurulum/uzak-tahta-surum" "$KOK/fs/tahta-paket.json"
paket "{\"okul\":\"$UZUN\",\"surum\":1,\"adimlar\":[\"saat\"]}"
mkdir -p "$KOK/run/tahta-ayar"; : > "$KOK/run/tahta-ayar/zil"; bash "$KURULU" --cek >/dev/null
dogrula "uzun okul kimliğiyle paket uygulanır, sonuç yazılır" '[ "$(oz "$KOK/fs/durum-$UZUN--t-0123456789.json" paket)" = 1 ]'
echo cek > "$KOK/fs/zil"; TAHTA_TEST_DINLE_TUR=1 bash "$KURULU" --dinle >/dev/null
dogrula "dinleyici uzun kimlikle doğru adresi bekler" 'grep -q "/tahta-ayar/$UZUN--t-0123456789" "$KOK/fs/zil-yol"'

echo "== 10) Tahtanın paneldeki adı (2.8.0): ayrı imzalı belge =="
adpaket() { # $1: govde JSON, $2: gizli anahtar
  (cd "$PANO" && G="$1" K="${2:-$GIZLI}" node --input-type=module -e "
import { betikAdPaketi } from './src/tahta/betikOkul.js'
process.stdout.write(JSON.stringify({ fields: { zarf: { stringValue: betikAdPaketi(JSON.parse(process.env.G), process.env.K).zarf } } }))
") > "$KOK/fs/ad-paket.json"
}
AD_D="$KOK/var/lib/tahta-kurulum/panel-ad.json"; D="$KOK/fs/durum-$UZUN--t-0123456789.json"; rm -f "$D" "$KOK/run/tahta-ayar/bildirim.json"
adpaket "{\"okul\":\"$UZUN\",\"tahta\":\"t-0123456789\",\"ad\":\"7-B Şube\",\"zaman\":100}"
bash "$KURULU" --cek >/dev/null; RC=$?
dogrula "ad yazıldı, herkes okur" '[ "$RC" -eq 0 ] && [ "$(alan "$AD_D" ad)" = "7-B Şube" ] && [ "$(stat -c %a "$AD_D")" = 644 ]'
dogrula "ad için panele sonuç yazılmaz, bildirim çıkmaz" '[ ! -f "$D" ] && [ ! -f "$KOK/run/tahta-ayar/bildirim.json" ]'
adpaket "{\"okul\":\"$UZUN\",\"tahta\":\"t-0123456789\",\"ad\":\"8-A\",\"zaman\":200}"
bash "$KURULU" --cek >/dev/null
dogrula "yeni ad alınır" '[ "$(alan "$AD_D" ad)" = "8-A" ]'
adpaket "{\"okul\":\"$UZUN\",\"tahta\":\"t-0123456789\",\"ad\":\"ESKİ\",\"zaman\":150}"; bash "$KURULU" --cek >/dev/null
adpaket "{\"okul\":\"$UZUN\",\"tahta\":\"t-baska\",\"ad\":\"BAŞKA\",\"zaman\":300}"; bash "$KURULU" --cek >/dev/null
adpaket "{\"okul\":\"$UZUN\",\"tahta\":\"t-0123456789\",\"ad\":\"SAHTE\",\"zaman\":300}" "$BASKA"; bash "$KURULU" --cek >/dev/null
dogrula "eski tarihli, başka tahtanın ve yanlış imzalı ad alınmaz" '[ "$(alan "$AD_D" ad)" = "8-A" ]'

echo "== 11) Uzaktan başlatma (2.9.0): imzalı wol zili, yanıt kutusu, uyandırma paketi =="
rm -f "$KOK/fs/zil"
AGD="$KOK/sys/class/net/enp3s0f0"; mkdir -p "$AGD/device" "$KOK/sys/class/net/wlan0/device" "$KOK/sys/class/net/wlan0/wireless"
echo 1 > "$AGD/type"; echo 1 > "$AGD/carrier"; echo 00:09:df:91:4a:40 > "$AGD/address"
echo 1 > "$KOK/sys/class/net/wlan0/type"; echo 1 > "$KOK/sys/class/net/wlan0/carrier"; echo 00:11:22:33:44:54 > "$KOK/sys/class/net/wlan0/address"
printf '#!/bin/bash\necho "2: enp3s0f0    inet 10.42.46.244/26 brd 10.42.46.255 scope global enp3s0f0"\n' > "$SAHTE/ip"
cat > "$SAHTE/nmcli" <<E3
#!/bin/bash
echo "\$*" >> "$KOK/nmcli-cagri"
case "\$*" in *CON-UUID*) echo 11111111-2222-3333-4444-555555555555 ;; *modify*) echo magic > "$KOK/nm-wol" ;; *) cat "$KOK/nm-wol" 2>/dev/null || echo default ;; esac
E3
chmod +x "$SAHTE/ip" "$SAHTE/nmcli"
wolzil() { # $1: istek JSON, $2: gizli anahtar -> $KOK/fs/zil; yanıt kutusunun adını yazar
  (cd "$PANO" && G="$1" K="${2:-$GIZLI}" Z="$KOK/fs/zil" node --input-type=module -e "
import { writeFileSync } from 'node:fs'
import { wolIstegi } from './src/tahta/betikOkul.js'
const r = wolIstegi(JSON.parse(process.env.G), process.env.K)
writeFileSync(process.env.Z, r.govde); process.stdout.write(r.yanit)
")
}
dinle() { TAHTA_TEST_DINLE_TUR=1 bash "$KURULU" --dinle > "$KOK/dinle-cikti"; }
T0=1800000000000; KIM="\"okul\":\"$UZUN\",\"tahta\":\"t-0123456789\""
TAHTA_TEST_DINLE_TUR=2 bash "$KURULU" --dinle >/dev/null
dogrula "kart açılışta ayarlanır, NetworkManager'a bir kez yazılır" '[ "$(grep -c modify "$KOK/nmcli-cagri")" = 1 ] && grep -q "802-3-ethernet.wake-on-lan magic" "$KOK/nmcli-cagri"'
: > "$KOK/fs/okuma"
Y="$(wolzil "{$KIM,\"zaman\":$T0}")"; dinle
dogrula "bilgi isteği: MAC, ağ ve sonuç yanıt kutusuna yazılır" '[ "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" mac)" = 00:09:df:91:4a:40 ] && [ "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" ip)" = 10.42.46.244/26 ] && [ "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" wol)" = acik ] && [ ! -f "$KOK/wol-giden" ]'
dogrula "yanıtta iş durumu: sürmüyor, son uygulanan paket (2.18.0)" '[ "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" is.suruyor)" = false ] && [ "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" is.paket)" = "$(alan "$KOK/var/lib/tahta-kurulum/son-cek.json" paket)" ]'
Y="$(wolzil "{$KIM,\"zaman\":$((T0+1000)),\"macler\":[\"00:09:df:91:4a:41\",\"00:09:df:91:4a:42\"]}")"; cp "$KOK/fs/zil" "$KOK/eski-zil"; dinle
dogrula "uyandırma paketi yayın adresine gider (2 tahta × 3)" '[ "$(grep -c "^10.42.46.255 ffffffffffff0009df914a4[12]" "$KOK/wol-giden")" = 6 ] && [ "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" sayi)" = 2 ]'
dogrula "Firestore okunmadı" '[ ! -s "$KOK/fs/okuma" ]'
cp "$KOK/eski-zil" "$KOK/fs/zil"; dinle
dogrula "aynı istek ikinci kez alınmaz" '[ "$(grep -c . "$KOK/wol-giden")" = 6 ] && grep -q "eski istek" "$KOK/dinle-cikti"'
M1='"macler":["00:09:df:91:4a:43"]'
wolzil "{$KIM,\"zaman\":$((T0-700000)),$M1}" >/dev/null; dinle
dogrula "çok eski tarihli istek alınmaz" 'grep -q "eski istek" "$KOK/dinle-cikti"'
wolzil "{$KIM,\"zaman\":$((T0+2000)),$M1}" "$BASKA" >/dev/null; dinle
dogrula "yanlış imzalı istek alınmaz" 'grep -q "imza tutmadı" "$KOK/dinle-cikti"'
wolzil "{\"okul\":\"$UZUN\",\"tahta\":\"t-baska\",\"zaman\":$((T0+3000)),$M1}" >/dev/null; dinle
dogrula "başka tahtanın isteği alınmaz" 'grep -q "bu tahta için değil" "$KOK/dinle-cikti"'
printf 'wol {bozuk' > "$KOK/fs/zil"; dinle
dogrula "bozuk zil dinleyiciyi düşürmez, paket çıkmaz" '[ $? -eq 0 ] && [ "$(grep -c . "$KOK/wol-giden")" = 6 ]'


echo "== Panelden kapatma / yeniden başlatma (2.10.0) =="
guczil() { # $1: istek JSON, $2: gizli anahtar -> $KOK/fs/zil; yanıt kutusunun adını yazar
  (cd "$PANO" && G="$1" K="${2:-$GIZLI}" Z="$KOK/fs/zil" node --input-type=module -e "
import { writeFileSync } from 'node:fs'
import { gucIstegi } from './src/tahta/betikOkul.js'
const r = gucIstegi(JSON.parse(process.env.G), process.env.K)
writeFileSync(process.env.Z, r.govde); process.stdout.write(r.yanit)
")
}
gsonuc() { alan "$KOK/fs/yanit_tahta-ayar-yanit_$1" guc; }
rm -f "$KOK/var/lib/tahta-kurulum/wol-gorulen.json" "$KOK/guc-giden"
Y="$(guczil "{$KIM,\"islem\":\"kapat\"}")"; cp "$KOK/fs/zil" "$KOK/eski-zil"; dinle
dogrula "imzalı kapatma isteği alınır, yanıt yazılır" '[ "$(gsonuc "$Y")" = tamam ] && [ "$(cat "$KOK/guc-giden")" = kapat ]'
cp "$KOK/eski-zil" "$KOK/fs/zil"; dinle
dogrula "aynı istek ikinci kez kapatmaz" '[ "$(grep -c . "$KOK/guc-giden")" = 1 ]'
Y="$(guczil "{$KIM,\"islem\":\"yeniden-baslat\"}")"; dinle
dogrula "yeniden başlatma isteği alınır" '[ "$(gsonuc "$Y")" = tamam ] && [ "$(tail -1 "$KOK/guc-giden")" = yeniden-baslat ]'
touch "$KOK/is-suruyor"; Y="$(guczil "{$KIM,\"islem\":\"kapat\"}")"; dinle
dogrula "güncelleme sürerken reddedilir" '[ "$(gsonuc "$Y")" = mesgul ] && [ "$(grep -c . "$KOK/guc-giden")" = 2 ]'
TAHTA_TEST_GUC_SURE=0 bash "$KURULU" --guc=kapat >/dev/null
dogrula "geri sayımda güncelleme başlarsa kapanmaz" '[ $? -ne 0 ] || [ ! -f "$KOK/guc-komut" ]'
rm -f "$KOK/is-suruyor"
guczil "{$KIM,\"islem\":\"kapat\"}" "$BASKA" >/dev/null; dinle
dogrula "yanlış imzalı kapatma alınmaz" 'grep -q "imza tutmadı" "$KOK/dinle-cikti" && [ "$(grep -c . "$KOK/guc-giden")" = 2 ]'
rm -f "$KOK/var/lib/tahta-kurulum/wol-gorulen.json"
Y="$(guczil "{$KIM,\"islem\":\"kapat\",\"zaman\":$(( ($(date +%s) - 3600) * 1000 ))}")"; dinle
dogrula "bir saat önceki istek kapatmaz" '[ "$(gsonuc "$Y")" = saat ] && [ "$(grep -c . "$KOK/guc-giden")" = 2 ]'
TAHTA_TEST_GUC_SURE=0 bash "$KURULU" --guc=kapat >/dev/null; TAHTA_TEST_GUC_SURE=0 bash "$KURULU" --guc=yeniden-baslat >/dev/null
dogrula "süre dolunca doğru komut çalışır" '[ "$(tr "\n" " " < "$KOK/guc-komut")" = "poweroff reboot " ]'

echo "== Panelden mesaj (2.18.0) =="
rm -f "$KOK/var/lib/tahta-kurulum/wol-gorulen.json"
mesajzil() { (cd "$PANO" && G="$1" K="${2:-$GIZLI}" Z="$KOK/fs/zil" node --input-type=module -e "
import { writeFileSync } from 'node:fs'
import { mesajIstegi } from './src/tahta/betikOkul.js'
const r = mesajIstegi(JSON.parse(process.env.G), process.env.K); writeFileSync(process.env.Z, r.govde); process.stdout.write(r.yanit)"); }
Y="$(mesajzil "{$KIM,\"metin\":\"Çocuklar \\\"bahçeye\\\" \$HOME 👋\\nşimdi\"}")"; dinle
dogrula "imzalı mesaj ekrana gider, panel sonucu alır" '[ "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" mesaj)" = tamam ] && [ "$(alan "$KOK/run/tahta-ayar/mesaj.json" metin)" = "$(printf "Çocuklar \"bahçeye\" \$HOME 👋\nşimdi")" ]'
rm -f "$KOK/run/tahta-ayar/mesaj.json"; mesajzil "{$KIM,\"metin\":\"sahte\"}" "$BASKA" >/dev/null; dinle
dogrula "yanlış imzalı mesaj gösterilmez" '[ ! -f "$KOK/run/tahta-ayar/mesaj.json" ]'
Y="$(mesajzil "{$KIM,\"metin\":\"eski\",\"zaman\":$(( ($(date +%s) - 1200) * 1000 ))}")"; rm -f "$KOK/var/lib/tahta-kurulum/wol-gorulen.json"; dinle
dogrula "20 dakika önceki mesaj gösterilmez" '[ "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" mesaj)" = saat ] && [ ! -f "$KOK/run/tahta-ayar/mesaj.json" ]'

echo "== Yarıda kalan iş (2.23.0) =="
YA="$KOK/var/lib/tahta-kurulum/uzak-yarim.json"; YS="$KOK/var/lib/tahta-kurulum/uzak-surum"; YE="$(cat "$YS" 2>/dev/null)"
paket "{\"okul\":\"$UZUN\",\"surum\":5000,\"adimlar\":[\"chrome\"]}"; echo 5000 > "$YS"; echo '{"betik-okul":{"surum":5000,"deneme":1}}' > "$YA"; YD="$KOK/fs/durum-$UZUN--t-0123456789.json"; rm -f "$YD"
bash "$KURULU" --cek >/dev/null
dogrula "yarıda kalan paket açılışta bir kez daha denenir, sonuç bildirilir" '[ "$(oz "$YD" paket)" = 5000 ] && [ "$(oz "$YD" sonuc)" != hata ] && [ ! -f "$YA" ]'
rm -f "$YD"; bash "$KURULU" --cek >/dev/null
dogrula "biten paket bir daha çalışmaz" '[ ! -f "$YD" ]'
echo '{"betik-okul":{"surum":5000,"deneme":2}}' > "$YA"; bash "$KURULU" --cek >/dev/null
dogrula "iki kez yarıda kalan bırakılır, hata bildirilir" '[ "$(oz "$YD" sonuc)" = hata ] && oz "$YD" ozet | grep -q "iki kez yarıda" && [ ! -f "$YA" ]'
rm -f "$YD" "$KOK/fs/paket.json"; [ -n "$YE" ] && echo "$YE" > "$YS"

echo "== Seçmeli geri alma paketi (2.20.0) =="
TD="$KOK/fs/durum-$UZUN--t-0123456789.json"; echo '{}' > "$KOK/var/lib/tahta-kurulum/masaustu-duzeni.json"
paket "{$KIM,\"surum\":900,\"sifirla\":[\"duzen\"]}" "" "$GIZLI" tahta-paket.json; bash "$KURULU" --cek >/dev/null
dogrula "yalnız seçilen geri alınır, sonuç panele yazılır" '[ ! -e "$KOK/var/lib/tahta-kurulum/masaustu-duzeni.json" ] && oz "$TD" ozet | grep -q "masaüstü düzeni geri alındı" && [ -f "$KOK/etc/tahta-ayar/uzak.json" ]'
rm -f "$KOK/fs/tahta-paket.json"

echo "== Panelden karart, uyandır, durum (2.19.0) =="
rm -f "$KOK/var/lib/tahta-kurulum/wol-gorulen.json"
istekzil() { (cd "$PANO" && G="$1" K="${2:-$GIZLI}" Z="$KOK/fs/zil" node --input-type=module -e "
import { writeFileSync } from 'node:fs'
import { istekYap } from './src/tahta/betikOkul.js'
const r = istekYap(JSON.parse(process.env.G), process.env.K); writeFileSync(process.env.Z, r.govde); process.stdout.write(r.yanit)"); }
Y="$(istekzil "{$KIM,\"is\":\"karart\"}")"; dinle; istekzil "{$KIM,\"is\":\"uyandir\"}" >/dev/null; dinle
dogrula "ekran karartılır ve uyandırılır" '[ "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" istek)" = tamam ] && [ "$(tr "\n" " " < "$KOK/ekran-giden")" = "karart uyandir " ]'
istekzil "{$KIM,\"is\":\"karart\"}" "$BASKA" >/dev/null; dinle
dogrula "yanlış imzalı istek uygulanmaz" '[ "$(grep -c . "$KOK/ekran-giden")" = 2 ]'
Y="$(istekzil "{$KIM,\"is\":\"durum\"}")"; dinle
dogrula "durum: sürüm ve ayarlar döner, okul bilgisi dönmez" '[ "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" durum.surum)" = "$(sed -n "s/^SURUM=\"\(.*\)\"$/\1/p" "$KURULU" | head -1)" ] && [ -n "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" durum.ayarlar)" ] && [ -z "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" durum.uzak)" ]'
touch "$KOK/ekran-karanlik"; Y="$(wolzil "{$KIM,\"zaman\":$(date +%s)000}")"; dinle; rm -f "$KOK/ekran-karanlik"
dogrula "ekranın karartılmış olduğu panele bildirilir (2.23.0)" '[ "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" is.karanlik)" = true ]'
Y="$(istekzil "{$KIM,\"is\":\"saglik\"}")"; dinle
dogrula "sağlık: ölçüm panele döner (2.21.0)" '[ "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" istek)" = tamam ] && [ "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" durum.cekirdek)" -ge 1 ] && [ -n "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" durum.prog)" ]'
mkdir -p "$KOK/home/ogretmen/Masaüstü" "$KOK/var/log/tahta-saglik"; bash "$KURULU" --servis-esitle >/dev/null 2>&1; bash "$KURULU" --esitle >/dev/null 2>&1; bash "$KURULU" --cek >/dev/null 2>&1
dogrula "\"Tahta takıldı\" simgesi masaüstüne konur, çalıştırılabilir (2.25.0)" '[ -x "$KOK/home/ogretmen/Masaüstü/tahta-takildi.desktop" ] && grep -q "^Exec=/usr/bin/python3 /usr/local/lib/tahta-ayar/tahta-takildi$" "$KOK/home/ogretmen/Masaüstü/tahta-takildi.desktop" && python3 -m py_compile "$KOK/usr/local/lib/tahta-ayar/tahta-takildi"'
echo "{\"z\":$(date +%s),\"bekleyen\":12}" > "$KOK/var/log/tahta-saglik/pardus.json"; echo "{\"z\":$(date +%s),\"cpu\":40,\"bellek\":95}" > "$KOK/var/log/tahta-saglik/bildirim.json"; echo "{\"l\":[5,$(date +%s)]}" > "$KOK/var/log/tahta-saglik/ani.json"; Y="$(wolzil "{$KIM,\"zaman\":$(date +%s)000}")"; dinle
dogrula "bekleyen Pardus sayısı panele bildirilir (2.25.0)" '[ "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" is.pardus)" = 12 ]'
dogrula "Tahta takıldı bildirimi panele gider (2.26.0)" '[ "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" is.takildi.bellek)" = 95 ]'
dogrula "düzgün kapanmama zamanları panele gider, eskisi gitmez (2.27.0)" '[ "$(python3 -c "import json,sys;print(len(json.load(open(sys.argv[1]))[\"is\"][\"ani\"]))" "$KOK/fs/yanit_tahta-ayar-yanit_$Y")" = 1 ]'
dogrula "sağlık servisi ve aracı kurulu" '[ -x "$KOK/usr/local/lib/tahta-ayar/tahta-saglik" ] && [ -f "$KOK/etc/systemd/system/tahta-ayar-saglik.service" ]'

echo "== Panelden kilit kurma (2.11.0) =="
DEPO="$KOK/var/lib/tahta-kilit-depo"; rm -rf "$DEPO"; rm -f "$KOK/var/lib/tahta-kurulum/wol-gorulen.json"
N0="$(grep -c . "$KOK/guc-giden")"
Y="$(guczil "{$KIM,\"islem\":\"kilit-kur\"}")"; dinle
dogrula "tahtada paket yoksa kurulmaz" '[ "$(gsonuc "$Y")" = depo-yok ] && [ "$(grep -c . "$KOK/guc-giden")" = "$N0" ]'
mkdir -p "$DEPO/kaynak" "$DEPO/electron"; echo '{"version":"1.0.52"}' > "$DEPO/kaynak/package.json"; echo x > "$DEPO/electron/electron"
cat > "$DEPO/kur.sh" <<'KS'
echo "$*" > "$TAHTA_KILIT_KOK/kur-arg"; [ -f "$TAHTA_KILIT_KOK/kur-bozuk" ] && { mkdir -p "$TAHTA_KILIT_KOK/opt/tahta-kilit"; exit 1; }
mkdir -p "$TAHTA_KILIT_KOK/opt/tahta-kilit"
KS
echo 'rm -rf "$TAHTA_KILIT_KOK/opt/tahta-kilit"; echo bozdu > "$TAHTA_KILIT_KOK/etc/tahta-ayar/uzak.json"' > "$DEPO/kaldir.sh"
Y="$(wolzil "{$KIM,\"zaman\":$(date +%s)000}")"; dinle
dogrula "bilgi yanıtında bekleyen paketin sürümü var" '[ "$(alan "$KOK/fs/yanit_tahta-ayar-yanit_$Y" depo)" = 1.0.52 ]'
Y="$(guczil "{$KIM,\"islem\":\"kilit-kur\"}")"; dinle
dogrula "paket varsa kabul edilir" '[ "$(gsonuc "$Y")" = tamam ] && [ "$(tail -1 "$KOK/guc-giden")" = kilit-kur ]'
UZ="$(cat "$KOK/etc/tahta-ayar/uzak.json")"; touch "$KOK/kur-bozuk"
TAHTA_TEST_GUC_SURE=0 bash "$KURULU" --guc=kilit-kur >/dev/null; RC=$?
dogrula "kurulum yarıda kalırsa geri alınır, kimlik ve servisler durur" '[ $RC -eq 1 ] && [ ! -d "$KOK/opt/tahta-kilit" ] && [ "$(cat "$KOK/etc/tahta-ayar/uzak.json")" = "$UZ" ] && [ -f "$KOK/etc/systemd/system/tahta-ayar-dinle.service" ]'
rm -f "$KOK/kur-bozuk"
TAHTA_TEST_GUC_SURE=0 bash "$KURULU" --guc=kilit-kur >/dev/null; RC=$?
dogrula "kilit okulla başlayan kimlikle kurulur, betik dinleyicisi kapanır" '[ $RC -eq 0 ] && grep -q -- "--okul $UZUN .*--tahta-id $UZUN-t-0123456789" "$KOK/kur-arg" && [ ! -f "$KOK/etc/systemd/system/tahta-ayar-dinle.service" ]'
rm -rf "$KOK/opt/tahta-kilit"; bash "$KURULU" --esitle >/dev/null; rm -f "$KOK/var/lib/tahta-kurulum/uzak-yeni"

echo "== Yeni katılan tahta (2.9.1): hemen listeye girer, eski paketin sistem güncellemesi atlanır =="
D="$KOK/fs/durum-nimetullah--tahta-6a-abc123.json"; YENI="$KOK/var/lib/tahta-kurulum/uzak-yeni"; US="$KOK/var/lib/tahta-kurulum/uzak-surum"
printf '{"okul":"nimetullah","anahtar":"%s","tahta":"tahta-6a-abc123"}' "$ACIK" > "$KOK/etc/tahta-ayar/uzak.json"
rm -f "$KOK/fs/tahta-paket.json" "$KOK/fs/ad-paket.json" "$KOK/fs/eski-kural" "$KOK/run/tahta-ayar/zil" "$D" "$US"
mkdir -p "$KOK/opt/tahta-kilit"; bash "$KURULU" --esitle >/dev/null
dogrula "kilit kuruluyken işaret yok" '[ ! -f "$YENI" ]'
echo x > "$BEK"; rm -rf "$KOK/opt/tahta-kilit"; TAHTA_DUZENSIZ=1 bash "$KURULU" --esitle >/dev/null
dogrula "düzensiz kurulum işarete yazılır (2.17.0)" '[ "$(cat "$YENI")" = duzensiz ]'
mkdir -p "$KOK/opt/tahta-kilit"; bash "$KURULU" --esitle >/dev/null; rm -rf "$KOK/opt/tahta-kilit"; bash "$KURULU" --esitle >/dev/null
dogrula "kilit kaldırılınca işaret konur, eski bekleyen güncelleme silinir" '[ -f "$YENI" ] && [ ! -s "$YENI" ] && [ ! -f "$BEK" ]'
ESKI_Z=$(( ($(date +%s) - 86400) * 1000 )); YENI_Z=$(( ($(date +%s) + 60) * 1000 ))
paket "{\"okul\":\"nimetullah\",\"surum\":50,\"adimlar\":[],\"sistem\":true,\"zaman\":$ESKI_Z}"
bash "$KURULU" --cek > "$KOK/cek-cikti"
dogrula "yalnız eski sistem güncellemesi: tahta listede, güncelleme yapılmadı" '[ "$(oz "$D" ozet)" = "tahta panele katıldı" ] && [ "$(oz "$D" paket)" = 50 ] && grep -q "Paketin ayarları atlandı" "$KOK/cek-cikti" && [ "$(cat "$US")" = 50 ] && [ ! -f "$YENI" ]'
bash "$KURULU" --cek > "$KOK/cek-cikti"
dogrula "sonraki açılışta yeniden uygulanmaz" 'grep -q "zaten uygulandı" "$KOK/cek-cikti"'
: > "$YENI"; paket "{\"okul\":\"nimetullah\",\"surum\":51,\"adimlar\":[\"chrome\"],\"sistem\":true,\"zaman\":$ESKI_Z}"
bash "$KURULU" --cek >/dev/null
dogrula "eski paketin ayarları ve güncellemesi atlanır (2.17.0)" '[ "$(oz "$D" ozet)" = "tahta panele katıldı" ] && [ "$(oz "$D" paketSayisi)" = -1 ]'
: > "$YENI"; paket "{\"okul\":\"nimetullah\",\"surum\":52,\"adimlar\":[],\"sistem\":true,\"zaman\":$YENI_Z}"
bash "$KURULU" --cek >/dev/null
dogrula "katıldıktan sonra gönderilen güncelleme yapılır" '[ "$(oz "$D" ozet)" = "sistem güncellemesi" ] && [ "$(oz "$D" paketSayisi)" = 1 ]'
IM='[{"ad":"Eski Site","url":"https://www.eskisite.com"}]'
: > "$YENI"; rm -f "$D"; paket "{\"okul\":\"nimetullah\",\"surum\":53,\"adimlar\":[],\"yerImleri\":$IM,\"sistem\":false,\"zaman\":$ESKI_Z}"
bash "$KURULU" --cek > "$KOK/cek-cikti"
dogrula "kurulmadan önce gönderilen yer imleri uygulanmaz, tahta listede (2.17.0)" 'grep -q "Paketin ayarları atlandı" "$KOK/cek-cikti" && [ "$(oz "$D" ozet)" = "tahta panele katıldı" ]'
YENI_Z=$(( ($(date +%s) + 60) * 1000 ))
: > "$YENI"; paket "{\"okul\":\"nimetullah\",\"surum\":55,\"adimlar\":[],\"yerImleri\":$IM,\"sistem\":false,\"zaman\":$YENI_Z}"
bash "$KURULU" --cek >/dev/null
dogrula "kurulduktan sonra gönderilen yer imleri uygulanır" '[ "$(oz "$D" ozet)" = "yer imleri" ]'

echo
echo "== Yeni katılan tahta okulun düzenini alır (2.14.0) =="
sed -i 's/"ad-paket.json" if kimlik.endswith("--ad") else/"ad-paket.json" if kimlik.endswith("--ad") else "duzen-paket.json" if kimlik.endswith("--masaustu") else/' "$KOK/fs/sunucu.py"
kill $SUNUCU; wait $SUNUCU 2>/dev/null; python3 "$KOK/fs/sunucu.py" "$KOK/fs" "$PORT" & SUNUCU=$!; sleep 0.5
duzen_paketi() { (cd "$PANO" && K="$1" node --input-type=module -e "
import { betikDuzenPaketi } from './src/tahta/betikOkul.js'
const p = betikDuzenPaketi({ okul: 'nimetullah', duzen: { v: 1, ekran: null, simgeler: [{ ad: 'eba.desktop', yer: '91,17' }], sabit: {}, gorunur: { home: true } } }, process.env.K)
process.stdout.write(JSON.stringify({ fields: { zarf: { stringValue: p.zarf } } }))") > "$KOK/fs/duzen-paket.json"; }
YENI="$KOK/var/lib/tahta-kurulum/uzak-yeni"; SONUY="$KOK/var/lib/tahta-kurulum/son-uygulama.json"
duzen_paketi "$BASKA"; echo '{}' > "$SONUY"; : > "$YENI"; bash "$KURULU" --cek >/dev/null
dogrula "başka anahtarla imzalı düzen kurulmaz" '[ -z "$(alan "$SONUY" islem)" ]'
duzen_paketi "$GIZLI"; echo '{}' > "$SONUY"; bash "$KURULU" --cek >/dev/null
dogrula "yeni katılmamış tahta düzeni okumaz" '[ -z "$(alan "$SONUY" islem)" ]'
echo '{}' > "$SONUY"; echo duzensiz > "$YENI"; bash "$KURULU" --cek >/dev/null
dogrula "kurulumda düzen seçilmediyse katılan tahta düzeni almaz (2.17.0)" '[ -z "$(alan "$SONUY" islem)" ] && [ ! -e "$YENI" ]'
rm -f "$D"; : > "$YENI"; bash "$KURULU" --cek >/dev/null
dogrula "yeni katılan tahta düzeni kurar, işaret kalkar" '[ "$(alan "$SONUY" islem)" = masaustu ] && oz "$D" ozet | grep -q "masaüstü düzeni" && [ ! -e "$YENI" ]'
echo '{}' > "$SONUY"; : > "$YENI"; echo '{}' > "$KOK/var/lib/tahta-kurulum/masaustu-duzeni.json"; bash "$KURULU" --cek >/dev/null
dogrula "kendi düzeni olan tahtanınki değişmez" '[ -z "$(alan "$SONUY" islem)" ]'; rm -f "$KOK/var/lib/tahta-kurulum/masaustu-duzeni.json"

echo "== Masaüstü düzeninin genel ayarı (2.16.0) =="
MODU="$KOK/var/lib/tahta-kurulum/duzen-modu"
modlu() { (cd "$PANO" && K="$GIZLI" M="$1" Z="$2" node --input-type=module -e "
import { betikAdPaketi, betikDuzenPaketi } from './src/tahta/betikOkul.js'
import { writeFileSync } from 'node:fs'
const e = process.env, yaz = (d, p) => writeFileSync('$KOK/fs/' + d, JSON.stringify({ fields: { zarf: { stringValue: p.zarf } } }))
yaz('ad-paket.json', betikAdPaketi({ okul: 'nimetullah', tahta: 'tahta-6a-abc123', ad: '6-A', duzenModu: e.M, zaman: Number(e.Z) }, e.K))
yaz('duzen-paket.json', betikDuzenPaketi({ okul: 'nimetullah', mod: e.M, duzen: { v: 1, ekran: null, simgeler: [{ ad: 'eba.desktop', yer: '91,17' }], sabit: {}, gorunur: {} } }, e.K))"); }
T0=$(( $(date +%s) * 1000 + 100000000 )); modlu pasif $T0; bash "$KURULU" --cek >/dev/null
dogrula "ad belgesiyle pasif oldu, durumda görünüyor" '[ "$(cat "$MODU")" = pasif ] && bash "$KURULU" --durum | grep -q "\"masaustu_modu\": \"pasif\""'
rm -f "$MODU"; echo '{}' > "$SONUY"; : > "$YENI"; rm -f "$KOK/fs/ad-paket.json"; bash "$KURULU" --cek >/dev/null
dogrula "pasifken yeni katılan tahtaya düzen kurulmaz" '[ "$(cat "$MODU")" = pasif ] && [ -z "$(alan "$SONUY" islem)" ]'
modlu kilitli $((T0+1)); bash "$KURULU" --cek >/dev/null; dogrula "yeniden kilitli" '[ "$(cat "$MODU")" = kilitli ]'

echo "== Kurulumda seçilen düzen modu (2.29.0) =="
SECIM="$KOK/var/lib/tahta-kurulum/duzen-secim"
sec() { echo "$1" > "$MODU"; echo "$1 $2" > "$SECIM"; }
T1=$((T0+1000)); modlu kilitli $((T0+2)); sec pasif $T1; echo '{}' > "$SONUY"; rm -f "$D"; : > "$YENI"; bash "$KURULU" --cek >/dev/null
dogrula "seçim eski panel ayarıyla ezilmez, panele bildirilir" '[ "$(cat "$MODU")" = pasif ] && [ -f "$SECIM" ] && oz "$D" ozet | grep -q "^kurulumda düzen: pasif · " && [ -z "$(alan "$SONUY" islem)" ]'
modlu sabit $((T1+1)); rm -f "$D"; : > "$YENI"; bash "$KURULU" --cek >/dev/null
dogrula "panelin sonraki ayarı geçerli olur, seçim biter" '[ "$(cat "$MODU")" = sabit ] && [ ! -e "$SECIM" ] && ! oz "$D" ozet | grep -q "kurulumda düzen"'
modlu kilitli $((T1+2)); bash "$KURULU" --cek >/dev/null

echo "== Masaüstü düzeni paketi (2.13.0) =="
rm -f "$D"; paket '{"okul":"nimetullah","surum":900,"adimlar":[],"duzen":{"v":1,"ekran":null,"simgeler":[{"ad":"eba.desktop","yer":"91,17"}],"sabit":{},"gorunur":{"home":true}}}'
bash "$KURULU" --cek >/dev/null
dogrula "paket betiğin --duzen-al yoluna gitti" 'oz "$D" ozet | grep -q "masaüstü düzeni" && [ "$(alan "$KOK/var/lib/tahta-kurulum/son-uygulama.json" islem)" = masaustu ]'

echo
echo "== Otomatik giriş aç / kapat (2.15.0) =="
L50="$KOK/etc/lightdm/lightdm.conf.d/50-tahta-otomatik-giris.conf"; OG="$KOK/var/lib/tahta-kurulum/oto-giris"; ANA="$KOK/etc/lightdm/lightdm.conf"
getent passwd ogretmen >/dev/null || useradd -m ogretmen
mkdir -p "$KOK/etc/lightdm"; printf '[Seat:*]\nautologin-user=ogretmen\n' > "$ANA"
paket '{"okul":"nimetullah","surum":910,"adimlar":[],"otoGiris":"ac"}'; bash "$KURULU" --cek >/dev/null
dogrula "paket açar: dosya ve işaret var" 'grep -q "^autologin-user=ogretmen" "$L50" && [ -f "$OG" ] && oz "$D" ozet | grep -q "otomatik giriş (açık)"'
paket '{"okul":"nimetullah","surum":911,"adimlar":[],"otoGiris":"kapat"}'; bash "$KURULU" --cek >/dev/null
dogrula "paket kapatır: dosya, işaret ve ana dosyadaki satır gider, araç kalır" '[ ! -e "$L50" ] && [ ! -e "$OG" ] && ! grep -q "^autologin-user" "$ANA" && [ -x "$KURULU" ] && oz "$D" ozet | grep -q "otomatik giriş (kapalı)" && [ "$(oz "$D" sonuc)" = tamam ]'
bash "$KURULU" --esitle >/dev/null
dogrula "eşitleme geri açmaz" '[ ! -e "$L50" ]'
printf '[Seat:*]\nautologin-user=ogretmen\n' > "$ANA"; bash "$KURULU" --oto-giris=kapat >/dev/null
dogrula "yalnız ana dosyada açıksa da kapanır" '! grep -q "^autologin-user" "$ANA"'
bash "$KURULU" --oto-giris=ac >/dev/null; mkdir -p "$KOK/opt/tahta-kilit"
bash "$KURULU" --oto-giris=kapat >/dev/null; RC=$?; rm -rf "$KOK/opt/tahta-kilit"
dogrula "kilitli tahtada reddedilir" '[ $RC -ne 0 ] && [ -f "$OG" ]'
bash "$KURULU" --oto-giris=belki >/dev/null; RC=$?
dogrula "geçersiz değer reddedilir" '[ $RC -ne 0 ]'

echo "Sonuç: $GECTI geçti, $KALDI kaldı."
[ "$KALDI" -eq 0 ]
