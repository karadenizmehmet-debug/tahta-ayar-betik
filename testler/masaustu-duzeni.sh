#!/bin/bash
# Tahta Ayar · masaüstü düzeni testi (2.12.0): gerçek Nemo ile kaydet, boz, oturum kancasıyla geri yükle.
# YALNIZ atılabilir makinede: /home/ogretmen masaüstünü siler, /etc/X11/Xsession.d'ye yazar.
# Gerekenler: nemo gvfs-daemons xvfb dbus python3-gi xdotool. Kullanım: sudo EVET=1 bash testler/masaustu-duzeni.sh
# © 2026-2027 Mehmet Karadeniz
set -u
[ "$(id -u)" -eq 0 ] && [ "${EVET:-}" = 1 ] || { echo "sudo EVET=1 bash $0"; exit 1; }
BETIK="$(cd "$(dirname "$0")/.." && pwd)/tahta-kurulum.sh"
id ogretmen >/dev/null 2>&1 || useradd -m -s /bin/bash ogretmen
EV=/home/ogretmen; D=$EV/Desktop; J=/var/lib/tahta-kurulum/masaustu-duzeni.json; K=/etc/X11/Xsession.d/80tahta-duzen
GECTI=0; KALDI=0
dogrula() { if eval "$2"; then echo "  [GEÇTİ] $1"; GECTI=$((GECTI+1)); else echo "  [KALDI] $1"; KALDI=$((KALDI+1)); fi; }
ogr() { runuser -u ogretmen -- env -i PATH=/usr/bin:/bin HOME=$EV USER=ogretmen LANG=C.UTF-8 GVFS_DISABLE_FUSE=1 "$@" 2>/dev/null; }
nemo() { ogr xvfb-run -a -s "-screen 0 1920x1080x24" dbus-run-session bash -c 'nemo-desktop & P=$!; sleep 6; kill $P; sleep 1' >/dev/null; }
yer() { ogr dbus-run-session gio info -a metadata::nemo-icon-position "$D/$1" | sed -n 's/.*nemo-icon-position: //p'; }
koy() { ogr dbus-run-session bash -c 'gio set "$1" metadata::nemo-icon-position "$2"; gio set "$1" metadata::nemo-icon-position-timestamp "$(date +%s)"' _ "$D/$1" "$2"; }
oturum() { ogr sh -ec '. '"$K"'; echo ACILDI'; }   # Xsession gibi: set -e altında okunur

bash "$BETIK" --duzen=sil >/dev/null; rm -rf $EV/.config/nemo $EV/.local/share/gvfs-metadata $D; ogr mkdir -p "$D/Gelen"
for i in a b c; do ogr bash -c 'printf "[Desktop Entry]\nType=Application\nName=%s\nExec=true\nIcon=folder\n" "$1" > "$2"; chmod +x "$2"' _ $i "$D/$i.desktop"; done
echo "== 1) Kaydet =="
bash "$BETIK" --duzen=kaydet >/dev/null 2>&1; dogrula "yer yokken kaydetmez, kanca bırakmaz" '[ $? -ne 0 ] && [ ! -e $J ] && [ ! -e $K ]'
nemo; koy a.desktop 871,417; koy b.desktop 1001,417; koy c.desktop 621,17
bash "$BETIK" --duzen=kaydet | sed 's/^/    /'
dogrula "düzen ve kanca yazıldı, ogretmen değiştiremez" '[ -s $J ] && [ -s $K ] && [ "$(stat -c %U:%a $J)" = root:644 ]'
sed -i 's/auto-layout=false/auto-layout=true/' $EV/.config/nemo/desktop-metadata; nemo   # otomatik düzenleme hepsini kaydırır
echo "== 2) Boz, oturumu yeniden aç =="
rm "$D/b.desktop"; koy a.desktop 91,617; ogr bash -c 'echo ders > "$1"' _ "$D/yeni.txt"; koy yeni.txt 871,417
dogrula "kanca oturumu durdurmaz" '[ "$(oturum)" = ACILDI ]'
dogrula "çakışan yeni dosyanın yeri boşaltıldı" '[ -z "$(yer yeni.txt)" ]'
nemo
dogrula "a yerinde" '[ "$(yer a.desktop)" = 871,417 ]'
dogrula "silinen b geri geldi, yerinde ve çalışır" '[ -x "$D/b.desktop" ] && [ "$(yer b.desktop)" = 1001,417 ]'
dogrula "c yerinde" '[ "$(yer c.desktop)" = 621,17 ]'
dogrula "yeni dosya duruyor, başka karede" '[ "$(cat "$D/yeni.txt")" = ders ] && [ -n "$(yer yeni.txt)" ] && [ "$(yer yeni.txt)" != 871,417 ]'
echo "== 3) Panele ver, başka tahtaya kur (2.13.0) =="
al() { python3 -c 'import json,sys
v=json.loads(sys.argv[1])
for k in sys.argv[2].split("."): v=v.get(k) if isinstance(v,dict) else None
print(json.dumps(v,ensure_ascii=False) if isinstance(v,(dict,list)) else v)' "$1" "$2"; }
echo eski > /usr/local/lib/tahta-ayar/tahta-duzen   # araç eski sürümden kalmış olsa da durum okunur
S="$(setpriv --reuid=65534 --regid=65534 --clear-groups bash "$BETIK" --durum)"; al "$S" masaustu > /tmp/giden.json; chmod 600 /tmp/giden.json
dogrula "durum düzeni verir, öğretmen dosyasının adı yok" 'grep -q "\"a.desktop\", \"yer\": \"871,417\"" /tmp/giden.json && ! grep -q yeni.txt /tmp/giden.json'
dogrula "root değilken şimdiki masaüstü okunmaz" '[ "$(al "$S" masaustu_simdi)" = None ]'
koy a.desktop 1131,517; S="$(bash "$BETIK" --durum)"; al "$S" masaustu_simdi > /tmp/simdi.json
dogrula "durum kaydedilmemiş yeni yeri de verir, kayıtlı düzen değişmez (2.31.0)" 'grep -q "\"a.desktop\", \"yer\": \"1131,517\"" /tmp/simdi.json && ! grep -q yeni.txt /tmp/simdi.json && al "$S" masaustu | grep -q "871,417"'
bash "$BETIK" --duzen=sil >/dev/null; dogrula "hiç kaydedilmemiş tahtada da şimdiki düzen gelir" 'S="$(bash "$BETIK" --durum)"; [ "$(al "$S" masaustu)" = None ] && al "$S" masaustu_simdi | grep -q "1131,517"'
rm -rf $EV/.config/nemo $EV/.local/share/gvfs-metadata "$D"; ogr mkdir -p "$D"; ogr bash -c 'echo not > "$1"' _ "$D/benim.txt"
ogr bash -c 'printf "[Desktop Entry]\nType=Application\nName=A2\nExec=baska\n" > "$1"; chmod +x "$1"' _ "$D/a.desktop"
printf '[Desktop Entry]\nType=Application\nName=b\nExec=true\nIcon=folder\n' > /usr/share/applications/b.desktop   # c kurulu değil
nemo; C="$(bash "$BETIK" --duzen-al=@/tmp/giden.json)"; echo "    $C"
dogrula "uyarıyla kuruldu, c atlandı" '[ "$(al "$C" islem)" = masaustu ] && [ "$(al "$C" sonuc)" = uyari ] && al "$C" uyarilar | grep -q "1 kısayol atlandı: c"'
oturum >/dev/null; nemo
dogrula "a yerinde, tahtanın kendi kısayolu değişmedi" '[ "$(yer a.desktop)" = 871,417 ] && grep -q baska "$D/a.desktop"'
dogrula "b kurulu uygulamadan eklendi" '[ -x "$D/b.desktop" ] && [ "$(yer b.desktop)" = 1001,417 ] && [ "$(stat -c %U "$D/b.desktop")" = ogretmen ]'
dogrula "Gelen klasörü yoktu, oluştu ve yerinde (2.31.0)" '[ -d "$D/Gelen" ] && [ "$(stat -c %U:%a "$D/Gelen")" = ogretmen:755 ] && [ "$(yer Gelen)" = "$(python3 -c "import json;print(next(x[\"yer\"] for x in json.load(open(\"/tmp/giden.json\"))[\"simgeler\"] if x[\"ad\"]==\"Gelen\"))")" ]'
dogrula "c yok, öğretmen dosyası duruyor" '[ ! -e "$D/c.desktop" ] && [ "$(cat "$D/benim.txt")" = not ]'
cp $J /tmp/once.json
for b in '{"v":1,"simgeler":[{"ad":"../x.desktop","yer":"1,1"}],"sabit":{},"gorunur":{}}' '{"v":1,"simgeler":[{"ad":"gizli.txt","yer":"1,1"}],"sabit":{},"gorunur":{}}' 'bozuk'; do echo "$b" > /tmp/b.json
  C="$(bash "$BETIK" --duzen-al=@/tmp/b.json)"; dogrula "bozuk düzen reddedilir, eskisi kalır (${b:0:40})" '[ "$(al "$C" sonuc)" = hata ] && cmp -s $J /tmp/once.json'; done
echo "== 3a) Ev ve Çöp yerinde kalır (2.31.1) =="
sistem() { python3 -c 'import re,sys; t=open(sys.argv[1]).read(); print(*[re.search(r"\["+k+r"\][^\[]*?position=(\S+)",t).group(1) for k in ("home","trash")])' $EV/.config/nemo/desktop-metadata; }
sabitle() { python3 - "$J" "$@" <<'PY'
import json, sys
d = json.load(open(sys.argv[1])); y = lambda v: {"yer": v, "monitor": "0", "olcek": "1"}
d["sabit"] = {"home": y(sys.argv[2]), "trash": y(sys.argv[3])}
for i, x in enumerate(sys.argv[4:]):
    d["simgeler"]["s%d.desktop" % i] = y(x)
json.dump(d, open(sys.argv[1], "w"))
PY
}
sabitle 63,17 63,117; oturum >/dev/null; nemo; dogrula "ızgara dışındaki yer değişmez" '[ "$(sistem)" = "63,17 63,117" ]'
oturum >/dev/null; nemo; dogrula "sonraki açılışta da değişmez" '[ "$(sistem)" = "63,17 63,117" ]'
sabitle 59,17 59,117 91,217 89,317 91,417; oturum >/dev/null; nemo; dogrula "yana kaymış alınan düzen yandaki sütuna oturur" '[ "$(sistem)" = "91,17 91,117" ]'
cp /tmp/once.json $J
echo "== 3b) Yeni kurulan tahta: ogretmen hiç oturum açmamış (2.14.0) =="
bash "$BETIK" --duzen=sil >/dev/null; rm -rf $EV/.config/nemo $EV/.local/share/gvfs-metadata "$D"
C="$(bash "$BETIK" --duzen-al=@/tmp/giden.json)"; dogrula "masaüstü klasörü yokken de kaydedilir" '[ "$(al "$C" sonuc)" = uyari ] && [ -s $J ]'
ogr mkdir -p "$D/Gelen"; ogr bash -c 'printf "[Desktop Entry]\nType=Application\nName=c\nExec=true\n" > "$1"; chmod +x "$1"' _ "$D/c.desktop"   # ETAP ilk oturumda koyar
oturum >/dev/null; nemo; dogrula "sonradan gelen c ve kurulu b yerinde" '[ "$(yer c.desktop)" = 621,17 ] && [ "$(yer b.desktop)" = 1001,417 ]'
rm -f /usr/share/applications/b.desktop
echo "== 3c) Genel ayar: kilitli, sabit, pasif (2.16.0), gerçek fare sürüklemesi =="
M=/var/lib/tahta-kurulum/duzen-modu
# Oturum gibi: kanca okunur, nemo-desktop PATH'ten başlar, c simgesi 520x240 px sürüklenir. $1: önce çalışacak komut
surukle() { ogr env ONCE="${1:-:}" XDG_RUNTIME_DIR=/tmp/duzen-run xvfb-run -a -s "-screen 0 1920x1080x24" dbus-run-session sh -ec '. '"$K"'; eval "$ONCE"
  nemo-desktop & sleep 6; xdotool mousemove 651 47 mousedown 1; sleep .3; for i in 1 2 3 4 5 6; do xdotool mousemove_relative 86 40; sleep .1; done; sleep .3; xdotool mouseup 1; sleep 2; pkill -x nemo-desktop; sleep 1' >/dev/null; }
install -d -o ogretmen -m 700 /tmp/duzen-run; rm -f $M /tmp/duzen-run/*
surukle; dogrula "kilitli (varsayılan): simge sürüklenmiyor" '[ "$(yer c.desktop)" = 621,17 ]'
surukle 'touch $XDG_RUNTIME_DIR/tahta-duzen-serbest'; dogrula "izin verilince bu oturumda taşınıyor" '[ "$(yer c.desktop)" != 621,17 ]'; rm -f /tmp/duzen-run/*
echo sabit > $M; surukle; dogrula "sabit: taşınıyor" '[ "$(yer c.desktop)" != 621,17 ]'
oturum >/dev/null; dogrula "sabit: sonraki oturumda döner" '[ "$(yer c.desktop)" = 621,17 ]'
echo pasif > $M; surukle; Y="$(yer c.desktop)"; rm "$D/b.desktop"; oturum >/dev/null
dogrula "pasif: taşınan yerinde kalır, silinen geri gelmez" '[ "$Y" != 621,17 ] && [ "$(yer c.desktop)" = "$Y" ] && [ ! -e "$D/b.desktop" ] && [ "$(oturum)" = ACILDI ]'
rm -f $M; oturum >/dev/null; dogrula "yeniden kilitli: düzen geri geldi" '[ "$(yer c.desktop)" = 621,17 ] && [ -x "$D/b.desktop" ]'
echo "== 4) Bozuk dosya, başka kullanıcı, kaldırma =="
cp $J /tmp/duzen-yedek; echo bozuk > $J; dogrula "bozuk düzen oturumu durdurmaz" '[ "$(oturum)" = ACILDI ]'; cp /tmp/duzen-yedek $J
dogrula "başka kullanıcıda çalışmaz" '[ "$(sh -ec ". $K; echo ACILDI")" = ACILDI ] && [ ! -e /root/Desktop/b.desktop ]'
bash "$BETIK" --duzen=sil >/dev/null; dogrula "sil: dosyalar gitti, simge yeri kaldı" '[ ! -e $J ] && [ ! -e $K ] && [ ! -e /usr/local/lib/tahta-ayar/tahta-duzen ] && [ "$(yer c.desktop)" = 621,17 ]'
echo; echo "Geçti: $GECTI, kaldı: $KALDI"; [ "$KALDI" -eq 0 ]
