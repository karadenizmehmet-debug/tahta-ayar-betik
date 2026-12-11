#!/bin/bash
# © 2026-2027 Mehmet Karadeniz — Aşama 6: kilitsiz USB kurulumu -> gerçek kilit 1.0.24 kurulumu -> panelden güncelleme -> kilidi kaldırma.
# Atılabilir kapsayıcıda çalışır (sistem dosyalarını değiştirir).
set -u
PAROLA='Isaret-Parola-6a-7Qz'
BETIK_SRC=/betik/tahta-kurulum.sh
L50=/etc/lightdm/lightdm.conf.d/50-tahta-otomatik-giris.conf
L99=/etc/lightdm/lightdm.conf.d/99-tahta-kilit.conf
ARAC=/usr/local/bin/tahta-ayar
GECTI=0; KALDI=0
dogrula() { if eval "$2"; then echo "  [GEÇTİ] $1"; GECTI=$((GECTI+1)); else echo "  [KALDI] $1"; KALDI=$((KALDI+1)); fi; }
alan() { python3 -c 'import json,sys
v=json.loads(sys.argv[1])
for k in sys.argv[2].split("."): v=v.get(k) if isinstance(v,dict) else None
print("" if v is None else v)' "$1" "$2"; }
zamanlayici_yok() { ! ls /etc/systemd/system/tahta-ayar-* /etc/systemd/system/*.wants/tahta-ayar-* >/dev/null 2>&1; }
echo "etapadmin:$PAROLA" | chpasswd 2>/dev/null
parola_yok() { ! grep -rlsIF --exclude-dir=proc --exclude-dir=sys --exclude-dir=dev --exclude-dir=betik --exclude-dir=testkod -e "$PAROLA" -e "$(printf '%s' "$PAROLA" | base64 -w0)" / 2>/dev/null | grep -q .; }

echo "== 0) 2.0.x kalıntıları: güncelleme zamanlayıcısı açık =="
for f in tahta-ayar-guncelle.timer tahta-ayar-guncelle.service tahta-ayar-uygula.service; do printf '[Unit]\n' > "/etc/systemd/system/$f"; done
systemctl enable tahta-ayar-guncelle.timer tahta-ayar-uygula.service
dogrula "kalıntı zamanlayıcı açık (başlangıç)" 'systemctl is-enabled tahta-ayar-guncelle.timer >/dev/null'

echo "== 1) Kilitsiz USB kurulumu: ogretmen arayüzün yolu (--parola-stdin), su etapadmin + sudo =="
cp "$BETIK_SRC" /home/ogretmen/tahta-kurulum.sh; chown ogretmen: /home/ogretmen/tahta-kurulum.sh
printf '%s\n' "$PAROLA" | su ogretmen -s /bin/bash -c 'cd ~ && bash tahta-kurulum.sh --kur --guncellemesiz --parola-stdin' >/tmp/1.log 2>&1; RC=$?
dogrula "kurulum rc=0 (root'a ogretmen hesabından geçildi)" '[ "$RC" -eq 0 ] && grep -q "etapadmin hesabıyla" /tmp/1.log'
dogrula "betik otomatik girişi yazdı (50)" 'grep -q "autologin-user=ogretmen" "$L50"'
dogrula "araç kuruldu 2.2.0" '[ "$(bash $ARAC --saglik | tail -1)" = 2.2.0 ]'
dogrula "zamanlayıcı ve servis kaldırıldı" 'zamanlayici_yok'
D1="$(bash "$ARAC" --durum)"
dogrula "durum: tek-basina, yol usb, kaynak betik" '[ "$(alan "$D1" mod)" = tek-basina ] && [ "$(alan "$D1" kurulum_yolu)" = usb ] && [ "$(alan "$D1" ayarlar.otomatik_giris_kaynagi)" = betik ]'
dogrula "etapadmin parolası diskte yok" 'parola_yok'
dogrula "--parola-izi temiz" 'bash "$ARAC" --parola-izi >/dev/null 2>&1'

printf "%s\n" "$PAROLA" | bash /betik/testler/vm-denetim.sh usb > /tmp/vm-usb.log 2>&1

echo "== 2) Gerçek kilit 1.0.24 kurulur (kur.sh) =="
rm -rf /tmp/usb; cp -a /usb /tmp/usb
printf '#!/bin/sh\n# test: Electron yerine kapsayıcının Node 22 sürümü (yalnız ELECTRON_RUN_AS_NODE yolu)\nexec node "$@"\n' > /tmp/usb/electron/electron; chmod 755 /tmp/usb/electron/electron
bash /tmp/usb/kur.sh --okul pano --ad 6-A --evet >/tmp/2.log 2>&1; RC=$?
dogrula "kur.sh rc=0" '[ "$RC" -eq 0 ]'
dogrula "kilit kurulu, 99 kilitte" '[ -d /opt/tahta-kilit ] && grep -q "autologin-user=ogretmen" "$L99"'
dogrula "kilit betiğin 50 dosyasını kaldırdı, işaret bıraktı" '[ ! -e "$L50" ] && [ -e /var/lib/tahta-kurulum/oto-giris ]'
dogrula "kilit yardımcısı açık" 'systemctl is-enabled tahta-kilit-yardimci >/dev/null'
dogrula "zamanlayıcı yok" 'zamanlayici_yok'
D2="$(bash "$ARAC" --durum)"
dogrula "durum: yonetilen, kaynak kilit, yol usb, 2.2.0" '[ "$(alan "$D2" mod)" = yonetilen ] && [ "$(alan "$D2" ayarlar.otomatik_giris_kaynagi)" = kilit ] && [ "$(alan "$D2" kurulum_yolu)" = usb ] && [ "$(alan "$D2" surum)" = 2.2.0 ]'
bash "$ARAC" --kur --guncellemesiz --adimlar=giris,oto,kayit >/tmp/2b.log 2>&1
dogrula "yönetilen modda Kur: 50 yazılmadı, zamanlayıcı kurulmadı" '[ ! -e "$L50" ] && zamanlayici_yok'

printf "%s\n" "$PAROLA" | bash /betik/testler/vm-denetim.sh kilit > /tmp/vm-kilit.log 2>&1

echo "== 3) Panelden güncelleme (kilit yardımcısının kodu, imzalı paket) =="
sed 's/^SURUM="2.2.0"$/SURUM="2.2.1"/' "$BETIK_SRC" > /tmp/tahta-kurulum-2.2.1.sh
J="$(node /testkod/panel-guncelle.mjs /tmp/tahta-kurulum-2.2.1.sh 2.2.1)"
dogrula "paket kuruldu 2.2.0 -> 2.2.1" '[ "$(alan "$J" paket.veri.sonuc)" = kuruldu ] && [ "$(alan "$J" paket.veri.onceki)" = 2.2.0 ]'
dogrula "kilidin durumu: sürüm 2.2.1, yol panel" '[ "$(alan "$J" durum.surum)" = 2.2.1 ] && [ "$(alan "$J" durum.yol)" = panel ]'
D3="$(bash "$ARAC" --durum)"
dogrula "betik durumu: 2.2.1, yol panel, yonetilen" '[ "$(alan "$D3" surum)" = 2.2.1 ] && [ "$(alan "$D3" kurulum_yolu)" = panel ] && [ "$(alan "$D3" mod)" = yonetilen ]'
dogrula "50 yok, zamanlayıcı yok" '[ ! -e "$L50" ] && zamanlayici_yok'

printf "%s\n" "$PAROLA" | bash /betik/testler/vm-denetim.sh panel > /tmp/vm-panel.log 2>&1

echo "== 4) Kilit kaldırılır (kaldir.sh) =="
bash /opt/tahta-kilit/kaldir.sh --evet >/tmp/4.log 2>&1; RC=$?
dogrula "kaldir.sh rc=0, betik tek başına moda döndü" '[ "$RC" -eq 0 ] && grep -q "tek başına moda döndü" /tmp/4.log'
dogrula "kilit gitti, 99 gitti" '[ ! -e /opt/tahta-kilit ] && [ ! -e "$L99" ]'
dogrula "betiğin otomatik girişi geri geldi (50)" 'grep -q "autologin-user=ogretmen" "$L50"'
dogrula "zamanlayıcı yine yok (güncelleme USB'den)" 'zamanlayici_yok'
D4="$(bash "$ARAC" --durum)"
dogrula "durum: tek-basina, kaynak betik, 2.2.1" '[ "$(alan "$D4" mod)" = tek-basina ] && [ "$(alan "$D4" ayarlar.otomatik_giris_kaynagi)" = betik ] && [ "$(alan "$D4" surum)" = 2.2.1 ]'

printf "%s\n" "$PAROLA" | bash /betik/testler/vm-denetim.sh kaldirildi > /tmp/vm-kaldirildi.log 2>&1
bash /betik/testler/vm-denetim.sh tablo > /tmp/vm-tablo.log 2>&1

echo "== 5) Sonda parola izi =="
dogrula "etapadmin parolası hiçbir dosyada yok (düz ya da base64)" 'parola_yok'
dogrula "--parola-izi temiz" 'bash "$ARAC" --parola-izi >/dev/null 2>&1'
printf "%s\n" "$PAROLA" > /var/tmp/kontrol-izi; dogrula "denetim gerçekten bulur (bilerek bırakılan iz yakalandı)" "! parola_yok"; rm -f /var/tmp/kontrol-izi
echo "--- systemctl çağrıları ---"; cat /var/log/systemctl-taklit.log
echo; echo "Sonuç: $GECTI geçti, $KALDI kaldı."
for i in D1 D2 D3 D4; do echo "$i ${!i}"; done > /tmp/durumlar.txt
[ "$KALDI" -eq 0 ]
