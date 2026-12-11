#!/bin/bash
# Tahta Ayar + Kilit-Pano · VirtualBox ETAP 23.5 denetimi (Aşama 6)
# © 2026-2027 Mehmet Karadeniz
#
# Her adımdan sonra etapadmin ile, uçbirimde çalıştırılır. Sonuçlar /var/tmp/vm-denetim.tsv dosyasına
# eklenir; "tablo" adımı hepsini tablo olarak yazar. Yalnız okur; tek istisna "kilit" adımında yönetilen
# modda Kur bir kez denenir (otomatik giriş adımıyla) ve 50 dosyası yazılmadığı görülür.
#   sudo bash vm-denetim.sh usb         -> Tahta Ayar USB'den kuruldu, kilit yok
#   sudo bash vm-denetim.sh kilit       -> Kilit-Pano 1.0.24 kuruldu (kilit ekranı açıkken)
#   sudo bash vm-denetim.sh olc         -> kilit açıkken bellek/işlemci (panelden açtıktan sonra)
#   sudo bash vm-denetim.sh panel       -> betik panelden güncellendi (Tahta ayarları > paket)
#   sudo bash vm-denetim.sh kaldirildi  -> Kilit-Pano kaldırıldı (kaldir.sh), tahta yeniden başladı
#   sudo bash vm-denetim.sh eski-olc    -> (ayrı anlık görüntüde) kilit 1.0.23 kuruluyken ölçüm
#   bash vm-denetim.sh tablo            -> sonuç tablosu
# Parola denetimi: etapadmin parolası gizli sorulur, yalnız bellekte tutulur, aranıp unutulur.
set -u
SONUC=${VM_SONUC:-/var/tmp/vm-denetim.tsv}
ARAC=/usr/local/bin/tahta-ayar
L50=/etc/lightdm/lightdm.conf.d/50-tahta-otomatik-giris.conf
L99=/etc/lightdm/lightdm.conf.d/99-tahta-kilit.conf
ADIM="${1:-}"

yaz() { printf '%s\t%s\t%s\t%s\n' "$ADIM" "$1" "$2" "$3" >> "$SONUC"; printf '  [%s] %s  (%s)\n' "$2" "$1" "$3"; }
dogrula() { if eval "$2"; then yaz "$1" GEÇTİ "${3:-}"; else yaz "$1" KALDI "${3:-}"; fi; }
alan() { python3 -c 'import json,sys
try: v=json.loads(sys.argv[1])
except Exception: v={}
for k in sys.argv[2].split("."): v=v.get(k) if isinstance(v,dict) else None
print("" if v is None else v)' "$1" "$2"; }
zamanlayici_yok() { ! ls /etc/systemd/system/tahta-ayar-* /etc/systemd/system/*.wants/tahta-ayar-* >/dev/null 2>&1 \
  && ! systemctl list-timers --all 2>/dev/null | grep -q tahta-ayar; }
oto_giris() { grep -hs '^autologin-user=' "$1" | head -1 | cut -d= -f2; }
durum() { D="$(bash "$ARAC" --durum 2>/dev/null)"; }
ozet() { echo "   betik $(alan "$D" surum) · mod $(alan "$D" mod) · yol $(alan "$D" kurulum_yolu) · otomatik giriş $(alan "$D" ayarlar.otomatik_giris) ($(alan "$D" ayarlar.otomatik_giris_kaynagi))"; }
parola_denetle() {
  local P=""
  read -r -s -p "  etapadmin parolası (yalnız aramak için, kaydedilmez): " P; echo
  [ -n "$P" ] || { yaz "parola diskte yok" ATLANDI "parola girilmedi"; return; }
  # Desen süreç ikamesiyle verilir: komut satırına ve diske yazılmaz
  local bulunan
  bulunan="$(grep -rlsIF --exclude-dir=proc --exclude-dir=sys --exclude-dir=dev --exclude-dir=run --exclude-dir=.cache \
    -f <(printf '%s\n%s\n' "$P" "$(printf '%s' "$P" | base64 -w0)") / 2>/dev/null | grep -v "^$SONUC$" | head -5)"
  local iz; iz="$(printf '%s\n' "$P" | bash "$ARAC" --parola-izi --parola-stdin 2>&1)"; local rc=$?
  P=""
  dogrula "parola diskte yok (düz/base64, tüm kök)" '[ -z "$bulunan" ]' "${bulunan:-hiçbir dosyada yok}"
  dogrula "tahta-ayar --parola-izi temiz" '[ "$rc" -eq 0 ]' "$(printf '%s' "$iz" | tail -1)"
}
olc() {
  local etiket="$1" o
  [ -x /opt/tahta-kilit/olc.sh ] || { yaz "$etiket" ATLANDI "olc.sh yok"; return; }
  echo "  60 sn ölçülüyor ($etiket)..."
  o="$(bash /opt/tahta-kilit/olc.sh)"
  printf '%s' "$o" | grep -q '^ORT_BELLEK_MB=[1-9]' || { yaz "$etiket" ATLANDI "kilit süreci bulunamadı"; return; }
  yaz "$etiket" ÖLÇÜM "$(printf '%s' "$o" | grep -E 'ORT_BELLEK|EN_BELLEK|ORT_CPU' | tr '\n' ' ')"
}

[ "$ADIM" = tablo ] || [ "$(id -u)" -eq 0 ] || { echo "sudo ile çalıştırın."; exit 1; }
case "$ADIM" in
  usb)
    echo "== 1) USB kurulumu, kilit yok =="
    dogrula "kilit yok" '[ ! -d /opt/tahta-kilit ]'
    dogrula "araç kurulu" '[ -x "$ARAC" ]' "$(bash "$ARAC" --saglik 2>/dev/null | tail -1)"
    durum; ozet
    dogrula "mod tek-basina" '[ "$(alan "$D" mod)" = tek-basina ]'
    dogrula "kurulum yolu usb" '[ "$(alan "$D" kurulum_yolu)" = usb ]'
    dogrula "otomatik giriş betikte (50)" '[ "$(oto_giris "$L50")" = ogretmen ]'
    dogrula "güncelleme zamanlayıcısı yok" 'zamanlayici_yok'
    parola_denetle ;;
  kilit)
    echo "== 2) Kilit-Pano kuruldu =="
    dogrula "kilit kurulu" '[ -d /opt/tahta-kilit ]' "$(sed -n 's/.*"guncel": *"\([^"]*\)".*/\1/p' /var/lib/tahta-kilit/durum.json 2>/dev/null)"
    dogrula "kilit yardımcısı çalışıyor" 'systemctl is-active --quiet tahta-kilit-yardimci'
    durum; ozet
    dogrula "mod yonetilen" '[ "$(alan "$D" mod)" = yonetilen ]'
    dogrula "otomatik giriş kilitte (99), 50 yok" '[ "$(oto_giris "$L99")" = ogretmen ] && [ ! -e "$L50" ]'
    dogrula "betik 50 dosyası yazmıyor (yönetilen modda Kur)" 'bash "$ARAC" --kur --guncellemesiz --adimlar=giris,kayit >/dev/null 2>&1; [ ! -e "$L50" ]'
    dogrula "güncelleme zamanlayıcısı yok" 'zamanlayici_yok'
    dogrula "kurulum yolu usb (henüz panelden güncellenmedi)" '[ "$(alan "$D" kurulum_yolu)" = usb ]'
    olc "kilitli: bellek/işlemci (1.0.24)" ;;
  olc)
    echo "== Kilit açıkken ölçüm =="
    olc "açık: bellek/işlemci" ;;
  panel)
    echo "== 3) Betik panelden güncellendi =="
    durum; ozet
    dogrula "kurulum yolu panel" '[ "$(alan "$D" kurulum_yolu)" = panel ]'
    dogrula "mod yonetilen, 50 yok" '[ "$(alan "$D" mod)" = yonetilen ] && [ ! -e "$L50" ]'
    dogrula "güncelleme zamanlayıcısı yok" 'zamanlayici_yok'
    dogrula "kilidin son iş kaydı" '[ -f /var/lib/tahta-kilit/ayar-son.json ]' "$(tr -d '\n' < /var/lib/tahta-kilit/ayar-son.json 2>/dev/null | cut -c1-120)" ;;
  kaldirildi)
    echo "== 4) Kilit-Pano kaldırıldı =="
    dogrula "kilit yok, 99 yok" '[ ! -d /opt/tahta-kilit ] && [ ! -e "$L99" ]'
    durum; ozet
    dogrula "mod tek-basina" '[ "$(alan "$D" mod)" = tek-basina ]'
    dogrula "otomatik giriş betiğe döndü (50)" '[ "$(oto_giris "$L50")" = ogretmen ]'
    dogrula "güncelleme zamanlayıcısı yok" 'zamanlayici_yok'
    dogrula "ogretmen oturumu açık (otomatik giriş çalıştı)" 'who | grep -q "^ogretmen "' "yeniden başlattıktan sonra"
    parola_denetle ;;
  eski-olc)
    echo "== Kilit 1.0.23 ölçümü (karşılaştırma) =="
    olc "kilit 1.0.23: bellek/işlemci (ekranda ne varsa: kilitli ya da açık yaz)" ;;
  tablo)
    [ -f "$SONUC" ] || { echo "Henüz sonuç yok."; exit 1; }
    # Türkçe harfler çok baytlı: hizalama karakter sayısıyla yapılır
    python3 - "$SONUC" <<'PY'
import sys
satirlar = [l.rstrip("\n").split("\t") + [""] * 4 for l in open(sys.argv[1], encoding="utf-8") if l.strip()]
print(f"{'ADIM':<11} {'DENETİM':<52} {'SONUÇ':<7} AYRINTI")
for a, d, s, ay, *_ in satirlar:
    print(f"{a:<11} {d:<52} {s:<7} {ay}")
PY
    echo; echo "Geçti: $(grep -c $'\tGEÇTİ\t' "$SONUC") · Kaldı: $(grep -c $'\tKALDI\t' "$SONUC")"
    exit 0 ;;
  *) sed -n '2,13p' "$0"; exit 2 ;;
esac
