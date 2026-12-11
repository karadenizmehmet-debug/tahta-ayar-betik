#!/bin/bash
# Tahta Ayar · gerçek dosyalarla mod geçişi testi
# YALNIZ atılabilir makinede (VM anlık görüntüsü ya da kapsayıcı): sistem dosyalarını değiştirir.
# Senaryo: kilitsiz USB kurulumu -> kilit kurulur -> kilit kaldırılır.
#   Kilit burada taklit edilir (/opt/tahta-kilit + 99-tahta-kilit.conf). Gerçek kilitle
#   deneme Aşama 6'da VM'de yapılır.
# Kullanım: sudo EVET=1 bash testler/sistem-mod-gecisi.sh
# © 2026-2027 Mehmet Karadeniz
set -u
BETIK="$(cd "$(dirname "$0")/.." && pwd)/tahta-kurulum.sh"
[ "$(id -u)" -eq 0 ] || { echo "root gerekir"; exit 1; }
[ "${EVET:-}" = 1 ] || { echo "Sistem dosyalarını değiştirir. Atılabilir makinede EVET=1 ile çalıştır."; exit 1; }
unset TAHTA_TEST_KOK
# Betiğin parola izi temizliği /home altını da tarar: depo oradaysa parola-izi.sh testindeki
# bilerek bozuk örnek satırı da boşaltır. Test bitince geri konur.
ORNEK="$(dirname "$0")/parola-izi.sh"
ORNEK_ICERIK="$(cat "$ORNEK")"   # /tmp de tarandığından yedek bellekte tutulur
trap 'printf "%s\n" "$ORNEK_ICERIK" > "$ORNEK"' EXIT
GECTI=0; KALDI=0
dogrula() { if eval "$2"; then echo "  [GEÇTİ] $1"; GECTI=$((GECTI+1)); else echo "  [KALDI] $1"; KALDI=$((KALDI+1)); fi; }
alan() { python3 -c 'import json,sys
v=json.loads(sys.argv[1])
for k in sys.argv[2].split("."): v=v.get(k) if isinstance(v,dict) else None
print("" if v is None else v)' "$1" "$2"; }
L50=/etc/lightdm/lightdm.conf.d/50-tahta-otomatik-giris.conf
L99=/etc/lightdm/lightdm.conf.d/99-tahta-kilit.conf
ARAC=/usr/local/bin/tahta-ayar
getent passwd ogretmen >/dev/null || useradd -m ogretmen
mkdir -p /etc/lightdm/lightdm.conf.d

echo "== 0) 2.0.x kalıntıları: zamanlayıcı ve servis =="
for f in tahta-ayar-guncelle.timer tahta-ayar-guncelle.service tahta-ayar-uygula.service; do : > "/etc/systemd/system/$f"; done

echo "== 1) Kilitsiz USB kurulumu (arayüzün çağırdığı yol) =="
rm -rf /opt/tahta-kilit "$L99"
bash "$BETIK" --kur --adimlar=giris,oto,kayit >/tmp/sm-1.log 2>&1; RC=$?
dogrula "kurulum rc=0" '[ "$RC" -eq 0 ]'
dogrula "betik otomatik girişi yazdı (50)" 'grep -q "autologin-user=ogretmen" "$L50"'
dogrula "araç kuruldu" '[ -x "$ARAC" ]'
dogrula "zamanlayıcı yok" '! ls /etc/systemd/system/tahta-ayar-* >/dev/null 2>&1'
D="$(bash "$ARAC" --durum)"
dogrula "durum: tek-basina, usb" '[ "$(alan "$D" mod)" = tek-basina ] && [ "$(alan "$D" kurulum_yolu)" = usb ]'
dogrula "durum: kaynak betik" '[ "$(alan "$D" ayarlar.otomatik_giris_kaynagi)" = betik ]'

echo "== 2) Kilit kurulur (taklit) ve eşitleme çağrılır =="
mkdir -p /opt/tahta-kilit
printf '[Seat:*]\nautologin-user=ogretmen\nautologin-user-timeout=0\n' > "$L99"
J="$(bash "$ARAC" --esitle=panel)"
dogrula "esitle JSON tamam" '[ "$(alan "$J" sonuc)" = tamam ]'
dogrula "50 silindi, 99 duruyor" '[ ! -e "$L50" ] && [ -e "$L99" ]'
D="$(bash "$ARAC" --durum)"
dogrula "durum: yonetilen, panel, kaynak kilit" '[ "$(alan "$D" mod)" = yonetilen ] && [ "$(alan "$D" kurulum_yolu)" = panel ] && [ "$(alan "$D" ayarlar.otomatik_giris_kaynagi)" = kilit ]'
bash "$BETIK" --kur --adimlar=giris,kayit >/tmp/sm-2.log 2>&1
dogrula "yönetilen modda Kur 50 yazmadı" '[ ! -e "$L50" ]'

echo "== 3) Panelden yer imi: çalışan kurulu araç kendi listesini değiştirir =="
INODE="$(stat -c %i "$ARAC")"
J="$(bash "$ARAC" --yer-imleri='[{"ad":"Okul Sitesi","url":"https://okul.example.k12.tr/"},{"ad":"EBA","url":"https://www.eba.gov.tr"}]')"; RC=$?
dogrula "yer-imleri rc=0, sonuc tamam" '[ "$RC" -eq 0 ] && [ "$(alan "$J" sonuc)" = tamam ]'
dogrula "liste kurulu araca yazıldı" 'grep -q "Okul Sitesi|https://okul.example.k12.tr/" "$ARAC"'
dogrula "dosya yeni inode (yerinde yazılmadı)" '[ "$(stat -c %i "$ARAC")" != "$INODE" ]'
dogrula "araç sağlam, izin 755 root" 'bash -n "$ARAC" && [ "$(stat -c %a:%U "$ARAC")" = 755:root ]'
D="$(bash "$ARAC" --durum)"
dogrula "durum yeni listeyi gösteriyor" 'printf "%s" "$D" | grep -q "Okul Sitesi"'

echo "== 4) --sifirla=betik yönetilen modda: kilit ve araç yerinde =="
J="$(bash "$ARAC" --sifirla=betik)"; RC=$?
dogrula "sifirla rc=0" '[ "$RC" -eq 0 ] && [ "$(alan "$J" islem)" = sifirla-betik ]'
dogrula "99 ve araç duruyor" '[ -e "$L99" ] && [ -x "$ARAC" ]'
dogrula "sifirla hatasız" '[ "$(alan "$J" sonuc)" != hata ]'

echo "== 5) Kilit kaldırılır (taklit), eşitleme çağrılır =="
rm -rf /opt/tahta-kilit "$L99"
J="$(bash "$ARAC" --esitle)"
dogrula "esitle tamam" '[ "$(alan "$J" sonuc)" = tamam ]'
dogrula "betiğin otomatik girişi geri geldi (50)" 'grep -q "autologin-user=ogretmen" "$L50"'
D="$(bash "$ARAC" --durum)"
dogrula "durum: tek-basina, kaynak betik" '[ "$(alan "$D" mod)" = tek-basina ] && [ "$(alan "$D" ayarlar.otomatik_giris_kaynagi)" = betik ]'

echo "== 6) Parola izi yok =="
dogrula "--parola-izi temiz" 'bash "$ARAC" --parola-izi >/dev/null 2>&1'

echo
echo "Sonuç: $GECTI geçti, $KALDI kaldı."
[ "$KALDI" -eq 0 ]
