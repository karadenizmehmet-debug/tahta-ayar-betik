#!/bin/bash
# Tahta Ayar · panel yolu ve mod algılama testi (sahte kök dizinde)
# Kullanım: sudo bash testler/panel-modu.sh
#   Sistem dosyalarına yazmaz; yalnız kayıt dosyasına (/var/log/tahta-kurulum.log) ekler.
# © 2026-2027 Mehmet Karadeniz
set -u
BETIK="$(cd "$(dirname "$0")/.." && pwd)/tahta-kurulum.sh"
[ "$(id -u)" -eq 0 ] || { echo "root gerekir: sudo bash $0"; exit 1; }
KOK="$(mktemp -d)"
trap '[ -n "${TUT:-}" ] || rm -rf "$KOK"' EXIT
export TAHTA_TEST_KOK="$KOK"
GECTI=0; KALDI=0
dogrula() { if eval "$2"; then echo "  [GEÇTİ] $1"; GECTI=$((GECTI+1)); else echo "  [KALDI] $1"; KALDI=$((KALDI+1)); fi; }
# JSON alanı: alan "a.b" -> değer (yoksa boş)
alan() { python3 -c 'import json,sys
v=json.loads(sys.argv[1])
for k in sys.argv[2].split("."): v=v.get(k) if isinstance(v,dict) else None
print("" if v is None else (json.dumps(v,ensure_ascii=False) if isinstance(v,(list,dict,bool)) else v))' "$1" "$2"; }
tek_satir_json() { [ "$(printf '%s\n' "$1" | wc -l)" -eq 1 ] && python3 -c 'import json,sys; json.loads(sys.argv[1])' "$1" 2>/dev/null; }

echo "== 1) --durum: salt okunur, root gerekmez =="
CIKTI="$(setpriv --reuid=65534 --regid=65534 --clear-groups bash "$BETIK" --durum 2>&1)"; RC=$?
dogrula "root olmadan çalıştı (rc=0)" '[ "$RC" -eq 0 ]'
dogrula "tek satır geçerli JSON" 'tek_satir_json "$CIKTI"'
dogrula "mod tek-basina (kilit yok)" '[ "$(alan "$CIKTI" mod)" = tek-basina ]'
dogrula "sürüm alanı var" '[ -n "$(alan "$CIKTI" surum)" ]'
mkdir -p "$KOK/opt/tahta-kilit"
CIKTI="$(bash "$BETIK" --durum)"
dogrula "mod yonetilen (/opt/tahta-kilit var)" '[ "$(alan "$CIKTI" mod)" = yonetilen ]'
rmdir "$KOK/opt/tahta-kilit"

echo "== 2) --esitle: yönetilen modda eski kalıntılar silinir =="
mkdir -p "$KOK/etc/lightdm/lightdm.conf.d" "$KOK/etc/systemd/system" "$KOK/var/lib/tahta-kurulum" "$KOK/opt/tahta-kilit"
L50="$KOK/etc/lightdm/lightdm.conf.d/50-tahta-otomatik-giris.conf"
L99="$KOK/etc/lightdm/lightdm.conf.d/99-tahta-kilit.conf"
printf '[Seat:*]\nautologin-user=ogretmen\n' > "$L50"
printf '[Seat:*]\nautologin-user=ogretmen\n' > "$L99"
for f in tahta-ayar-guncelle.timer tahta-ayar-guncelle.service tahta-ayar-uygula.service; do : > "$KOK/etc/systemd/system/$f"; done
echo chrome > "$KOK/var/lib/tahta-kurulum/bekleyen-ayar"
CIKTI="$(bash "$BETIK" --durum)"
dogrula "durum eski zamanlayıcıyı görüyor" '[ "$(alan "$CIKTI" ayarlar.eski_zamanlayici)" = true ]'
CIKTI="$(bash "$BETIK" --esitle=panel)"; RC=$?
dogrula "rc=0, tek satır JSON" '[ "$RC" -eq 0 ] && tek_satir_json "$CIKTI"'
dogrula "sonuc tamam" '[ "$(alan "$CIKTI" sonuc)" = tamam ]'
dogrula "betiğin 50 dosyası silindi" '[ ! -e "$L50" ]'
dogrula "kilidin 99 dosyası duruyor" '[ -e "$L99" ]'
dogrula "zamanlayıcı ve servisler silindi" '! ls "$KOK"/etc/systemd/system/tahta-ayar-* >/dev/null 2>&1'
dogrula "bekleyen ayar işareti silindi" '[ ! -e "$KOK/var/lib/tahta-kurulum/bekleyen-ayar" ]'
dogrula "kurulum yolu panel kaydedildi" '[ "$(cat "$KOK/var/lib/tahta-kurulum/kurulum-yolu")" = panel ]'
CIKTI="$(bash "$BETIK" --durum)"
dogrula "durum: kurulum_yolu panel" '[ "$(alan "$CIKTI" kurulum_yolu)" = panel ]'
dogrula "durum: otomatik giriş kaynağı kilit" '[ "$(alan "$CIKTI" ayarlar.otomatik_giris_kaynagi)" = kilit ]'
dogrula "durum: son uygulama esitle" '[ "$(alan "$CIKTI" son_uygulama.islem)" = esitle ]'

echo "== 3) --esitle: tek başına modda betiğin otomatik girişi kalır =="
rm -rf "$KOK/opt/tahta-kilit" "$L99"
printf '[Seat:*]\nautologin-user=ogretmen\n' > "$L50"
CIKTI="$(bash "$BETIK" --esitle)"
dogrula "sonuc tamam" '[ "$(alan "$CIKTI" sonuc)" = tamam ]'
dogrula "50 dosyası duruyor" '[ -e "$L50" ]'
CIKTI="$(bash "$BETIK" --durum)"
dogrula "durum: kaynak betik" '[ "$(alan "$CIKTI" ayarlar.otomatik_giris_kaynagi)" = betik ]'

echo "== 4) Geçersiz seçenekler JSON hata verir =="
for a in --sifirla=her-sey --sifirla=secili: --sifirla=secili:chrome,saat --esitle=uzaktan; do
  CIKTI="$(bash "$BETIK" "$a")"; RC=$?
  dogrula "$a -> rc=1, sonuc hata" '[ "$RC" -eq 1 ] && [ "$(alan "$CIKTI" sonuc)" = hata ]'
done

echo "== 5) Yer imi doğrulaması (panel JSON) =="
UZUN="$(python3 -c 'import json; print(json.dumps([{"ad":"A%d"%i,"url":"https://a.example/%d"%i} for i in range(31)]))')"
UZUN_AD="$(python3 -c 'import json; print(json.dumps([{"ad":"x"*61,"url":"https://a.example"}]))')"
while IFS= read -r ornek; do
  CIKTI="$(bash "$BETIK" --yer-imleri="$ornek")"; RC=$?
  dogrula "reddedildi: ${ornek:0:50}" '[ "$RC" -eq 1 ] && [ "$(alan "$CIKTI" sonuc)" = hata ] && [ -n "$(alan "$CIKTI" hatalar)" ]'
done <<ORNEKLER
[{"ad":"EBA","url":"http://www.eba.gov.tr"}]
[{"ad":"EBA","url":"javascript:alert(1)"}]
[{"ad":"EBA","url":"https://www.eba.gov.tr x"}]
[{"ad":"EBA","url":"https://a.example/\$(id)'"}]
[{"ad":"E|BA","url":"https://www.eba.gov.tr"}]
[{"ad":"","url":"https://www.eba.gov.tr"}]
[{"ad":"EBA","url":"https://www.eba.gov.tr","komut":"rm"}]
[{"ad":"EBA"}]
{"ad":"EBA","url":"https://www.eba.gov.tr"}
[bozuk
$UZUN
$UZUN_AD
ORNEKLER
printf 'EBA|https://www.eba.gov.tr\n' > "$KOK/imler.txt"
CIKTI="$(bash "$BETIK" --yer-imleri="@$KOK/imler.txt")"; RC=$?
dogrula "panelde düz metin liste reddedildi" '[ "$RC" -eq 1 ] && [ "$(alan "$CIKTI" sonuc)" = hata ]'

echo "== 6) --uygula: beyaz liste dışındaki adımlar ve tahta adı atlanır =="
CIKTI="$(bash "$BETIK" --uygula --adimlar=guncelle,giris,oto --tahta-adi=deneme)"; RC=$?
dogrula "rc=0, tek satır JSON" '[ "$RC" -eq 0 ] && tek_satir_json "$CIKTI"'
dogrula "islem uygula" '[ "$(alan "$CIKTI" islem)" = uygula ]'
dogrula "hiçbir adım çalışmadı" '[ "$(alan "$CIKTI" adimlar)" = "[]" ]'
dogrula "uyarıda atlanan adımlar" 'alan "$CIKTI" uyarilar | grep -q "guncelle" && alan "$CIKTI" uyarilar | grep -q "oto"'
dogrula "uyarıda tahta adı" 'alan "$CIKTI" uyarilar | grep -q "Tahta adı"'
dogrula "hostname değişmedi" '[ "$(hostname)" != deneme ]'
dogrula "son-uygulama.json yazıldı" '[ "$(alan "$(cat "$KOK/var/lib/tahta-kurulum/son-uygulama.json")" islem)" = uygula ]'

echo "== 7) --sistem-guncelle: yalnız Pardus/ETAP güncellemesi (sahte apt) =="
SAHTE="$KOK/sahte-bin"; mkdir -p "$SAHTE"
cat > "$SAHTE/apt-get" <<'E'
#!/bin/bash
echo "apt-get $*" >> "$SAHTE_GUNLUK"
case " $* " in *" -s "*) case "$SENARYO" in
  normal) echo "Inst linux-image-6.1.0-99 (x)"; echo "Inst eta-ornek (y)" ;;
  tehlike) echo "Inst foo (x)"; echo "Remv lightdm [1]" ;; esac ;; esac
exit 0
E
printf '#!/bin/bash\nexit 0\n' > "$SAHTE/dpkg"; chmod +x "$SAHTE"/*
export SAHTE_GUNLUK="$KOK/apt.log"
: > "$SAHTE_GUNLUK"
CIKTI="$(PATH="$SAHTE:$PATH" SENARYO=normal bash "$BETIK" --sistem-guncelle)"; RC=$?
dogrula "rc=0, tek satır JSON" '[ "$RC" -eq 0 ] && tek_satir_json "$CIKTI"'
dogrula "islem sistem-guncelle" '[ "$(alan "$CIKTI" islem)" = sistem-guncelle ]'
dogrula "adımlar yalnız guncelle" '[ "$(alan "$CIKTI" adimlar)" = "[\"guncelle\"]" ]'
dogrula "paket_sayisi 2" '[ "$(alan "$CIKTI" paket_sayisi)" = 2 ]'
dogrula "yeniden_baslat alanı var" '[ -n "$(alan "$CIKTI" yeniden_baslat)" ]'
dogrula "full-upgrade çalıştı" 'grep -v " -s " "$SAHTE_GUNLUK" | grep -q " full-upgrade"'
: > "$SAHTE_GUNLUK"
CIKTI="$(PATH="$SAHTE:$PATH" SENARYO=tehlike bash "$BETIK" --sistem-guncelle)"; RC=$?
dogrula "lightdm kaldırılacaksa: uyarı" '[ "$(alan "$CIKTI" sonuc)" = uyari ] && alan "$CIKTI" uyarilar | grep -q lightdm'
dogrula "lightdm kaldırılacaksa: full-upgrade yok, upgrade var" '! grep -v " -s " "$SAHTE_GUNLUK" | grep -q full-upgrade && grep -q " upgrade" "$SAHTE_GUNLUK"'
: > "$SAHTE_GUNLUK"
CIKTI="$(PATH="$SAHTE:$PATH" SENARYO=yok bash "$BETIK" --sistem-guncelle --guncellemesiz)"; RC=$?
dogrula "güncel: tamam, paket_sayisi 0" '[ "$(alan "$CIKTI" sonuc)" = tamam ] && [ "$(alan "$CIKTI" paket_sayisi)" = 0 ]'
: > "$SAHTE_GUNLUK"
# 2.8.4: güncelleme yokken kısa sürer; takılan depo ya da flatpak işi bekletmez
cat > "$SAHTE/flatpak" <<'E2'
#!/bin/bash
echo "flatpak $*" >> "$SAHTE_GUNLUK"
case "$1" in list) echo org.ornek ;; remote-ls) [ "${FP:-}" = var ] && echo org.ornek; [ "${FP:-}" = takili ] && exec sleep 60 ;; esac
exit 0
E2
chmod +x "$SAHTE/flatpak"
CIKTI="$(PATH="$SAHTE:$PATH" SENARYO=yok bash "$BETIK" --sistem-guncelle)"
dogrula "flatpak güncellemesi yoksa flatpak update çalışmaz" '! grep -q "^flatpak update" "$SAHTE_GUNLUK" && [ "$(alan "$CIKTI" sonuc)" = tamam ]'
CIKTI="$(PATH="$SAHTE:$PATH" SENARYO=yok FP=var bash "$BETIK" --sistem-guncelle)"
dogrula "flatpak güncellemesi varsa kurulur" 'grep -q "^flatpak update" "$SAHTE_GUNLUK"'
: > "$SAHTE_GUNLUK"
BAS=$(date +%s); CIKTI="$(PATH="$SAHTE:$PATH" SENARYO=yok FP=takili TAHTA_TEST_AG_SURE=2 bash "$BETIK" --sistem-guncelle)"; SURE=$(( $(date +%s) - BAS ))
dogrula "flatpak sunucusu yanıt vermezse iş takılmaz ($SURE sn)" '[ "$SURE" -lt 20 ] && ! grep -q "^flatpak update" "$SAHTE_GUNLUK" && [ "$(alan "$CIKTI" sonuc)" = uyari ]'
sed -i '2i case " $* " in *" update "*) [ "$SENARYO" = takili ] \&\& exec sleep 60 ;; esac' "$SAHTE/apt-get"
BAS=$(date +%s); CIKTI="$(PATH="$SAHTE:$PATH" SENARYO=takili TAHTA_TEST_AG_SURE=2 bash "$BETIK" --sistem-guncelle)"; SURE=$(( $(date +%s) - BAS ))
dogrula "Pardus deposu yanıt vermezse iş takılmaz ($SURE sn)" '[ "$SURE" -lt 20 ] && [ "$(alan "$CIKTI" sonuc)" = uyari ]'
cp "$SAHTE/apt-get" "$KOK/apt-eski"
sed -i '2i case " $* " in *" update "*) sleep 3 ;; esac' "$SAHTE/apt-get"; sed -i '2i [ "$1" = remote-ls ] && sleep 3' "$SAHTE/flatpak"
BAS=$(date +%s%N); CIKTI="$(PATH="$SAHTE:$PATH" SENARYO=yok bash "$BETIK" --sistem-guncelle)"; SURE=$(( ($(date +%s%N) - BAS) / 1000000 ))
dogrula "Pardus ve Flatpak denetimi aynı anda ($SURE ms, 2.8.6)" '[ "$SURE" -lt 5000 ] && [ "$(alan "$CIKTI" sonuc)" = tamam ]'
cp "$KOK/apt-eski" "$SAHTE/apt-get"
rm -f "$SAHTE/flatpak"; : > "$SAHTE_GUNLUK"
dogrula "--uygula güncelleme yapmaz" 'CIKTI="$(PATH="$SAHTE:$PATH" SENARYO=normal bash "$BETIK" --uygula --adimlar=saat)"; [ -z "$(alan "$CIKTI" paket_sayisi)" ] && ! grep -q apt-get "$SAHTE_GUNLUK"'

echo "== Parola taraması: panel işlerinde yalnız bir kez (2.8.5) =="
mkdir -p "$KOK/home/ogretmen" "$KOK/tmp"; rm -f "$KOK/var/lib/tahta-kurulum/parola-tarandi"
cat > "$SAHTE/find" <<'E3'
#!/bin/bash
case "$1" in */home) echo tarama >> "$SAHTE_GUNLUK" ;; esac
exec /usr/bin/find "$@"
E3
chmod +x "$SAHTE/find"
tarama() { grep -c '^tarama' "$SAHTE_GUNLUK"; }
: > "$SAHTE_GUNLUK"; PATH="$SAHTE:$PATH" bash "$BETIK" --uygula --adimlar=saat >/dev/null
dogrula "ilk iş evleri bir kez tarar" '[ "$(tarama)" = 1 ]'
: > "$SAHTE_GUNLUK"; printf x > "$KOK/tmp/tahta-p-eski"
CIKTI="$(PATH="$SAHTE:$PATH" bash "$BETIK" --uygula --adimlar=saat)"
dogrula "sonraki iş evleri taramaz" '[ "$(tarama)" = 0 ] && tek_satir_json "$CIKTI"'
dogrula "geçici parola dosyası yine silinir" '[ ! -e "$KOK/tmp/tahta-p-eski" ]'
printf "#!/bin/bash\nETAP_PAROLA_KAYIT='YWJj'\n" > "$KOK/home/ogretmen/eski.sh"
: > "$SAHTE_GUNLUK"; PATH="$SAHTE:$PATH" bash "$BETIK" --temizle >/dev/null
dogrula "elle temizlik her zaman tarar, bulunca yeniden denetler" '[ "$(tarama)" = 2 ] && ! grep -q YWJj "$KOK/home/ogretmen/eski.sh"'
rm -f "$SAHTE/find"

echo
echo "Sonuç: $GECTI geçti, $KALDI kaldı."
[ "$KALDI" -eq 0 ]
