#!/bin/bash
# Tahta Ayar · klasör simgeleri testi (2.29.0): gerçek Nemo ile "Gelen" ve "Öğretmen Dosyaları".
# YALNIZ atılabilir makinede: /home/ogretmen masaüstünü siler, /etc/X11/Xsession.d ve /usr/local altına yazar.
# Gerekenler: nemo gvfs-daemons xvfb dbus imagemagick. Kullanım: sudo EVET=1 bash testler/klasor-simgesi.sh
# © 2026-2027 Mehmet Karadeniz
set -u
[ "$(id -u)" -eq 0 ] && [ "${EVET:-}" = 1 ] || { echo "sudo EVET=1 bash $0"; exit 1; }
BETIK="$(cd "$(dirname "$0")/.." && pwd)/tahta-kurulum.sh"
id ogretmen >/dev/null 2>&1 || useradd -m -s /bin/bash ogretmen
U="$(id -u ogretmen)"; EV=/home/ogretmen; D=$EV/Desktop; K=/etc/X11/Xsession.d/81tahta-klasor-simgesi; A=/usr/local/lib/tahta-ayar/klasor-simgesi
S=file:///usr/local/share/tahta-ayar/simgeler; O="Öğretmen Dosyaları"
GECTI=0; KALDI=0
dogrula() { if eval "$2"; then echo "  [GEÇTİ] $1"; GECTI=$((GECTI+1)); else echo "  [KALDI] $1"; KALDI=$((KALDI+1)); fi; }
ogr() { runuser -u ogretmen -- env -i PATH=/usr/bin:/bin HOME=$EV USER=ogretmen LANG=C.UTF-8 GVFS_DISABLE_FUSE=1 "$@" 2>/dev/null; }
simge() { ogr dbus-run-session gio info -a metadata::custom-icon "$D/$1" | sed -n 's/.*custom-icon: //p'; }
oturum() { ogr sh -ec '. '"$K"'; echo ACILDI'; }
var() { [ "$(convert "$1" -fuzz 6% -fill white -opaque "$2" -fill black +opaque white -format '%[fx:int(mean*w*h)]' info:)" -gt 300 ]; }   # rengi ekranda görünüyor mu

rm -rf $EV/.config/nemo $EV/.local/share/gvfs-metadata "$D"; ogr mkdir -p "$D/Gelen" "$D/$O/Matematik" "$D/Baska"; ogr sh -c 'echo ders > "$1"' _ "$D/$O/not.txt"
bash "$BETIK" --servis-esitle >/dev/null 2>&1
echo "== 1) Oturum açılışı =="
dogrula "araç, kanca ve iki simge kuruldu; ogretmen değiştiremez" '[ -x $A ] && [ -s $K ] && [ "$(stat -c %U:%a /usr/local/share/tahta-ayar/simgeler/gelen.svg)" = root:644 ] && [ -s /usr/local/share/tahta-ayar/simgeler/ogretmen-dosyalari.svg ]'
dogrula "kanca oturumu durdurmaz" '[ "$(oturum)" = ACILDI ]'
dogrula "iki klasör simge aldı, başka klasör almadı" '[ "$(simge Gelen)" = $S/gelen.svg ] && [ "$(simge "$O")" = $S/ogretmen-dosyalari.svg ] && [ -z "$(simge Baska)" ]'
dogrula "klasörün içi aynı" '[ "$(cat "$D/$O/not.txt")" = ders ] && [ -d "$D/$O/Matematik" ]'
Z="$(stat -c %Y "$D/Gelen")"; sleep 1; oturum >/dev/null; dogrula "ikinci açılışta yeniden yazılmaz" '[ "$(stat -c %Y "$D/Gelen")" = "$Z" ]'
ogr dbus-run-session gio set "$D/Gelen" metadata::custom-icon file:///usr/share/pixmaps/ozel.png; oturum >/dev/null
dogrula "öğretmenin seçtiği simge kalır" '[ "$(simge Gelen)" = file:///usr/share/pixmaps/ozel.png ]'
echo "== 2) Açık masaüstü: klasör sonradan oluşur, simge hemen görünür =="
rm -rf $EV/.local/share/gvfs-metadata $EV/.config/nemo "$D"; ogr mkdir -p "$D/$O"; rm -f /tmp/ks-*.png
ogr xvfb-run -a -s "-screen 0 800x600x24" dbus-run-session bash -c 'nemo-desktop & P=$!; sleep 6; import -window root /tmp/ks-1.png; mkdir "$1/Gelen"; sleep 1; '"$A"'; sleep 4; import -window root /tmp/ks-2.png; kill $P; sleep 1' _ "$D" >/dev/null
dogrula "önce sade klasör" '! var /tmp/ks-1.png "#3b8eea" && ! var /tmp/ks-1.png "#f59a23"'
dogrula "sonra ikisi de simgeli" 'var /tmp/ks-2.png "#3b8eea" && var /tmp/ks-2.png "#f59a23"'
echo "== 3) Başka kullanıcı, sembolik bağ =="
dogrula "başka kullanıcıda çalışmaz" '[ "$(sh -ec ". $K; echo ACILDI")" = ACILDI ]'
ogr dbus-run-session gio set -t unset "$D/Gelen" metadata::custom-icon; rm -rf "$D/Gelen"; ogr ln -s /tmp "$D/Gelen"; dogrula "sembolik bağa dokunmaz" '[ "$(oturum)" = ACILDI ] && [ -z "$(simge Gelen)" ]'
echo; echo "Geçti: $GECTI, kaldı: $KALDI"; [ "$KALDI" -eq 0 ]
