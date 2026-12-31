#!/bin/bash
# Tahta Ayar · parola izi temizliği testi (sahte kök dizinde, sisteme dokunmaz)
# Kullanım: bash testler/parola-izi.sh   (root gerekmez)
# © 2026-2027 Mehmet Karadeniz
set -u
BETIK="$(cd "$(dirname "$0")/.." && pwd)/tahta-kurulum.sh"
KOK="$(mktemp -d)"
trap '[ -n "${TUT:-}" ] || rm -rf "$KOK"' EXIT
export TAHTA_TEST_KOK="$KOK"
PAROLA='Den3me!parola'
B64="$(printf '%s' "$PAROLA" | base64 -w0)"
GECTI=0; KALDI=0
dogrula() { if eval "$2"; then echo "  [GEÇTİ] $1"; GECTI=$((GECTI+1)); else echo "  [KALDI] $1"; KALDI=$((KALDI+1)); fi; }

# 2.0.4 benzeri eski sürüm: PAROLA bölümü dolu
eski_surum() {
  cat > "$1" <<ESKI
#!/bin/bash
SURUM="2.0.4"
# >>> PAROLA >>>
ETAP_PAROLA_KAYIT='$B64'
# <<< PAROLA <<<
# >>> LISTELER >>>
ANASAYFA_VARSAYILAN='https://okul.example'
YER_IMLERI='Okul|https://okul.example'
BRANSLAR='Fizik'
# <<< LISTELER <<<
[ "\${1:-}" = "--saglik" ] && { echo "\$SURUM"; exit 0; }
ESKI
}
mkdir -p "$KOK/usr/local/bin" "$KOK/home/ogretmen/İndirilenler" "$KOK/media/ogretmen/USB" "$KOK/tmp" "$KOK/root" "$KOK/home/ogretmen/.cache"
eski_surum "$KOK/usr/local/bin/tahta-ayar"; chmod 755 "$KOK/usr/local/bin/tahta-ayar"
eski_surum "$KOK/usr/local/bin/tahta-ayar.yedek"
eski_surum "$KOK/home/ogretmen/İndirilenler/tahta-kurulum.sh"
eski_surum "$KOK/media/ogretmen/USB/tahta-kurulum.sh"
eski_surum "$KOK/tmp/tahta-kurulum.AbC123.sh"
printf '%s' "$PAROLA" > "$KOK/tmp/tahta-p-xyz"
printf "ETAP_PAROLA_KAYIT=''\nnormal dosya\n" > "$KOK/home/ogretmen/temiz.sh"

echo "== 1) Temizlikten önce denetim =="
bash "$BETIK" --parola-izi > "$KOK/c1" 2>&1; K=$?
dogrula "iz bulununca çıkış 2" '[ "$K" -eq 2 ]'
dogrula "USB kopyası raporlandı" 'grep -q "media/ogretmen/USB/tahta-kurulum.sh" "$KOK/c1"'
dogrula "geçici parola dosyası raporlandı" 'grep -q "tmp/tahta-p-xyz" "$KOK/c1"'
dogrula "temiz dosya raporlanmadı" '! grep -q "temiz.sh" "$KOK/c1"'
dogrula "çıktıda parola yok" '! grep -qF -e "$PAROLA" -e "$B64" "$KOK/c1"'

echo "== 2) Temizlik =="
bash "$BETIK" --temizle > "$KOK/c2" 2>&1; K=$?
dogrula "temizlik çıkışı 0" '[ "$K" -eq 0 ]'
dogrula "kurulu araç 2.1.0+ oldu" '[ "$(bash "$KOK/usr/local/bin/tahta-ayar" --saglik | tail -1)" = "$(bash "$BETIK" --saglik | tail -1)" ]'
dogrula "kurulu araçta listeler korundu" 'grep -q "^YER_IMLERI=.Okul|https://okul.example.$" "$KOK/usr/local/bin/tahta-ayar"'
dogrula "kurulu araç çalıştırılabilir kaldı" '[ -x "$KOK/usr/local/bin/tahta-ayar" ]'
dogrula "eski sürüm yedeği silindi" '[ ! -e "$KOK/usr/local/bin/tahta-ayar.yedek" ]'
dogrula "geçici dosyalar silindi" '[ ! -e "$KOK/tmp/tahta-p-xyz" ] && [ ! -e "$KOK/tmp/tahta-kurulum.AbC123.sh" ]'
dogrula "USB kopyasında satır boşaldı" 'grep -qx "ETAP_PAROLA_KAYIT='"''"'" "$KOK/media/ogretmen/USB/tahta-kurulum.sh"'
dogrula "ev kopyası hâlâ çalışıyor" '[ "$(bash "$KOK/home/ogretmen/İndirilenler/tahta-kurulum.sh" --saglik)" = "2.0.4" ]'
dogrula "temiz dosyaya dokunulmadı" '[ "$(cat "$KOK/home/ogretmen/temiz.sh")" = "$(printf "ETAP_PAROLA_KAYIT='"''"'\nnormal dosya")" ]'

echo "== 3) Temizlikten sonra denetim =="
bash "$BETIK" --parola-izi > "$KOK/c3" 2>&1; K=$?
dogrula "iz yok, çıkış 0" '[ "$K" -eq 0 ]'
printf '%s\n' "$PAROLA" | bash "$BETIK" --parola-izi --parola-stdin > "$KOK/c4" 2>&1; K=$?
dogrula "parolanın açık ve base64 hali hiçbir yerde yok" '[ "$K" -eq 0 ]'
dogrula "grep -r ile iz yok" '! grep -rqsF -e "$PAROLA" -e "$B64" "$KOK" --exclude=c1 --exclude=c2 --exclude=c3 --exclude=c4'

echo "== 4) Açık parola araması çalışıyor mu =="
printf 'not: %s\n' "$PAROLA" > "$KOK/home/ogretmen/not.txt"
printf '%s\n' "$PAROLA" | bash "$BETIK" --parola-izi --parola-stdin > "$KOK/c5" 2>&1; K=$?
dogrula "açık parola bulununca çıkış 2" '[ "$K" -eq 2 ] && grep -q "home/ogretmen/not.txt" "$KOK/c5"'
dogrula "çıktıda parola yok" '! grep -qF -e "$PAROLA" -e "$B64" "$KOK/c5"'

echo
echo "== Tahta Ayar penceresindeki Kur: tarama bir kez ve süreli (2.28.1) =="
K2="$KOK/k2"; mkdir -p "$K2/home/ogretmen" "$K2/media/usb" "$K2/yol"; eski_surum "$K2/home/ogretmen/eski.sh"
printf '#!/bin/bash\necho x >> "%s/find.log"\n[ -e "%s/yavas" ] && [[ "$1" = */media ]] && exec sleep 30\nexec %s "$@"\n' "$K2" "$K2" "$(command -v find)" > "$K2/yol/find"; chmod 755 "$K2/yol/find"
sed -n '/^PAROLA_IZ_DESEN=/,/^# Chrome.da yer imlerini do/p' "$BETIK" > "$K2/islev.sh"
kur_tara() { : > "$K2/find.log"; ( PATH="$K2/yol:$PATH"; TAHTA_TEST_KOK="$K2"; TAHTA_TEST_IZ_SURE=2; DURUM_DIZIN=/var/lib/tahta-kurulum; KURULU_YOL=/usr/local/bin/tahta-ayar; . "$K2/islev.sh"; parola_temizle "$1" ) > "$K2/c" 2>&1; }
touch "$K2/yavas"; BAS=$SECONDS; kur_tara kur
dogrula "takılan klasörde süre dolunca iş biter" '[ $((SECONDS - BAS)) -le 6 ] && grep -q "Tarama süresi doldu" "$K2/c" && [ ! -e "$K2/var/lib/tahta-kurulum/parola-tarandi" ]'
dogrula "süre dolmadan bulunan iz yine silinir" '! grep -qF "$B64" "$K2/home/ogretmen/eski.sh"'
rm "$K2/yavas"; kur_tara kur
dogrula "sorunsuz tarama işaretlenir" '[ -e "$K2/var/lib/tahta-kurulum/parola-tarandi" ]'
kur_tara kur
dogrula "sonraki Kur yeniden taramaz" '[ ! -s "$K2/find.log" ]'
kur_tara ""
dogrula "sıfırlama ve --temizle yine tarar" '[ -s "$K2/find.log" ]'

echo "Sonuç: $GECTI geçti, $KALDI kaldı"
[ "$KALDI" -eq 0 ]
