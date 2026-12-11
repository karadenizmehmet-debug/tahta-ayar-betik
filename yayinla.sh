#!/bin/bash
# Tahta Ayar yayınlama aracı. Yayıncının kendi bilgisayarında çalışır (Linux ya da Git Bash).
# © 2026-2027 Mehmet Karadeniz. Tüm hakları saklıdır.
#
# Kullanım (repo klasöründe):
#   bash yayinla.sh --anahtar-uret   -> imza anahtarlarını bir kez üret
#   bash yayinla.sh                  -> tahta-kurulum.sh dosyasını yeni sürüm olarak yayınla
#   bash yayinla.sh --kararliya-al   -> deneme kanalındaki sürümü tüm tahtalara aç
#   bash yayinla.sh --durdur         -> bütün güncellemeleri durdur (acil durum)
#   bash yayinla.sh --devam          -> durdurulan güncellemeleri sürdür
#
# Gizli anahtar repoya asla girmez: varsayılan yeri ~/.tahta-ayar-anahtar
# (TAHTA_ANAHTAR_DIZIN ile değiştirilebilir).

set -euo pipefail
cd "$(dirname "$0")"

ANAHTAR_DIZIN="${TAHTA_ANAHTAR_DIZIN:-$HOME/.tahta-ayar-anahtar}"
GIZLI="$ANAHTAR_DIZIN/gizli.pem"
ACIK="$ANAHTAR_DIZIN/acik.pem"
KAYNAK="tahta-kurulum.sh"
GRUPLAR="chrome firefox varsayilan giris klasor temizlik saat listeler"

etiket() {
  case "$1" in
    chrome) echo "Chrome ayarları (reklam engelleyici, ana sayfa, yer imleri)" ;;
    firefox) echo "Firefox ayarları (reklam engelleyici, ana sayfa, yer imleri)" ;;
    varsayilan) echo "Varsayılan tarayıcı Chrome" ;;
    giris) echo "ogretmen hesabına otomatik giriş (DİKKAT: hata olursa tahta girişte kalır)" ;;
    klasor) echo "Masaüstü Öğretmen Dosyaları klasörü" ;;
    temizlik) echo "Disk temizliği" ;;
    saat) echo "Saat eşitleme" ;;
    listeler) echo "Listeleri (ana sayfa, yer imleri, branşlar) bu sürümdekilerle değiştir" ;;
  esac
}

anahtar_gerekli() {
  if [ ! -f "$GIZLI" ] || [ ! -f "$ACIK" ]; then
    echo "[HATA] İmza anahtarı yok. Önce şunu çalıştır: bash yayinla.sh --anahtar-uret"
    exit 1
  fi
}

imzala() {
  openssl pkeyutl -sign -inkey "$GIZLI" -rawin -in "$1" -out "$1.sig"
  # İmza tahtadakiyle aynı yöntemle hemen denetlenir
  openssl pkeyutl -verify -pubin -inkey "$ACIK" -rawin -in "$1" -sigfile "$1.sig" >/dev/null
}

gonder() {
  git add -A
  git commit -q -m "$1"
  git push -q
  echo "[OK] GitHub'a gönderildi. Pages birkaç dakika içinde güncellenir."
}

# $1 dosya, $2 sürüm, $3 dosya yolu, $4 otomatik gruplar (boşlukla), $5 not
json_yaz() {
  local liste="" g
  for g in $4; do liste="$liste${liste:+, }\"$g\""; done
  cat > "$1" <<EOF
{
  "surum": "$2",
  "dosya": "$3",
  "otomatik": [$liste],
  "not": "$5",
  "durdur": false,
  "tarih": "$(date +%Y-%m-%d)"
}
EOF
}

case "${1:-}" in
  --anahtar-uret)
    if [ -f "$GIZLI" ]; then
      echo "[HATA] Anahtar zaten var: $GIZLI"
      echo "Yeni anahtar üretirsen kurulu tahtalar yeni sürümleri kabul etmez. Üretilmedi."
      exit 1
    fi
    mkdir -p "$ANAHTAR_DIZIN"
    chmod 700 "$ANAHTAR_DIZIN" 2>/dev/null || true
    openssl genpkey -algorithm ed25519 -out "$GIZLI"
    chmod 600 "$GIZLI" 2>/dev/null || true
    openssl pkey -in "$GIZLI" -pubout -out "$ACIK"
    echo "[OK] Anahtarlar üretildi: $ANAHTAR_DIZIN"
    echo
    echo "ÖNEMLİ:"
    echo "  - gizli.pem dosyasını bir USB belleğe yedekle. Kaybedersen tahtalar yeni sürüm kabul etmez,"
    echo "    her tahtaya elle yeni betik kurman gerekir."
    echo "  - gizli.pem dosyasını kimseyle paylaşma, repoya koyma."
    exit 0
    ;;

  --kararliya-al)
    anahtar_gerekli
    git pull -q --rebase
    [ -f deneme.json ] || { echo "[HATA] deneme.json yok."; exit 1; }
    DOSYA="$(sed -n 's/^ *"dosya": "\(.*\)",$/\1/p' deneme.json)"
    S="$(sed -n 's/^ *"surum": "\(.*\)",$/\1/p' deneme.json)"
    cp deneme.json surum.json
    cp deneme.json.sig surum.json.sig
    mkdir -p indir
    cp "$DOSYA" indir/tahta-kurulum.sh
    gonder "Sürüm $S kararlı kanala alındı"
    exit 0
    ;;

  --durdur|--devam)
    anahtar_gerekli
    git pull -q --rebase
    if [ "$1" = "--durdur" ]; then ESKI=false; YENI=true; else ESKI=true; YENI=false; fi
    for f in surum.json deneme.json; do
      [ -f "$f" ] || continue
      sed -i "s/\"durdur\": $ESKI/\"durdur\": $YENI/" "$f"
      imzala "$f"
    done
    if [ "$YENI" = true ]; then
      gonder "Güncellemeler durduruldu"
    else
      gonder "Güncellemeler sürdürüldü"
    fi
    exit 0
    ;;

  "") ;;
  *) echo "Bilinmeyen seçenek: $1"; exit 1 ;;
esac

# ================= Yeni sürüm yayınla =================
anahtar_gerekli
git pull -q --rebase

# 2.1.0'dan beri betik parola saklamaz. Eski bir kopyadan parola satırı gelirse yayınlanmaz.
if grep -qE "^ETAP_PAROLA_KAYIT='[^']+'" "$KAYNAK"; then
  echo "[HATA] $KAYNAK içinde kayıtlı bir parola var. Repo herkese açık, yayınlanmadı."
  echo "Parola satırını silip tekrar dene."
  exit 1
fi

ESKI="$(sed -n 's/^SURUM="\(.*\)"$/\1/p' "$KAYNAK" | head -1)"
if [ -f "surumler/tahta-kurulum-$ESKI.sh" ]; then
  ONERI="$(echo "$ESKI" | awk -F. -v OFS=. '{ $NF = $NF + 1; print }')"
else
  ONERI="$ESKI"
fi
read -rp "Yeni sürüm numarası [$ONERI]: " S
S="${S:-$ONERI}"
if ! [[ "$S" =~ ^[0-9]+(\.[0-9]+)*$ ]]; then
  echo "[HATA] Sürüm yalnızca rakam ve nokta olmalı (ör. 2.0.1)."
  exit 1
fi
if [ -f "surumler/tahta-kurulum-$S.sh" ]; then
  echo "[HATA] $S daha önce yayınlanmış. Daha büyük bir numara ver."
  exit 1
fi

# Sürüm numarası ve açık anahtar betiğe yazılır
sed -i "s/^SURUM=\".*\"$/SURUM=\"$S\"/" "$KAYNAK"
ANAHTAR_METNI="$(tr -d '\r' < "$ACIK")" awk '
  /^# >>> ACIK_ANAHTAR >>>$/ { print; print "ACIK_ANAHTAR='\''" ENVIRON["ANAHTAR_METNI"] "'\''"; atla = 1; next }
  /^# <<< ACIK_ANAHTAR <<<$/ { atla = 0 }
  !atla { print }
' "$KAYNAK" > "$KAYNAK.yeni"
mv -f "$KAYNAK.yeni" "$KAYNAK"

bash -n "$KAYNAK"
SAGLIK="$(bash "$KAYNAK" --saglik | tail -1)"
if [ "$SAGLIK" != "$S" ]; then
  echo "[HATA] Sağlık denetimi geçmedi (beklenen $S, gelen $SAGLIK)."
  exit 1
fi

echo
echo "Kanal:"
echo "  1) Deneme  - yalnızca kanalı 'Deneme' olan tahtalar alır"
echo "  2) Kararlı - bütün tahtalar alır"
read -rp "Seçim [1]: " K
case "${K:-1}" in
  1) KANAL=deneme ;;
  2) KANAL=kararli ;;
  *) echo "[HATA] 1 ya da 2 yaz."; exit 1 ;;
esac

echo
echo "Tahtalar bu sürümü kurunca hangi ayarlar kendiliğinden uygulansın?"
echo "(Tahta yeniden açılırken, giriş ekranından önce uygulanır. Seçmediklerin için tahtada Kur'a basman gerekir.)"
SECILEN=""
for g in $GRUPLAR; do
  read -rp "  $(etiket "$g")? (e/H): " C
  case "$C" in [eEyY]*) SECILEN="$SECILEN $g" ;; esac
done

echo
read -rp "Kısa not (bu sürümde ne değişti): " NOTU
NOTU="$(printf '%s' "$NOTU" | tr -d '"\\')"

DOSYA="surumler/tahta-kurulum-$S.sh"
mkdir -p surumler
cp "$KAYNAK" "$DOSYA"
imzala "$DOSYA"

if [ "$KANAL" = "deneme" ]; then
  json_yaz deneme.json "$S" "$DOSYA" "$SECILEN" "$NOTU"
  imzala deneme.json
else
  json_yaz surum.json "$S" "$DOSYA" "$SECILEN" "$NOTU"
  imzala surum.json
  # Deneme tahtaları kararlı sürümün gerisinde kalmasın
  cp surum.json deneme.json
  cp surum.json.sig deneme.json.sig
  mkdir -p indir
  cp "$DOSYA" indir/tahta-kurulum.sh
fi

echo
echo "Sürüm: $S | Kanal: $KANAL | Otomatik:${SECILEN:- yok}"
read -rp "Gönderilsin mi? (e/H): " C
case "$C" in
  [eEyY]*) gonder "Sürüm $S ($KANAL)" ;;
  *) echo "Gönderilmedi. Dosyalar hazır, 'git status' ile bakabilirsin." ;;
esac
