#!/bin/bash
# Pardus / ETAP akıllı tahta kurulum sonrası tek tık ayar betiği
# © 2026-2027 Mehmet Karadeniz. Tüm hakları saklıdır.
SURUM="2.31.1"
# Hedef: Pardus ETAP 23.x, LightDM giriş ekranı
#
# Kullanım:
#   bash tahta-kurulum.sh                         -> arayüz açılır (ekran varsa)
#   bash tahta-kurulum.sh --kur                   -> arayüzsüz kur (ogretmen, Google ana sayfa)
#   bash tahta-kurulum.sh --kur ogretmen https://...  -> farklı kullanıcı / ana sayfa
#   bash tahta-kurulum.sh --kur --guncellemesiz   -> sistem güncellemesini atla
#   bash tahta-kurulum.sh --kur --adimlar=chrome,firefox,saat  -> yalnızca seçilen adımlar
#        (adımlar: guncelle chrome firefox varsayilan klasor temizlik saat kayit oto)
#   bash tahta-kurulum.sh --kur --tahta-adi=tahta-6a  -> tahta adını değiştir
#   bash tahta-kurulum.sh --sifirla               -> sadece bu betiğin ayarlarını geri al
#   bash tahta-kurulum.sh --kaldir                -> 2.7.0: ayarları geri al ve aracı tahtadan tamamen kaldır
#                                                    (kilit kurulu olsa da; uzaktan yönetim servisleri ve uzak.json dahil)
#   bash tahta-kurulum.sh --fabrika               -> bu betiğin ayarları + masaüstü/görev
#                                                    çubuğu ayarları ilk haline (yeniden başlatınca)
#   bash tahta-kurulum.sh --duzen=kaydet          -> 2.12.0: ogretmen masaüstünün şimdiki simge düzenini kaydet,
#                                                    her oturum açılışında geri yükle (kaydet-cubuk: görev çubuğuyla)
#   bash tahta-kurulum.sh --duzen=sil             -> masaüstü düzenini sabitlemeyi bırak
#   bash tahta-kurulum.sh --oto-giris=ac|kapat    -> 2.15.0: yalnız otomatik oturum açmayı aç ya da kapat (öteki ayarlar kalır)
#   bash tahta-kurulum.sh --guncelle              -> yeni sürüm varsa indir, imzasını denetle, kur
#   bash tahta-kurulum.sh --geri-al               -> kurulu aracı önceki sürüme döndür
#   bash tahta-kurulum.sh --kanal=deneme|kararli  -> güncelleme kanalını seç
#   bash tahta-kurulum.sh --saglik                -> betik sağlam mı (sürümü yazar)
#   bash tahta-kurulum.sh --temizle | --parola-izi -> eski sürümlerin parola izleri (2.1.0)
#
# Panel yolu (kilit uygulamasının root yardımcısı çağırır, 2.2.0). Çıktı tek satır JSON:
#   tahta-ayar --uygula [--adimlar=chrome,firefox,varsayilan,klasor,temizlik,saat]
#   tahta-ayar --yer-imleri='[{"ad":"EBA","url":"https://www.eba.gov.tr"}]'  (ya da =@dosya)
#   tahta-ayar --duzen-al=@dosya                  -> 2.13.0: panelden gelen masaüstü düzeni (simge adları ve yerleri)
#   tahta-ayar --oto-giris-panel=ac|kapat         -> 2.15.0: aynısı, panelin imzalı paketinden (kilitsiz tahta)
#   tahta-ayar --durum                            -> salt okunur, root gerekmez
#   tahta-ayar --sifirla=betik | --sifirla=fabrika
#   tahta-ayar --sifirla=secili:chrome,firefox,varsayilan,duzen   -> 2.20.0: yalnız seçilenler geri alınır
#   tahta-ayar --cek                             -> kilitsiz okul (2.5.0): panelin imzalı okul paketini
#                                                   Firestore'dan okur, yeniyse bir kez uygular, sonucu yazar.
#                                                   2.6.0: ardından bu tahtaya özel paketi (betikPaket/<okul>--<tahta>)
#                                                   aynı biçimde uygular; çakışan ayarda tahtanınki kalır.
#                                                   Açılışta tahta-ayar-cek.service çağırır (kilit kuruluysa çalışmaz).
#   tahta-ayar --dinle                           -> 2.7.0: panelin "zilini" bekler (tahta-ayar-dinle.service). Panel paketi
#                                                   gönderince yedek hattan (ppng.io) "cek" gelir; tahta hemen --cek çalıştırır.
#                                                   Zil yalnız tetikler, güvenlik imzalı Firestore paketindedir.
#                                                   2.9.0: uzaktan başlatma (Wake-on-LAN) ayarı ve imzalı "wol" zili de burada.
#                                                   2.10.0: imzalı "guc" zili tahtayı kapatır ya da yeniden başlatır.
#   tahta-ayar --sogutma-testi                   -> 2.24.0: işlemciyi 14 sn yükler, sıcaklığın nasıl yükselip düştüğünü tek satır JSON yazar
#   tahta-ayar --saglik-rapor                    -> 2.21.0: tahtayı ölçer, son 7 günün takılmalarıyla tek satır JSON yazar
#   tahta-ayar --guc=kapat|yeniden-baslat        -> 2.10.0: ekranda geri sayar, süre dolunca kapatır / yeniden başlatır
#   tahta-ayar --guc=kilit-kur                   -> 2.11.0: geri sayar, tahtada bekleyen paketten (depo) Kilit-Pano'yu kurar
#   tahta-ayar --servis-esitle                   -> 2.7.0: uzaktan yönetim servislerini düzeltir (betik yenilenince)
#   tahta-ayar --sistem-guncelle                 -> yalnız Pardus/ETAP güncellemesi (2.4.0); JSON'da
#                                                   paket_sayisi ve yeniden_baslat alanları
#   Panel yolunda tahta adı (hostname) ve araç kurulumu yapılmaz. Sistem güncellemesi yalnız
#   --sistem-guncelle ile, başka adımla karışmadan yapılır.
#
# İki mod (2.2.0), kendiliğinden algılanır, sorulmaz:
#   Yönetilen  : /opt/tahta-kilit var. Otomatik girişi kilit yapar (99-tahta-kilit.conf),
#                betik 50-... dosyası yazmaz. Betik yalnız panelden güncellenir.
#   Tek başına : kilit yok. Betik USB'den arayüzle kurulur, otomatik girişi kendisi ayarlar,
#                güncelleme USB'den yapılır.
#   Güncelleme zamanlayıcısı iki modda da yoktur. Eski kurulumlarda silinir.
#   bash tahta-kurulum.sh --esitle[=panel|usb]   -> moda göre otomatik girişi düzelt (JSON).
#     Kilit kurulunca ve kaldırılınca kilit bunu çağırır. =panel/=usb kurulum yolunu kaydeder.
#
# Kurulumda yapılanlar (tüm kullanıcılar için):
#   - Önce Pardus/ETAP güncellemeleri: apt full-upgrade + flatpak (2.3.0, isteğe bağlı)
#   - Chrome/Chromium: uBlock Origin Lite, ana sayfa düğmesi + adresi, yer imleri doğrudan çubukta
#   - Firefox: uBlock Origin, ana sayfa, yer imleri doğrudan çubukta
#   - ogretmen masaüstüne "Öğretmen Dosyaları" klasörü ve branş klasörleri
#   - Varsayılan tarayıcı Chrome
#   - Bakım: disk temizliği, saat eşitleme, kayıt dosyası (/var/log/tahta-kurulum.log), tahta adı

set -u

# ---------- Güncelleme ----------
# Önce GitHub Pages, erişilemezse raw.githubusercontent denenir.
GUNCELLEME_ADRESLERI="https://karadenizmehmet-debug.github.io/tahta-ayar-betik https://raw.githubusercontent.com/karadenizmehmet-debug/tahta-ayar-betik/main"
KURULU_YOL="/usr/local/bin/tahta-ayar"
AYAR_DIZIN="/etc/tahta-ayar"
# Güncellemelerin imzasını doğrulayan açık anahtar. yayinla.sh doldurur.
# >>> ACIK_ANAHTAR >>>
ACIK_ANAHTAR=''
# <<< ACIK_ANAHTAR <<<

# ---------- Uzaktan yönetim: kilitsiz okul (2.5.0) ----------
# Panelin "Betikli okul" sayfasından indirilen betikte dolu gelir (okul kimliği ve panelin açık anahtarı;
# ikisi de gizli değil). "Aracı tahtaya kur" ile /etc/tahta-ayar/uzak.json'a yazılır ve açılış servisi kurulur.
# >>> UZAK >>>
UZAK_OKUL=''
UZAK_ANAHTAR=''
# <<< UZAK <<<

# ---------- Yönetici parolası ----------
# 2.1.0'dan beri parola hiçbir dosyaya yazılmaz. Arayüz parolayı yalnız bellekte tutar
# ve betiğe --parola-stdin ile standart girdiden verir (komut satırında görünmez).
# Eski sürümlerin bıraktığı parola izlerini --temizle siler, --parola-izi denetler.
ETAP_PAROLA=""
# Yönetici hesabının adı (ogretmen hesabında sudo yoksa su ile bu hesaba geçilir)
ETAP_ADMIN='etapadmin'

# ---------- Listeler ----------
# Arayüzde "Kaydet" ya da "Kur" denince bu bölüm kendiliğinden güncellenir.
# Böylece listeler betikle birlikte taşınır (USB, Paylaş).
KLASOR_ADI="Öğretmen Dosyaları"
# >>> LISTELER >>>
ANASAYFA_VARSAYILAN='https://www.google.com'
# Yer imi çubuğuna eklenecek siteler (Ad|Adres)
YER_IMLERI='EBA|https://www.eba.gov.tr
YouTube|https://www.youtube.com
MEBİ|https://mebi.eba.gov.tr'

# Masaüstü "Öğretmen Dosyaları" içindeki branş klasörleri
BRANSLAR='Türkçe
Matematik
Fen Bilimleri
Sosyal Bilgiler
TC İnkılap Tarihi ve Atatürkçülük
İngilizce
Arapça
Din Kültürü ve Ahlak Bilgisi
Kuran-ı Kerim
Peygamberimizin Hayatı
Temel Dini Bilgiler
Bilişim Teknolojileri ve Yazılım
Teknoloji ve Tasarım
Görsel Sanatlar
Müzik
Beden Eğitimi ve Spor
Rehberlik'
# <<< LISTELER <<<

# ================= ARAYÜZ =================
# Parametresiz çalıştırılınca ve ekran varsa GTK arayüzü açılır.
# Arayüz normal kullanıcıyla çalışır, işlemleri bu betiği parametreyle çağırarak yapar.
GUI_KOD="$(cat <<'PY'
import json, os, re, shutil, socket, subprocess, sys, tempfile, threading, time, weakref
import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, Gdk, GdkPixbuf, GLib, Pango

(BETIK, SURUM, BETIK_IMLER, BETIK_BRANS, KLASOR_ADI, BETIK_ANASAYFA,
 ETAP_ADMIN, ADRESLER, KURULU_YOL, AYAR_DIZIN) = sys.argv[1:11]
ADRESLER = ADRESLER.split()
DURUM_DIZIN = "/var/lib/tahta-kurulum"
# Panelin bu tahtaya verdiği ad (2.8.0, kilitsiz tahtada --cek yazar)
PANEL_AD_DOSYA = os.path.join(DURUM_DIZIN, "panel-ad.json")
DUZEN_DOSYA = os.path.join(DURUM_DIZIN, "masaustu-duzeni.json")
# Betiğin otomatik giriş dosyası (kilitsiz tahta)
OTO_GIRIS_DOSYA = "/etc/lightdm/lightdm.conf.d/50-tahta-otomatik-giris.conf"
# Betiğe yazılamazsa (salt okunur yer) listeler buraya yedeklenir
AYAR_DOSYA = os.path.expanduser("~/.config/tahta-ayar/listeler.json")
SECIM_DOSYA = os.path.expanduser("~/.config/tahta-ayar/secimler.json")

# (anahtar, etiket, açıklama, varsayılan olarak seçili mi)
ADIMLAR = [
    ("guncelle", "Pardus/ETAP güncellemeleri", "Birkaç dakika sürebilir", True),
    ("chrome", "Chrome ayarları", "Reklam engelleyici, ana sayfa, yer imleri", True),
    ("firefox", "Firefox ayarları", "Reklam engelleyici, ana sayfa, yer imleri", True),
    ("varsayilan", "Varsayılan tarayıcı Chrome", "Bağlantılar Chrome'da açılır", True),
    ("giris", "Otomatik giriş", "Kilit kuruluysa kilit yapar" if os.path.isdir("/opt/tahta-kilit") else "Tahta ogretmen hesabıyla açılır", True),
    ("klasor", "Öğretmen Dosyaları klasörü", "Masaüstünde branş klasörleriyle", True),
    ("temizlik", "Disk temizliği", "Çöp kutusu, önbellek, eski kayıtlar", True),
    ("saat", "Saat eşitleme", "Saati internetten ayarlar", True),
    ("kayit", "Kayıt dosyası", "/var/log/tahta-kurulum.log", True),
    ("oto", "Aracı tahtaya kur", "etapadmin menüsünde görünür", True),
]
# Durum sayfasında satırların grubu (listede olmayan: "Araç ve bakım")
DURUM_GRUP = {a: "Tahta" for a in ("Tahta adı", "Bilgisayar adı", "Sistem", "IP adresi", "Boş disk", "Saat", "İnternet (EBA)", "Oturum açan kullanıcı", "Mod")}
DURUM_GRUP.update({a: "Ayarlar" for a in ("Chrome ayarları", "Chromium ayarları", "Firefox ayarları", "Otomatik giriş", KLASOR_ADI,
                                          "Varsayılan tarayıcı", "Saat eşitleme")})
TR_HARF = str.maketrans("çğıöşüÇĞİÖŞÜ", "cgiosuCGIOSU")


def tahta_adi_duzelt(metin):
    """Türkçe harfleri ve boşlukları ağ adına uygun hale getirir: '6/A Sınıfı' -> '6-a-sinifi'."""
    a = metin.strip().translate(TR_HARF).lower()
    a = re.sub(r"[^a-z0-9-]+", "-", a)
    a = re.sub(r"-+", "-", a).strip("-")
    return a[:63].strip("-")

# "Varsayılana dön" için ilk listeler
FABRIKA_ANASAYFA = "https://www.google.com"
FABRIKA_IMLER = """EBA|https://www.eba.gov.tr
YouTube|https://www.youtube.com
MEBİ|https://mebi.eba.gov.tr"""
FABRIKA_BRANS = """Türkçe
Matematik
Fen Bilimleri
Sosyal Bilgiler
TC İnkılap Tarihi ve Atatürkçülük
İngilizce
Arapça
Din Kültürü ve Ahlak Bilgisi
Kuran-ı Kerim
Peygamberimizin Hayatı
Temel Dini Bilgiler
Bilişim Teknolojileri ve Yazılım
Teknoloji ve Tasarım
Görsel Sanatlar
Müzik
Beden Eğitimi ve Spor
Rehberlik"""


def kabuk_tirnak(metin):
    return "'" + metin.replace("'", "'\\''") + "'"


def blok_degistir(ad, satirlar):
    """Betikteki '# >>> AD >>>' bölümünü verilen satırlarla değiştirir. Hata olursa istisna fırlatır."""
    with open(BETIK, encoding="utf-8") as f:
        metin = f.read()
    m = re.search(r"^# >>> %s >>>\n.*?^# <<< %s <<<$" % (ad, ad), metin, re.S | re.M)
    if not m:
        raise RuntimeError("betikte %s bölümü bulunamadı" % ad)
    blok = "\n".join(["# >>> %s >>>" % ad] + satirlar + ["# <<< %s <<<" % ad])
    yeni = metin[:m.start()] + blok + metin[m.end():]
    if yeni == metin:
        return
    gecici = BETIK + ".yaziliyor"
    with open(gecici, "w", encoding="utf-8") as f:
        f.write(yeni)
    if subprocess.run(["bash", "-n", gecici], capture_output=True).returncode != 0:
        os.remove(gecici)
        raise RuntimeError("yeni betik sözdizimi kontrolünden geçemedi")
    try:
        shutil.copymode(BETIK, gecici)
    except OSError:
        pass
    os.replace(gecici, BETIK)


def betige_yaz(imler, branslar, anasayfa):
    """Listeleri betiğin içindeki LISTELER bölümüne yazar."""
    blok_degistir("LISTELER", [
        "ANASAYFA_VARSAYILAN=" + kabuk_tirnak(anasayfa),
        "# Yer imi çubuğuna eklenecek siteler (Ad|Adres)",
        "YER_IMLERI=" + kabuk_tirnak("\n".join(imler)),
        "",
        "# Masaüstü \"" + KLASOR_ADI + "\" içindeki branş klasörleri",
        "BRANSLAR=" + kabuk_tirnak("\n".join(branslar)),
    ])


def parola_dogrula(parola):
    """su ile yönetici hesabına girmeyi dener. True/False, denenemezse None."""
    import pty, select, signal
    try:
        pid, fd = pty.fork()
    except OSError:
        return None
    if pid == 0:
        os.environ["LC_ALL"] = "C"
        try:
            os.execvp("su", ["su", ETAP_ADMIN, "-c", "true"])
        finally:
            os._exit(127)
    tampon, gonderildi, son = b"", False, time.time() + 15
    while time.time() < son:
        hazir, _, _ = select.select([fd], [], [], 0.5)
        if not hazir:
            continue
        try:
            veri = os.read(fd, 1024)
        except OSError:
            break
        if not veri:
            break
        tampon += veri
        if not gonderildi and b"assword" in tampon:
            os.write(fd, (parola + "\n").encode("utf-8"))
            gonderildi = True
    bitmis, durum = os.waitpid(pid, os.WNOHANG)
    if not bitmis:
        os.kill(pid, signal.SIGKILL)
        os.waitpid(pid, 0)
        return None
    if b"does not exist" in tampon or not gonderildi:
        return None
    return os.WIFEXITED(durum) and os.WEXITSTATUS(durum) == 0


def surum_demet(v):
    try:
        return tuple(int(x) for x in v.strip().split("."))
    except Exception:
        return (0,)


def kurulu_surum():
    if not os.path.isfile(KURULU_YOL):
        return ""
    try:
        r = subprocess.run(["bash", KURULU_YOL, "--saglik"], capture_output=True, text=True, timeout=10)
        return (r.stdout.strip().splitlines() or [""])[-1]
    except Exception:
        return ""


def kanal_oku():
    k = (dosya_oku(os.path.join(AYAR_DIZIN, "kanal")) or "").strip()
    return k if k == "deneme" else "kararli"


def yayindaki_surum(kanal):
    """Yayındaki sürüm bilgisini indirir (imza burada değil, kurulumda denetlenir)."""
    import urllib.request
    ad = "deneme.json" if kanal == "deneme" else "surum.json"
    son_hata = None
    for a in ADRESLER:
        try:
            with urllib.request.urlopen(a + "/" + ad, timeout=8) as r:
                return json.loads(r.read().decode("utf-8"))
        except Exception as e:
            son_hata = e
    raise RuntimeError(son_hata)


def dosya_oku(yol):
    try:
        with open(yol, encoding="utf-8") as f:
            return f.read()
    except Exception:
        return None


# ---------- Görünüm (2.8.0): Kilit-Pano kurulum penceresiyle aynı dil ----------
RENK = {
    False: dict(zemin="#eef1f5", yuz="#ffffff", yuz2="#f6f8fa", cizgi="#dde3ea", girdi="#c3cdd8", yazi="#14202e", yazi2="#36465a",
                soluk="#5d6b7c", bant="#1e3a5f", bant_ust="#2b4d79", bant_soluk="#a9bdd6", vurgu="#1e3a5f", vurgu_z="#e3ebf5", dugme="#2563eb",
                dugme_ust="#1d4fc4", yesil="#1f7a4d", yesil_z="#e6f3ec", amber="#a15c07", amber_z="#fcf2e2", kirmizi="#b42318", kirmizi_z="#fdecea"),
    True: dict(zemin="#0f151d", yuz="#172130", yuz2="#1c2738", cizgi="#2a374a", girdi="#3d4d63", yazi="#e6ebf2", yazi2="#c2ccd8",
               soluk="#95a3b5", bant="#132338", bant_ust="#22395a", bant_soluk="#8fa6c2", vurgu="#8fb4e3", vurgu_z="#22334d", dugme="#2f6bea",
               dugme_ust="#4a80f0", yesil="#4cc38a", yesil_z="#14291f", amber="#f0b44c", amber_z="#2c2112", kirmizi="#f08a80", kirmizi_z="#2c1617"),
}
CSS = """
* { font-family: "IBM Plex Sans", "Noto Sans", "DejaVu Sans", sans-serif; text-shadow: none; -gtk-icon-shadow: none; }
window, dialog, messagedialog { background-color: @zemin; color: @yazi; }
label { color: inherit; }
headerbar { background: @bant; color: #ffffff; border: none; box-shadow: none; min-height: 58px; padding: 0 10px 0 14px; }
headerbar .marka-ad { color: #ffffff; font-size: 18px; font-weight: 600; }
headerbar .marka-surum { color: @bant_soluk; font-size: 14px; font-weight: 500; }
headerbar button { background: transparent; border: none; box-shadow: none; color: @bant_soluk; min-width: 44px; min-height: 44px; padding: 0 6px; border-radius: 8px; }
headerbar button:hover { background: @bant_ust; color: #ffffff; }
headerbar button.titlebutton { min-width: 36px; }
headerbar button.yeni-surum { background: @dugme; color: #ffffff; padding: 0 14px; min-height: 36px; font-weight: 600; }
.yan-menu { background: @yuz; border-right: 1px solid @cizgi; padding: 14px 10px; }
.tahta-karti { padding: 4px 10px 16px 10px; }
.tahta-karti .ad { font-size: 21px; font-weight: 600; }
.tahta-karti .alt { font-size: 13px; color: @soluk; }
button.menu-oge { background: transparent; border: none; box-shadow: none; border-radius: 8px; padding: 0 12px; min-height: 46px; color: @yazi2; font-size: 15px; font-weight: 500; }
button.menu-oge:hover { background: @yuz2; }
button.menu-oge.secili { background: @vurgu_z; color: @vurgu; font-weight: 600; }
.sayfa-baslik { font-size: 22px; font-weight: 600; }
.aciklama, .ipucu { color: @soluk; font-size: 14px; }
.bolum-ad { color: @yazi2; font-size: 14px; font-weight: 600; }
.panel { background: @yuz; border: 1px solid @cizgi; border-radius: 10px; }
.satir { border-bottom: 1px solid @cizgi; padding: 10px 16px; }
.satir.son { border-bottom: none; }
.satir .baslik { font-size: 15px; font-weight: 500; }
.satir .alt { font-size: 13px; color: @soluk; }
.satir .deger { font-size: 14px; color: @yazi2; }
checkbutton.satir:hover { background: @yuz2; }
check { min-width: 22px; min-height: 22px; margin-right: 12px; border: 2px solid @girdi; border-radius: 5px; background: @yuz; color: #ffffff; box-shadow: none; -gtk-icon-source: none; }
check:checked { background: @dugme; border-color: @dugme; -gtk-icon-source: -gtk-icontheme("object-select-symbolic"); }
check:disabled { opacity: .5; }
entry, textview.liste, combobox button { background: @yuz; color: @yazi; border: 1px solid @girdi; border-radius: 8px; box-shadow: none; font-size: 15px; }
entry { min-height: 42px; padding: 0 12px; caret-color: @yazi; }
entry:focus { border-color: @dugme; box-shadow: inset 0 0 0 1px @dugme; }
entry.hatali { border-color: @kirmizi; background: @kirmizi_z; }
.im-liste { padding: 4px 12px 12px 12px; }
.im-bas { color: @soluk; font-size: 13px; font-weight: 500; padding: 10px 12px 2px 24px; }
button.sil { background: transparent; border: none; box-shadow: none; border-radius: 8px; min-width: 42px; min-height: 42px; padding: 0; }
button.sil:hover { background: @kirmizi_z; }
entry selection, textview selection { background: @dugme; color: #ffffff; }
combobox button { min-height: 42px; padding: 0 12px; }
menu { background: @yuz; color: @yazi; }
menu menuitem { min-height: 36px; padding: 2px 10px; color: @yazi; }
menu menuitem:hover { background: @vurgu_z; }
textview, textview text { background: @yuz; color: @yazi; }
textview.liste { padding: 10px; }
textview.gunluk, textview.gunluk text { background: @yuz2; color: @yazi2; font-family: "DejaVu Sans Mono", monospace; font-size: 13px; }
scrolledwindow.cerceve { border: 1px solid @cizgi; border-radius: 10px; background: @yuz; }
scrolledwindow undershoot, scrolledwindow overshoot { background: none; }
button.dugme { background: @yuz; color: @yazi; border: 1px solid @girdi; border-radius: 8px; box-shadow: none; min-height: 42px; padding: 0 16px; font-size: 15px; font-weight: 500; }
button.dugme:hover { background: @yuz2; }
button.dugme.ana { background: @dugme; border-color: @dugme; color: #ffffff; font-weight: 600; padding: 0 28px; }
button.dugme.ana:hover { background: @dugme_ust; }
button.dugme.tehlike { color: @kirmizi; border-color: @kirmizi; }
button.dugme.tehlike:hover { background: @kirmizi_z; }
button.dugme:disabled { opacity: .45; }
button.duz { background: transparent; border: none; box-shadow: none; color: @dugme_yazi; min-height: 40px; padding: 0 10px; font-size: 14px; font-weight: 500; border-radius: 8px; }
button.duz:hover { background: @vurgu_z; }
button:focus, checkbutton:focus { outline: 2px solid @dugme; outline-offset: -2px; }
.alt-cubuk { background: @yuz; border-top: 1px solid @cizgi; padding: 10px 24px; }
.durum-cubugu { background: @yuz; border-top: 1px solid @cizgi; padding: 6px 18px; color: @soluk; font-size: 13px; }
.serit { border-radius: 10px; padding: 12px 16px; font-size: 15px; font-weight: 500; }
.serit.tamam { background: @yesil_z; color: @yesil; }
.serit.uyari { background: @amber_z; color: @amber; }
.serit.hata { background: @kirmizi_z; color: @kirmizi; }
.serit.bos { background: @vurgu_z; color: @yazi2; }
.islem-baslik { font-size: 24px; font-weight: 600; }
.islem-simdi { font-size: 16px; color: @yazi2; }
.islem-simdi.tamam { color: @yesil; }
.islem-simdi.uyari { color: @amber; }
.islem-simdi.hata { color: @kirmizi; }
.sayac { font-size: 15px; color: @soluk; }
progressbar trough { background: @cizgi; border: none; border-radius: 4px; min-height: 8px; box-shadow: none; }
progressbar progress { background: @dugme; border: none; border-radius: 4px; min-height: 8px; box-shadow: none; }
progressbar.tamam progress { background: @yesil; }
progressbar.uyari progress { background: @amber; }
progressbar.hata progress { background: @kirmizi; }
.adim { font-size: 15px; color: @soluk; padding: 7px 16px; }
.adim.simdi { color: @yazi; font-weight: 600; }
.adim.bitti { color: @yazi2; }
.adim.hata { color: @kirmizi; font-weight: 600; }
.pencere-baslik { font-size: 19px; font-weight: 600; }
.pencere-metin { font-size: 15px; color: @yazi2; }
dialog { border: 1px solid @girdi; }
"""
SIMGELER = {
    "kur": '<path d="M12 4v11M7.5 10.5L12 15l4.5-4.5"/><path d="M4 15v4a1.5 1.5 0 0 0 1.5 1.500h13A1.5 1.5 0 0 0 20 19v-4"/>',
    "liste": '<path d="M9 6h11M9 12h11M9 18h11"/><path d="M4.5 6h.01M4.5 12h.01M4.5 18h.01" stroke-width="2.8"/>',
    "durum": '<path d="M3 12h4l3 7 4-14 3 7h4"/>',
    "yenile": '<path d="M20 11a8 8 0 0 0-14.5-3.500L4 9"/><path d="M4 4.500V9h4.5"/><path d="M4 13a8 8 0 0 0 14.5 3.500L20 15"/><path d="M20 19.500V15h-4.5"/>',
    "geri": '<path d="M9 7L4 12l5 5"/><path d="M4 12h11a5 5 0 0 1 0 10h-2" transform="translate(0 -3)"/>',
    "ayar": '<circle cx="12" cy="12" r="3"/><path d="M12 3v2.500M12 18.500V21M3 12h2.500M18.5 12H21M5.6 5.600l1.8 1.800M16.6 16.600l1.8 1.800M5.6 18.400l1.8-1.800M16.6 7.400l1.8-1.8"/>',
    "ay": '<path d="M20 14.500A8 8 0 1 1 9.5 4a6.5 6.5 0 0 0 10.5 10.500z"/>',
    "gunes": '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M2 12h2M20 12h2M4.9 4.900l1.4 1.400M17.7 17.700l1.4 1.400M4.9 19.100l1.4-1.400M17.7 6.300l1.4-1.4"/>',
    "paylas": '<circle cx="18" cy="5" r="2.5"/><circle cx="6" cy="12" r="2.5"/><circle cx="18" cy="19" r="2.5"/><path d="M8.2 10.800l7.6-4.400M8.2 13.200l7.6 4.4"/>',
    "tamam": '<circle cx="12" cy="12" r="9"/><path d="M8 12.300l2.7 2.700L16 9.5"/>',
    "hata": '<circle cx="12" cy="12" r="9"/><path d="M9 9l6 6M15 9l-6 6"/>',
    "uyari": '<path d="M12 4L2.8 19.500h18.400z"/><path d="M12 10v4.500M12 17h.01"/>',
    "bilgi": '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',
    "bilinmez": '<circle cx="12" cy="12" r="9"/><path d="M8 12h8"/>',
    "masaustu": '<rect x="3" y="4" width="18" height="13" rx="1.5"/><path d="M9 21h6M12 17v4M7 8h2M7 12h2M12 8h2"/>',
    "kapat": '<path d="M7 7l10 10M17 7L7 17"/>',
    "arti": '<path d="M12 5v14M5 12h14"/>',
    "bekle": '<circle cx="12" cy="12" r="8"/>',
    "sifirla": '<path d="M4 7h16M10 11v6M14 11v6"/><path d="M6 7l1 13h10l1-13"/><path d="M9 7V4h6v3"/>',
}
# İşlem ekranındaki adımlar: betiğin yazdığı "@@ADIM <kimlik>" işaretleri, betiğin çalışma sırasıyla
ISLEM_ADIMLARI = [("guncelle", "Pardus/ETAP güncellemeleri"), ("chrome", "Chrome ayarları"), ("firefox", "Firefox ayarları"),
                  ("giris", "Otomatik giriş"), ("klasor", "Öğretmen Dosyaları klasörü"), ("varsayilan", "Varsayılan tarayıcı"),
                  ("temizlik", "Disk temizliği"), ("saat", "Saat eşitleme"), ("oto", "Aracın tahtaya kurulması")]
KILIT_VAR = os.path.isdir("/opt/tahta-kilit")


def json_dosya(yol):
    try:
        d = json.loads(dosya_oku(yol) or "{}")
        return d if isinstance(d, dict) else {}
    except ValueError:
        return {}


def panel_adi():
    """Tahtanın panelde görünen adı. Kilitli tahtada kilidin ayarından, kilitsizde panelin gönderdiği addan. Yoksa ''."""
    d = json_dosya("/etc/tahta-kilit/ayar.json") if KILIT_VAR else json_dosya(PANEL_AD_DOSYA)
    return d["ad"].strip() if isinstance(d.get("ad"), str) else ""


def mod_yazisi():
    if KILIT_VAR:
        return "Kilit-Pano kurulu, panelden yönetilir"
    return "Kilitsiz, panelden yönetilir" if json_dosya(os.path.join(AYAR_DIZIN, "uzak.json")).get("okul") else "Tek başına, USB'den yönetilir"


def sinif(w, *adlar):
    for a in adlar:
        w.get_style_context().add_class(a)
    return w


def sinif_sec(w, ad, hepsi=("tamam", "uyari", "hata", "bos", "simdi", "bitti")):
    for a in hepsi:
        w.get_style_context().remove_class(a)
    if ad:
        w.get_style_context().add_class(ad)


def yazi(metin="", *siniflar, sar=False, genislik=None, **ek):
    e = sinif(Gtk.Label(label=metin, xalign=0, **ek), *siniflar)
    if sar:
        e.set_line_wrap(True)
        e.set_line_wrap_mode(Pango.WrapMode.WORD_CHAR)
    if genislik:
        e.set_max_width_chars(genislik)
    return e


def dikey(bosluk=0, *siniflar):
    return sinif(Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=bosluk), *siniflar)


class Simge(Gtk.Image):
    """Çizgi simge. Rengi temadan gelir; tema değişince hepsi yeniden çizilir."""
    hepsi = weakref.WeakSet()
    koyu = False

    def __init__(self, ad, renk="yazi2", boy=20):
        super().__init__()
        self.ad, self.renk, self.boy = ad, renk, boy
        Simge.hepsi.add(self)
        self.ciz()

    def ayarla(self, ad, renk):
        self.ad, self.renk = ad, renk
        self.ciz()

    def ciz(self):
        renk = self.renk if self.renk.startswith("#") else RENK[Simge.koyu][self.renk]
        svg = ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 24 24" fill="none" stroke="%s" '
               'stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">%s</svg>') % (self.boy, self.boy, renk, SIMGELER[self.ad])
        try:
            y = GdkPixbuf.PixbufLoader.new_with_type("svg")
            y.write(svg.encode("utf-8"))
            y.close()
            self.set_from_pixbuf(y.get_pixbuf())
        except Exception:
            self.clear()  # SVG yükleyicisi yoksa yazılar yeter


def dugme(etiket, tikla, *siniflar, simge=None, renk="yazi2"):
    b = sinif(Gtk.Button(), "dugme", *siniflar)
    k = Gtk.Box(spacing=8, halign=Gtk.Align.CENTER)
    if simge:
        k.pack_start(Simge(simge, renk, 18), False, False, 0)
    k.pack_start(Gtk.Label(label=etiket), False, False, 0)
    b.add(k)
    b.connect("clicked", tikla)
    return b


class Pencere(Gtk.Window):
    def __init__(self):
        super().__init__(title="Tahta Ayar")
        self.set_icon_name("preferences-system")
        alan = Gdk.Display.get_default().get_monitor(0).get_workarea()
        self.set_default_size(min(1040, alan.width - 40), min(760, alan.height - 60))
        self.set_position(Gtk.WindowPosition.CENTER)
        self.calisiyor = False
        self.uyarilar = []
        self.ayar = Gtk.Settings.get_default()
        # Görünüm tahtadaki masaüstü temasından etkilenmesin
        self.ayar.set_property("gtk-theme-name", "Adwaita")
        self.stil = Gtk.CssProvider()
        Gtk.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), self.stil, Gtk.STYLE_PROVIDER_PRIORITY_USER)
        # Parola yalnız bu pencere açıkken bellekte durur, hiçbir dosyaya yazılmaz (2.1.0)
        self.parola = None
        self.kanal_yukleniyor = False

        # Başlık çubuğu: ad + sürüm, gece/gündüz, paylaş
        hb = Gtk.HeaderBar(show_close_button=True)
        hb.set_custom_title(Gtk.Box())
        marka = Gtk.Box(spacing=10)
        marka.pack_start(Simge("ayar", "#ffffff", 24), False, False, 0)
        marka.pack_start(yazi("Tahta Ayar", "marka-ad"), False, False, 0)
        marka.pack_start(yazi("v" + SURUM, "marka-surum"), False, False, 0)
        hb.pack_start(marka)
        self.set_titlebar(hb)
        paylas = Gtk.Button(tooltip_text="Paylaş: betiği USB belleğe ya da bir klasöre kopyala")
        paylas.add(Simge("paylas", "#ffffff"))
        paylas.get_accessible().set_name("Paylaş")
        paylas.connect("clicked", self.paylas)
        hb.pack_end(paylas)
        self.tema_btn = Gtk.Button(tooltip_text="Gece / gündüz modu")
        self.tema_simge = Simge("ay", "#ffffff")
        self.tema_btn.add(self.tema_simge)
        self.tema_btn.get_accessible().set_name("Gece / gündüz modu")
        self.tema_btn.connect("clicked", self.tema_degistir)
        hb.pack_end(self.tema_btn)
        self.yeni_btn = sinif(Gtk.Button(label="Yeni sürüm", valign=Gtk.Align.CENTER), "yeni-surum")
        self.yeni_btn.set_no_show_all(True)
        self.yeni_btn.connect("clicked", lambda _: self.sayfa_ac("guncelleme"))
        hb.pack_end(self.yeni_btn)

        # Yığın: ana ekran (menü + sayfalar) ve tam pencere işlem ekranı
        self.yigin = Gtk.Stack(transition_type=Gtk.StackTransitionType.CROSSFADE, transition_duration=150)
        self.add(self.yigin)
        self.sayfalar = Gtk.Stack()
        self.menu = {}
        ana = dikey()
        govde = Gtk.Box()
        ana.pack_start(govde, True, True, 0)
        govde.pack_start(self.menu_yap(), False, False, 0)
        govde.pack_start(self.sayfalar, True, True, 0)
        for ad, yap in (("kurulum", self.kurulum_sayfasi), ("listeler", self.listeler_sayfasi), ("masaustu", self.masaustu_sayfasi), ("durum", self.durum_sayfasi),
                        ("guncelleme", self.guncelleme_sayfasi), ("sifirla", self.sifirla_sayfasi)):
            self.sayfalar.add_named(yap(), ad)
        alt = sinif(Gtk.Box(), "durum-cubugu")
        alt.pack_start(yazi("© 2026-2027 Mehmet Karadeniz"), False, False, 0)
        alt.pack_end(yazi("Bilgisayar adı: " + socket.gethostname()), False, False, 0)
        ana.pack_start(alt, False, False, 0)
        self.yigin.add_named(ana, "ana")
        self.yigin.add_named(self.islem_ekrani(), "islem")

        self.tema_uygula(False)
        self.connect("delete-event", self.kapanabilir_mi)
        self.connect("destroy", self.kapanirken)
        GLib.idle_add(self.guncelleme_denetle)

    # ---------------- İskelet ----------------
    def menu_yap(self):
        k = dikey(4, "yan-menu")
        k.set_size_request(224, -1)
        kart = dikey(2, "tahta-karti")
        kart.pack_start(yazi(panel_adi() or socket.gethostname(), "ad", sar=True, genislik=14), False, False, 0)
        kart.pack_start(yazi(mod_yazisi(), "alt", sar=True, genislik=24), False, False, 0)
        k.pack_start(kart, False, False, 0)
        for ad, etiket, simge in (("kurulum", "Kurulum", "kur"), ("listeler", "Listeler", "liste"), ("masaustu", "Masaüstü", "masaustu"), ("durum", "Durum", "durum"),
                                  ("guncelleme", "Güncelleme", "yenile"), ("sifirla", "Sıfırla", "sifirla")):
            b = sinif(Gtk.Button(), "menu-oge")
            ic = Gtk.Box(spacing=12)
            s = Simge(simge)
            ic.pack_start(s, False, False, 0)
            ic.pack_start(yazi(etiket), False, False, 0)
            b.add(ic)
            b.connect("clicked", lambda _, a=ad: self.sayfa_ac(a))
            k.pack_start(b, False, False, 0)
            self.menu[ad] = (b, s)
        return k

    def sayfa_ac(self, ad):
        self.yigin.set_visible_child_name("ana")
        self.sayfalar.set_visible_child_name(ad)
        for a, (b, s) in self.menu.items():
            (b.get_style_context().add_class if a == ad else b.get_style_context().remove_class)("secili")
            s.ayarla(s.ad, "vurgu" if a == ad else "yazi2")
        if ad == "durum" and not self.calisiyor:
            self.durum_yenile()
        if ad == "masaustu":
            self.duzen_goster()

    def sayfa_yap(self, baslik, aciklama=None, alt=None, kaydir=True):
        """Sayfa kalıbı: başlık, içerik, isteğe bağlı sabit alt çubuk. (dış kutu, içerik kutusu) döner."""
        dis = dikey()
        ic = dikey(14)
        ic.set_property("margin", 24)
        bas = dikey(4)
        bas.pack_start(yazi(baslik, "sayfa-baslik"), False, False, 0)
        if aciklama:
            bas.pack_start(yazi(aciklama, "aciklama", sar=True, genislik=80), False, False, 0)
        ic.pack_start(bas, False, False, 0)
        if kaydir:
            k = Gtk.ScrolledWindow(hscrollbar_policy=Gtk.PolicyType.NEVER)
            k.add(ic)
            dis.pack_start(k, True, True, 0)
        else:
            dis.pack_start(ic, True, True, 0)
        if alt:
            dis.pack_start(alt, False, False, 0)
        return dis, ic

    @staticmethod
    def bolum(baslik, satirlar):
        k = dikey(6)
        k.pack_start(yazi(baslik, "bolum-ad"), False, False, 0)
        p = dikey(0, "panel")
        for i, s in enumerate(satirlar):
            sinif(s, "satir", *(["son"] if i == len(satirlar) - 1 else []))
            p.pack_start(s, False, False, 0)
        k.pack_start(p, False, False, 0)
        return k

    # ---------------- Kurulum ----------------
    def kurulum_sayfasi(self):
        secimler = json_dosya(SECIM_DOSYA)
        self.adim_kutulari = {}
        # 2.15.0: otomatik giriş kapatılmışsa kutu boş gelir, sonraki Kur onu geri açmasın
        if not KILIT_VAR and os.path.exists(KURULU_YOL) and not os.path.exists(OTO_GIRIS_DOSYA):
            secimler["giris"] = False
        satir = {}
        for anahtar, etiket, aciklama, varsayilan in ADIMLAR:
            cb = Gtk.CheckButton()
            ic = dikey(1)
            ic.pack_start(yazi(etiket, "baslik", sar=True, genislik=34), False, False, 0)
            ic.pack_start(yazi(aciklama, "alt", sar=True, genislik=40), False, False, 0)
            cb.add(ic)
            cb.set_active(bool(secimler.get(anahtar, varsayilan)))
            cb.connect("toggled", lambda _: self.secim_say())
            self.adim_kutulari[anahtar] = satir[anahtar] = cb

        self.anasayfa = Gtk.Entry(text="https://www.google.com")
        ana_satir = dikey(6)
        ana_satir.pack_start(yazi("Ana sayfa", "baslik"), False, False, 0)
        ana_satir.pack_start(self.anasayfa, False, False, 0)

        self.tahta_adi = Gtk.Entry(placeholder_text="Boş bırakılırsa değişmez")
        self.tahta_adi.set_text(str(secimler.get("tahta_adi", "")))
        self.tahta_adi_onizleme = yazi("", "alt", sar=True, genislik=40)
        ad_satir = dikey(6)
        ad_satir.pack_start(yazi("Bilgisayar adı (ağda görünen)", "baslik"), False, False, 0)
        ad_satir.pack_start(self.tahta_adi, False, False, 0)
        ad_satir.pack_start(self.tahta_adi_onizleme, False, False, 0)
        self.tahta_adi.connect("changed", lambda _: self.ad_onizle())
        self.ad_onizle()

        alt = sinif(Gtk.Box(spacing=8), "alt-cubuk")
        self.secim_yazi = yazi("", "ipucu")
        alt.pack_start(self.secim_yazi, False, False, 0)
        self.tum_btn = sinif(Gtk.Button(label="Tümünü seç"), "duz")
        self.tum_btn.connect("clicked", self.tumunu_sec)
        alt.pack_start(self.tum_btn, False, False, 0)
        self.kur_btn = dugme("Kur", self.kur, "ana")
        alt.pack_end(self.kur_btn, False, False, 0)

        dis, ic = self.sayfa_yap("Kurulum", "Tahtaya uygulanacak ayarları seçin, sonra Kur'a basın.", alt)
        iki = Gtk.Box(spacing=18, homogeneous=True)
        sol, sag = dikey(16), dikey(16)
        sol.pack_start(self.bolum("Tarayıcılar", [satir["chrome"], satir["firefox"], satir["varsayilan"], ana_satir]), False, False, 0)
        sol.pack_start(self.bolum("Sistem", [satir["guncelle"], satir["oto"]]), False, False, 0)
        sag.pack_start(self.bolum("Oturum ve masaüstü", [satir["giris"], satir["klasor"], ad_satir]), False, False, 0)
        sag.pack_start(self.bolum("Bakım", [satir["temizlik"], satir["saat"], satir["kayit"]]), False, False, 0)
        iki.pack_start(sol, True, True, 0)
        iki.pack_start(sag, True, True, 0)
        ic.pack_start(iki, False, False, 0)
        self.secim_say()
        return dis

    def ad_onizle(self):
        m = self.tahta_adi.get_text().strip()
        d = tahta_adi_duzelt(m)
        if m and d != m:
            t = "Şöyle yazılacak: " + d if d else "Bu ad kullanılamaz: harf ya da rakam yazın."
        elif panel_adi() or mod_yazisi().endswith("panelden yönetilir"):
            t = "Paneldeki tahta adını değiştirmez. Panel adı panelden değişir."
        else:
            t = "Şimdiki ad: " + socket.gethostname()
        self.tahta_adi_onizleme.set_text(t)

    def secim_say(self):
        n = sum(c.get_active() for c in self.adim_kutulari.values())
        self.secim_yazi.set_text("%d / %d ayar seçili" % (n, len(self.adim_kutulari)))
        self.tum_btn.set_label("Seçimi kaldır" if n == len(self.adim_kutulari) else "Tümünü seç")

    def tumunu_sec(self, _):
        sec = not all(c.get_active() for c in self.adim_kutulari.values())
        for c in self.adim_kutulari.values():
            c.set_active(sec)

    # ---------------- Listeler ----------------
    def metin_kutusu(self, baslik, aciklama, genislik=44):
        k = dikey(6)
        k.pack_start(yazi(baslik, "bolum-ad"), False, False, 0)
        k.pack_start(yazi(aciklama, "ipucu", sar=True, genislik=genislik), False, False, 0)
        kaydir = sinif(Gtk.ScrolledWindow(vexpand=True), "cerceve")
        tv = sinif(Gtk.TextView(left_margin=12, right_margin=12, top_margin=10, bottom_margin=10, pixels_below_lines=6), "metin")
        kaydir.add(tv)
        k.pack_start(kaydir, True, True, 0)
        return k, tv

    # Yer imleri (2.28.0): her site bir satır, adı ve adresi ayrı kutuda; araya çizgi yazmak gerekmez.
    def imler_kutusu(self):
        k = dikey(6)
        k.pack_start(yazi("Yer imleri", "bolum-ad"), False, False, 0)
        k.pack_start(yazi("Chrome ve Firefox çubuğunda bu sırayla görünür.", "ipucu", sar=True, genislik=60), False, False, 0)
        dis = dikey(0, "panel")
        bas = sinif(Gtk.Box(spacing=8), "im-bas")
        a = yazi("Site adı")
        a.set_size_request(170, -1)
        bas.pack_start(a, False, False, 0)
        bas.pack_start(yazi("Adres"), True, True, 0)
        dis.pack_start(bas, False, False, 0)
        self.im_kaydir = Gtk.ScrolledWindow(hscrollbar_policy=Gtk.PolicyType.NEVER, vexpand=True)
        self.im_liste = dikey(8, "im-liste")
        self.im_kaydir.add(self.im_liste)
        dis.pack_start(self.im_kaydir, True, True, 0)
        k.pack_start(dis, True, True, 0)
        k.pack_start(dugme("Site ekle", lambda _: self.im_ekle(odak=True), simge="arti"), False, False, 0)
        self.im_satirlari = []
        return k

    def im_ekle(self, ad="", url="", odak=False):
        s = Gtk.Box(spacing=8)
        e_ad = Gtk.Entry(text=ad, placeholder_text="EBA", max_length=60, width_chars=8)
        e_ad.set_size_request(170, -1)
        e_url = Gtk.Entry(text=url, placeholder_text="www.eba.gov.tr", max_length=500, width_chars=12, input_purpose=Gtk.InputPurpose.URL)
        e_ad.get_accessible().set_name("Site adı")
        e_url.get_accessible().set_name("Adres")
        sil = sinif(Gtk.Button(tooltip_text="Bu siteyi sil"), "sil")
        sil.add(Simge("kapat", "kirmizi", 18))
        sil.get_accessible().set_name("Bu siteyi sil")
        satir = (s, e_ad, e_url)
        for e in (e_ad, e_url):
            e.connect("changed", lambda w: w.get_style_context().remove_class("hatali"))
        e_ad.connect("activate", lambda _: e_url.grab_focus())
        e_url.connect("activate", lambda _: self.im_sonraki(satir))
        sil.connect("clicked", lambda _: self.im_sil(satir))
        s.pack_start(e_ad, False, False, 0)
        s.pack_start(e_url, True, True, 0)
        s.pack_start(sil, False, False, 0)
        self.im_liste.pack_start(s, False, False, 0)
        self.im_satirlari.append(satir)
        s.show_all()
        if odak:
            e_ad.grab_focus()
            GLib.timeout_add(60, self.im_sona_kay)

    def im_sona_kay(self):
        y = self.im_kaydir.get_vadjustment()
        y.set_value(y.get_upper() - y.get_page_size())
        return False

    def im_sonraki(self, satir):
        i = self.im_satirlari.index(satir) + 1
        if i < len(self.im_satirlari):
            self.im_satirlari[i][1].grab_focus()
        else:
            self.im_ekle(odak=True)

    def im_sil(self, satir):
        self.im_satirlari.remove(satir)
        satir[0].destroy()
        if not self.im_satirlari:
            self.im_ekle()

    def imleri_doldur(self, metin):
        for satir in self.im_satirlari:
            satir[0].destroy()
        self.im_satirlari = []
        for s in metin.strip().splitlines():
            if s.strip():
                ad, _, url = s.partition("|")
                self.im_ekle(ad.strip(), url.strip())
        if not self.im_satirlari:
            self.im_ekle()

    @staticmethod
    def adres_duzelt(metin):
        """'www.eba.gov.tr' -> 'https://www.eba.gov.tr'. Adrese benzemiyorsa boş döner."""
        a = "".join(metin.split())
        if a and not re.match(r"[a-zA-Z][a-zA-Z0-9+.-]*://", a):
            a = "https://" + a
        return a if re.match(r"https?://[^/?#|]*[^/?#|.:]\.?(:\d+)?([/?#][^|]*)?$", a, re.I) and ("." in a or "localhost" in a) else ""

    def listeler_sayfasi(self):
        alt = sinif(Gtk.Box(spacing=8), "alt-cubuk")
        self.liste_durum = yazi("", "ipucu", sar=True, genislik=50)
        alt.pack_start(self.liste_durum, True, True, 0)
        alt.pack_end(dugme("Kaydet", lambda _: self.listeleri_kaydet(goster=True), "ana"), False, False, 0)
        alt.pack_end(dugme("Varsayılana dön", self.listeleri_varsayilana), False, False, 0)
        dis, kutu = self.sayfa_yap("Listeler", "Değişiklik tahtaya Kurulum sayfasında Kur denince uygulanır.", alt, kaydir=False)
        yan = Gtk.Box(spacing=18)
        c1 = self.imler_kutusu()
        c2, self.brans_tv = self.metin_kutusu("Branş klasörleri", "Her satıra bir klasör adı.", 26)
        yan.pack_start(c1, True, True, 0)
        c2.set_size_request(250, -1)
        yan.pack_start(c2, False, False, 0)
        kutu.pack_start(yan, True, True, 0)

        # Listeler betiğin içinden gelir. Betiğe yazılamamışsa yerel yedek kullanılır.
        imler, brans, anasayfa = BETIK_IMLER, BETIK_BRANS, BETIK_ANASAYFA
        d = json_dosya(AYAR_DOSYA)
        if d.get("sadece_yerel"):
            imler = d.get("yer_imleri", imler)
            brans = d.get("branslar", brans)
            anasayfa = d.get("anasayfa", anasayfa)
        self.imleri_doldur(imler)
        self.brans_tv.get_buffer().set_text(brans)
        self.anasayfa.set_text(anasayfa or FABRIKA_ANASAYFA)
        return dis

    @staticmethod
    def tv_metin(tv):
        b = tv.get_buffer()
        return b.get_text(b.get_start_iter(), b.get_end_iter(), False)

    def listeleri_al(self):
        """Geçerli yer imlerini, branşları ve eksik satırları döndürür. Eksik kutu kırmızı olur."""
        imler, hatali = [], []
        for _, e_ad, e_url in self.im_satirlari:
            ad, ham = " ".join(e_ad.get_text().replace("|", "-").split()), e_url.get_text().strip()
            if not ad and not ham:
                continue
            url = self.adres_duzelt(ham)
            if ad and url:
                if url != ham:
                    e_url.set_text(url)
                imler.append(ad + "|" + url)
                continue
            if not ad:
                sinif(e_ad, "hatali")
            if not url:
                sinif(e_url, "hatali")
            hatali.append(ad or ham)
        branslar = []
        for s in self.tv_metin(self.brans_tv).splitlines():
            s = s.strip().replace("/", "-")
            if s and s not in (".", "..") and s not in branslar:
                branslar.append(s)
        return imler, branslar, hatali

    def listeleri_kaydet(self, goster=False):
        imler, branslar, hatali = self.listeleri_al()
        anasayfa = self.anasayfa.get_text().strip() or FABRIKA_ANASAYFA
        yerel = False
        try:
            betige_yaz(imler, branslar, anasayfa)
            hata = None
        except Exception as e:
            yerel, hata = True, e
        try:
            os.makedirs(os.path.dirname(AYAR_DOSYA), exist_ok=True)
            with open(AYAR_DOSYA, "w", encoding="utf-8") as f:
                json.dump({"sadece_yerel": yerel, "anasayfa": anasayfa, "yer_imleri": "\n".join(imler),
                           "branslar": "\n".join(branslar)}, f, ensure_ascii=False, indent=2)
        except Exception as e:
            if yerel:
                self.liste_durum.set_text("Kaydedilemedi: %s" % e)
                return imler, branslar, hatali
        if yerel:
            self.liste_durum.set_text("Betiğe yazılamadı (%s). Listeler yalnızca bu hesapta saklandı." % hata)
        elif goster:
            m = "Kaydedildi: %d yer imi, %d branş." % (len(imler), len(branslar))
            if hatali:
                m += " Adı ya da adresi eksik, kaydedilmedi: " + ", ".join(hatali[:3]) + ("…" if len(hatali) > 3 else "")
            self.liste_durum.set_text(m)
        return imler, branslar, hatali

    def listeleri_varsayilana(self, _):
        if self.soru("Listeler varsayılana dönsün mü?", "Yer imleri, branşlar ve ana sayfa ilk haline döner.", "Varsayılana dön"):
            self.imleri_doldur(FABRIKA_IMLER)
            self.brans_tv.get_buffer().set_text(FABRIKA_BRANS)
            self.anasayfa.set_text(FABRIKA_ANASAYFA)
            self.listeleri_kaydet(goster=True)

    # ---------------- Masaüstü (2.12.0) ----------------
    def masaustu_sayfasi(self):
        dis, ic = self.sayfa_yap("Masaüstü", "ogretmen masaüstündeki simgelerin yeri sabit kalsın. Kaydedilen düzen her oturum açılışında geri yüklenir.")
        durum = Gtk.Box(spacing=12)
        self.duzen_simge = Simge("bekle", "soluk")
        durum.pack_start(self.duzen_simge, False, False, 0)
        self.duzen_yazi = yazi("", "baslik", sar=True, genislik=70)
        durum.pack_start(self.duzen_yazi, True, True, 0)
        kaydet = Gtk.Box(spacing=16)
        m = dikey(3)
        m.pack_start(yazi("Şimdiki düzeni kaydet", "baslik"), False, False, 0)
        m.pack_start(yazi("Önce ogretmen masaüstünde simgeleri istediğiniz gibi dizin. Simge kıpırdamıyorsa masaüstüne sağ tıklayıp "
                          "otomatik düzenlemeyi kapatın.", "alt", sar=True, genislik=62), False, False, 0)
        kaydet.pack_start(m, True, True, 0)
        self.duzen_btn = dugme("Bu düzeni kaydet", self.duzen_kaydet, "ana")
        self.duzen_btn.set_valign(Gtk.Align.CENTER)
        kaydet.pack_end(self.duzen_btn, False, False, 0)
        self.duzen_cubuk = Gtk.CheckButton()
        c = dikey(1)
        c.pack_start(yazi("Görev çubuğunu da sabitle", "baslik"), False, False, 0)
        c.pack_start(yazi("Çubuğun yeri, boyu, düğmeleri ve sabitlenmiş uygulamalar", "alt", sar=True, genislik=62), False, False, 0)
        self.duzen_cubuk.add(c)
        d = json_dosya(DUZEN_DOSYA)
        self.duzen_cubuk.set_active(bool(d.get("cubuk")))
        serbest = Gtk.Box(spacing=16)
        m = dikey(3)
        m.pack_start(yazi("Simgeleri taşımaya izin ver", "baslik"), False, False, 0)
        m.pack_start(yazi("Kilitli simgeleri yeniden dizmek için. Yalnız ogretmen hesabında, tahta yeniden başlayana kadar.", "alt", sar=True, genislik=62), False, False, 0)
        serbest.pack_start(m, True, True, 0)
        self.duzen_serbest_btn = dugme("İzin ver", self.duzen_serbest)
        self.duzen_serbest_btn.set_valign(Gtk.Align.CENTER)
        self.duzen_serbest_btn.set_sensitive(False)
        serbest.pack_end(self.duzen_serbest_btn, False, False, 0)
        birak = Gtk.Box(spacing=16)
        m = dikey(3)
        m.pack_start(yazi("Sabitlemeyi bırak", "baslik"), False, False, 0)
        m.pack_start(yazi("Simgeler şimdiki yerinde kalır, açılışta geri yüklenmez.", "alt", sar=True, genislik=62), False, False, 0)
        birak.pack_start(m, True, True, 0)
        self.duzen_sil_btn = dugme("Bırak", self.duzen_sil)
        self.duzen_sil_btn.set_valign(Gtk.Align.CENTER)
        birak.pack_end(self.duzen_sil_btn, False, False, 0)
        ic.pack_start(self.bolum("Durum", [durum]), False, False, 0)
        ic.pack_start(self.bolum("Düzen", [serbest, self.duzen_cubuk, kaydet, birak]), False, False, 0)
        ic.pack_start(yazi("Silinen kısayollar da geri gelir. Öğretmenlerin masaüstüne koyduğu dosyalar silinmez.", "ipucu", sar=True, genislik=80), False, False, 0)
        self.duzen_goster()
        return dis

    def duzen_goster(self):
        d = json_dosya(DUZEN_DOSYA)
        self.duzen_sil_btn.set_sensitive(bool(d) and not self.calisiyor)
        if not d:
            self.duzen_simge.ayarla("bilinmez", "soluk")
            self.duzen_yazi.set_text("Düzen kaydedilmemiş, simgeler serbest.")
            self.duzen_serbest_btn.set_sensitive(False)
            return
        mod = (dosya_oku(os.path.join(DURUM_DIZIN, "duzen-modu")) or "kilitli").strip()
        self.duzen_serbest_btn.set_sensitive(mod == "kilitli" and not self.duzen_serbest_mi() and os.environ.get("USER") == "ogretmen")
        if mod == "pasif":
            self.duzen_simge.ayarla("bilinmez", "amber")
            self.duzen_yazi.set_text("Panelde pasif yapılmış: düzen kayıtlı ama geri yüklenmiyor. Panel > Ayarlar > Masaüstü düzeni'nden açılır.")
            return
        self.duzen_simge.ayarla("tamam", "yesil")
        self.duzen_yazi.set_text(("Sabit: " if mod == "sabit" else "Kilitli: ") + "%d simge%s · %s" % (len(d.get("simgeler", {})) + len(d.get("sabit", {})), " ve görev çubuğu" if d.get("cubuk") else "",
                                                             time.strftime("%d.%m.%Y %H:%M", time.localtime(d.get("zaman", 0)))))

    @staticmethod
    def duzen_serbest_yol():
        return os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/nonexistent"), "tahta-duzen-serbest")

    def duzen_serbest_mi(self):
        return os.path.exists(self.duzen_serbest_yol())

    def duzen_serbest(self, _):
        """Simge kilidini bu oturum için kaldırır: masaüstü süreci kilitsiz yeniden başlar (dosyalara dokunulmaz)."""
        try:
            open(self.duzen_serbest_yol(), "w").close()
        except OSError as e:
            self.bilgi("Olmadı", str(e))
            return
        subprocess.run(["pkill", "-x", "-u", str(os.getuid()), "nemo-desktop"])

        def baslat():
            # Cinnamon kendisi yeniden başlatır; başlatmadıysa biz başlatırız
            if subprocess.run(["pgrep", "-x", "-u", str(os.getuid()), "nemo-desktop"], capture_output=True).returncode:
                subprocess.Popen(["nemo-desktop"], start_new_session=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            return False

        GLib.timeout_add_seconds(3, baslat)
        self.duzen_goster()
        self.bilgi("Simgeler taşınabilir", "Birkaç saniye içinde simgeleri taşıyabilirsiniz. Bitince \"Bu düzeni kaydet\"e basın. "
                                           "Tahta yeniden başlayınca simgeler yine kilitlenir.")

    def duzen_kaydet(self, _):
        self.yetkili_calistir(["--duzen=" + ("kaydet-cubuk" if self.duzen_cubuk.get_active() else "kaydet")], bitince=self.duzen_goster)

    def duzen_sil(self, _):
        self.yetkili_calistir(["--duzen=sil"], bitince=self.duzen_goster)

    # ---------------- Durum ----------------
    def durum_sayfasi(self):
        alt = sinif(Gtk.Box(spacing=8), "alt-cubuk")
        self.durum_saat = yazi("", "ipucu")
        alt.pack_start(self.durum_saat, True, True, 0)
        self.yenile_btn = dugme("Yenile", lambda _: self.durum_yenile(), simge="yenile")
        alt.pack_end(self.yenile_btn, False, False, 0)
        r = dugme("Raporu kaydet", self.rapor_kaydet)
        r.set_tooltip_text("Durum bilgilerini metin dosyası olarak USB belleğe ya da bir klasöre kaydet")
        alt.pack_end(r, False, False, 0)
        self.son_durum = []
        dis, ic = self.sayfa_yap("Durum", None, alt)
        self.durum_serit = Gtk.Box(spacing=10)
        sinif(self.durum_serit, "serit", "bos")
        self.durum_serit_simge = Simge("bekle", "soluk", 22)
        self.durum_serit_yazi = yazi("Kontrol ediliyor…", sar=True, genislik=70)
        self.durum_serit.pack_start(self.durum_serit_simge, False, False, 0)
        self.durum_serit.pack_start(self.durum_serit_yazi, True, True, 0)
        ic.pack_start(self.durum_serit, False, False, 0)
        self.durum_liste = dikey(16)
        ic.pack_start(self.durum_liste, False, False, 0)
        return dis

    def durum_satiri(self, isaret, baslik, deger):
        simge, renk = {"✔": ("tamam", "yesil"), "✖": ("hata", "kirmizi"), "ℹ": ("bilgi", "soluk")}.get(isaret, ("bilinmez", "amber"))
        s = Gtk.Box(spacing=12)
        s.pack_start(Simge(simge, renk), False, False, 0)
        b = yazi(baslik, "baslik", sar=True)
        b.set_size_request(210, -1)
        s.pack_start(b, False, False, 0)
        s.pack_start(yazi(deger, "deger", sar=True, genislik=60), True, True, 0)
        return s

    def durum_bilgileri(self):
        """Arka planda çalışır. (işaret, başlık, değer) listesi döndürür."""
        S = []
        ok, no, bilgi, bilinmez = "✔", "✖", "ℹ", "?"

        os_ad = "bilinmiyor"
        for s in (dosya_oku("/etc/os-release") or "").splitlines():
            if s.startswith("PRETTY_NAME="):
                os_ad = s.split("=", 1)[1].strip('"')
        S.append((bilgi, "Sistem", os_ad))
        S.append((bilgi, "Tahta adı", panel_adi() or ("panelden henüz gelmedi" if mod_yazisi().endswith("panelden yönetilir") else "panele bağlı değil")))
        S.append((bilgi, "Bilgisayar adı", socket.gethostname()))
        try:
            ip = subprocess.run(["hostname", "-I"], capture_output=True, text=True, timeout=3).stdout.split()
        except Exception:
            ip = []
        S.append((bilgi, "IP adresi", ", ".join(ip) if ip else "yok"))
        try:
            d = shutil.disk_usage("/")
            bos = d.free / 1024 ** 3
            S.append((ok if bos >= 5 else no, "Boş disk", "%.1f GB boş / %.1f GB" % (bos, d.total / 1024 ** 3)))
        except Exception:
            S.append((bilinmez, "Boş disk", "okunamadı"))
        S.append((bilgi, "Saat", time.strftime("%d.%m.%Y %H:%M")))
        try:
            socket.create_connection(("www.eba.gov.tr", 443), timeout=4).close()
            S.append((ok, "İnternet (EBA)", "erişilebilir"))
        except Exception:
            S.append((no, "İnternet (EBA)", "erişilemiyor"))
        S.append((bilgi, "Oturum açan kullanıcı", os.environ.get("USER") or str(os.getuid())))

        # Chrome / Chromium
        chrome_var = shutil.which("google-chrome") or shutil.which("google-chrome-stable") or os.path.isdir("/opt/google/chrome")
        chromium_var = shutil.which("chromium") or shutil.which("chromium-browser")
        for ad, var, yol, kok in (("Chrome ayarları", chrome_var, "/etc/opt/chrome/policies/managed/tahta-ayar.json", "google-chrome"),
                                  ("Chromium ayarları", chromium_var, "/etc/chromium/policies/managed/tahta-ayar.json", "chromium")):
            if not var:
                continue
            m = dosya_oku(yol)
            if not m:
                S.append((no, ad, "uygulanmamış"))
                continue
            try:
                p = json.loads(m)
                n = 0
                try:
                    with open(os.path.expanduser("~/.config/%s/Default/Bookmarks" % kok), encoding="utf-8") as f:
                        cubuk = json.load(f)["roots"]["bookmark_bar"].get("children", [])
                    n = len([c for c in cubuk if c.get("meta_info", {}).get("tahta_ayar") == "1"])
                except Exception:
                    pass
                S.append((ok, ad, "uygulanmış · ana sayfa %s · çubukta %d yer imi" % (p.get("HomepageLocation", "?"), n)))
            except Exception:
                S.append((bilinmez, ad, "dosya var ama okunamadı"))

        # Firefox
        if shutil.which("firefox") or shutil.which("firefox-esr"):
            m = None
            for yol in ("/etc/firefox/policies/policies.json", "/etc/firefox-esr/policies/policies.json",
                        "/usr/lib/firefox-esr/distribution/policies.json", "/usr/lib/firefox/distribution/policies.json"):
                m = dosya_oku(os.path.realpath(yol))
                if m:
                    break
            try:
                p = json.loads(m)["policies"] if m else {}
            except Exception:
                p = {}
            if "uBlock0@raymondhill.net" in p.get("ExtensionSettings", {}):
                n = len([b for b in p.get("Bookmarks", []) if b.get("Placement") == "toolbar" and not b.get("Folder")])
                k = len(p.get("Certificates", {}).get("Install", []))
                S.append((ok, "Firefox ayarları", "uygulanmış · ana sayfa %s · %d yer imi · %d kök sertifika" % (p.get("Homepage", {}).get("URL", "?"), n, k)))
            else:
                S.append((no, "Firefox ayarları", "uygulanmamış"))

        # Mod: kilit kuruluysa otomatik giriş kilidin dosyasında, değilse betiğin
        yonetilen = os.path.isdir("/opt/tahta-kilit")
        uzak = json_dosya(os.path.join(AYAR_DIZIN, "uzak.json"))
        S.append((bilgi, "Mod", "yönetilen (kilit kurulu, panelden güncellenir)" if yonetilen
                  else "kilitsiz (panelden yönetilir)" if uzak.get("okul") else "tek başına (kilit yok, USB'den güncellenir)"))
        yol = (dosya_oku(os.path.join(DURUM_DIZIN, "kurulum-yolu")) or "").strip()
        S.append((bilgi, "Kurulum yolu", {"panel": "panel", "usb": "USB"}.get(yol, "bilinmiyor")))
        m = dosya_oku("/etc/lightdm/lightdm.conf.d/99-tahta-kilit.conf" if yonetilen
                      else "/etc/lightdm/lightdm.conf.d/50-tahta-otomatik-giris.conf")
        kul = None
        for s in (m or "").splitlines():
            if s.strip().startswith("autologin-user="):
                kul = s.split("=", 1)[1].strip()
        if not kul:
            S.append((bilinmez if yonetilen else no, "Otomatik giriş", "kilit dosyasında yok" if yonetilen else "ayarlanmamış"))
        else:
            try:
                import pwd
                pwd.getpwnam(kul)
                S.append((ok, "Otomatik giriş", kul))
            except KeyError:
                S.append((no, "Otomatik giriş", kul + " (bu kullanıcı yok!)"))

        # Öğretmen Dosyaları
        try:
            import pwd
            ev = pwd.getpwnam("ogretmen").pw_dir
            adaylar = [os.path.join(ev, m, KLASOR_ADI) for m in ("Masaüstü", "Desktop")]
            try:
                bulunan = next((a for a in adaylar if os.path.isdir(a)), None)
                if bulunan:
                    n = len([x for x in os.listdir(bulunan) if os.path.isdir(os.path.join(bulunan, x))])
                    S.append((ok, KLASOR_ADI, "%d branş klasörü" % n))
                elif os.access(ev, os.R_OK | os.X_OK):
                    S.append((no, KLASOR_ADI, "yok"))
                else:
                    S.append((bilinmez, KLASOR_ADI, "bu hesaptan görülemiyor (ogretmen hesabında bak)"))
            except PermissionError:
                S.append((bilinmez, KLASOR_ADI, "bu hesaptan görülemiyor (ogretmen hesabında bak)"))
        except KeyError:
            S.append((no, KLASOR_ADI, "ogretmen kullanıcısı yok"))

        # Varsayılan tarayıcı
        try:
            vt = subprocess.run(["xdg-settings", "get", "default-web-browser"], capture_output=True,
                                text=True, timeout=5).stdout.strip()
        except Exception:
            vt = ""
        if vt:
            S.append((ok if "chrom" in vt.lower() else no, "Varsayılan tarayıcı", vt))
        else:
            S.append((bilinmez, "Varsayılan tarayıcı", "okunamadı"))

        # Saat eşitleme
        try:
            es = subprocess.run(["timedatectl", "show", "-p", "NTPSynchronized", "--value"], capture_output=True,
                                text=True, timeout=5).stdout.strip()
        except Exception:
            es = ""
        if es == "yes":
            S.append((ok, "Saat eşitleme", "otomatik eşitleniyor"))
        elif es == "no":
            S.append((no, "Saat eşitleme", "eşitlenmemiş (okul ağı NTP'yi engelliyor olabilir)"))
        else:
            S.append((bilinmez, "Saat eşitleme", "okunamadı"))

        # Kayıt dosyası
        kayit = "/var/log/tahta-kurulum.log"
        if os.path.exists(kayit):
            st = os.stat(kayit)
            S.append((ok, "Kayıt dosyası", "%s · %.0f KB · son: %s" % (kayit, st.st_size / 1024,
                                                                          time.strftime("%d.%m.%Y %H:%M", time.localtime(st.st_mtime)))))
        else:
            S.append((no, "Kayıt dosyası", "henüz yok"))

        # Kendini güncelleme
        ks = kurulu_surum()
        S.append((ok if ks else no, "Tahtaya kurulu araç", ("sürüm " + ks + " · " + KURULU_YOL) if ks else "kurulu değil"))
        S.append((bilgi, "Güncelleme", ("panelden" if yonetilen or uzak.get("okul") else "USB'den yeni sürümle Kur") + " · kanal: "
                  + ("deneme" if kanal_oku() == "deneme" else "kararlı")))
        try:
            su = json.loads(dosya_oku(os.path.join(DURUM_DIZIN, "son-uygulama.json")) or "{}")
        except Exception:
            su = {}
        if su.get("zaman"):
            S.append((ok if su.get("sonuc") == "tamam" else bilinmez if su.get("sonuc") == "uyari" else no,
                      "Son uygulama", "%s · %s · %s" % (su.get("islem", "?"), su.get("sonuc", "?"), su.get("zaman"))))
        son = (dosya_oku(os.path.join(DURUM_DIZIN, "son-guncelleme")) or "").strip()
        if son:
            S.append((bilgi, "Son güncelleme", son))
        S.append((ok, "Yönetici parolası", "saklanmaz, pencere açıldıktan sonraki ilk işlemde sorulur"))

        dz = json_dosya(DUZEN_DOSYA)
        if dz:
            S.append((ok, "Masaüstü düzeni", "sabit · %d simge%s" % (len(dz.get("simgeler", {})) + len(dz.get("sabit", {})), " + görev çubuğu" if dz.get("cubuk") else "")))
        if os.path.exists("/var/lib/tahta-kurulum/fabrika"):
            S.append((bilgi, "İlk açılış ayarlarına dönüş", "bekliyor, tahta yeniden başlayınca uygulanacak"))
        return S

    def durum_yenile(self):
        self.yenile_btn.set_sensitive(False)
        self.durum_saat.set_text("Kontrol ediliyor…")

        def is_():
            try:
                veri = self.durum_bilgileri()
            except Exception as e:
                veri = [("✖", "Hata", str(e))]
            GLib.idle_add(self.durum_goster, veri)

        threading.Thread(target=is_, daemon=True).start()

    def rapor_kaydet(self, _):
        if not self.son_durum:
            self.bilgi("Önce durumu yenile", "Rapor, son kontrolün sonuçlarından hazırlanır.")
            return
        d = Gtk.FileChooserDialog(title="Raporun kaydedileceği klasörü seç (ör. USB bellek)", transient_for=self,
                                  action=Gtk.FileChooserAction.SELECT_FOLDER)
        d.add_buttons("Vazgeç", Gtk.ResponseType.CANCEL, "Kaydet", Gtk.ResponseType.OK)
        if d.run() == Gtk.ResponseType.OK:
            ad = "tahta-raporu-%s-%s.txt" % (socket.gethostname(), time.strftime("%Y%m%d-%H%M"))
            hedef = os.path.join(d.get_filename(), ad)
            satirlar = ["Tahta Ayar %s - durum raporu" % SURUM, time.strftime("%d.%m.%Y %H:%M"), ""]
            genislik = max(len(b) for _, b, _ in self.son_durum)
            satirlar += ["%s  %s  %s" % (i, b.ljust(genislik), v) for i, b, v in self.son_durum]
            satirlar += ["", "© 2026-2027 Mehmet Karadeniz"]
            try:
                with open(hedef, "w", encoding="utf-8") as f:
                    f.write("\n".join(satirlar) + "\n")
                self.bilgi("Rapor kaydedildi", hedef)
            except Exception as e:
                self.bilgi("Kaydedilemedi", str(e))
        d.destroy()

    def durum_goster(self, veri):
        self.son_durum = veri
        self.yenile_btn.set_sensitive(True)
        for c in self.durum_liste.get_children():
            self.durum_liste.remove(c)
        gruplar = {}
        for s in veri:
            gruplar.setdefault(DURUM_GRUP.get(s[1], "Araç ve bakım"), []).append(s)
        for ad in ("Tahta", "Ayarlar", "Araç ve bakım"):
            if ad in gruplar:
                self.durum_liste.pack_start(self.bolum(ad, [self.durum_satiri(*s) for s in gruplar[ad]]), False, False, 0)
        self.durum_liste.show_all()
        kotu = [b for i, b, _ in veri if i == "✖"]
        sinif_sec(self.durum_serit, "uyari" if kotu else "tamam")
        self.durum_serit_simge.ayarla("uyari" if kotu else "tamam", "amber" if kotu else "yesil")
        self.durum_serit_yazi.set_text("%d konu ilgi istiyor: %s" % (len(kotu), ", ".join(kotu)) if kotu else "Denetlenen ayarlarda sorun yok.")
        self.durum_saat.set_text("Son kontrol: " + time.strftime("%H:%M:%S"))
        return False

    # ---------------- Güncelleme ----------------
    def guncelleme_sayfasi(self):
        dis, ic = self.sayfa_yap("Güncelleme", (
            "Kilit-Pano kurulu: yeni sürüm panelden gelir." if KILIT_VAR else
            "Yeni sürüm panelden gelir ya da USB bellekten kurulur." if mod_yazisi().endswith("panelden yönetilir") else
            "Yeni sürümü USB bellekten açıp Kurulum sayfasında Kur'a basın.") + " İnternette yayın varsa buradan da kurulabilir; yalnız imzası doğrulanan sürüm kurulur.")
        self.g_etiket = {}
        satirlar = []
        for k, baslik in (("dosya", "Bu dosyanın sürümü"), ("kurulu", "Tahtaya kurulu sürüm"), ("yayin", "İnternetteki yayın"),
                          ("not", "Yayının notu"), ("son", "Son güncelleme")):
            s = Gtk.Box(spacing=12)
            b = yazi(baslik, "baslik")
            b.set_size_request(210, -1)
            s.pack_start(b, False, False, 0)
            self.g_etiket[k] = yazi("…", "deger", sar=True, genislik=50)
            s.pack_start(self.g_etiket[k], True, True, 0)
            satirlar.append(s)
        self.g_etiket["dosya"].set_text(SURUM)
        self.kanal_kutu = Gtk.ComboBoxText()
        self.kanal_kutu.append("kararli", "Kararlı (tüm tahtalar)")
        self.kanal_kutu.append("deneme", "Deneme (önce bu tahtada dene)")
        self.kanal_yukleniyor = True
        self.kanal_kutu.set_active_id(kanal_oku())
        self.kanal_yukleniyor = False
        self.kanal_kutu.connect("changed", self.kanal_degisti)
        s = Gtk.Box(spacing=12)
        b = yazi("Yayın kanalı", "baslik")
        b.set_size_request(210, -1)
        s.pack_start(b, False, False, 0)
        s.pack_start(self.kanal_kutu, False, False, 0)
        satirlar.append(s)
        ic.pack_start(self.bolum("Sürümler", satirlar), False, False, 0)
        d = Gtk.Box(spacing=8)
        self.guncelle_btn = dugme("Güncelle", self.guncelle, "ana")
        self.guncelle_btn.set_sensitive(False)
        d.pack_start(self.guncelle_btn, False, False, 0)
        d.pack_start(dugme("Denetle", lambda _: self.guncelleme_denetle(), simge="yenile"), False, False, 0)
        self.geri_btn = dugme("Önceki sürüme dön", self.geri_al, simge="geri")
        d.pack_start(self.geri_btn, False, False, 0)
        ic.pack_start(d, False, False, 0)
        return dis

    def guncelleme_denetle(self):
        self.g_etiket["yayin"].set_text("denetleniyor…")
        kanal = self.kanal_kutu.get_active_id() or "kararli"

        def is_():
            kurulu = kurulu_surum()
            son = (dosya_oku(os.path.join(DURUM_DIZIN, "son-guncelleme")) or "").strip()
            try:
                d = yayindaki_surum(kanal)
                hata = None
            except Exception as e:
                d, hata = {}, e
            GLib.idle_add(self.guncelleme_goster, kurulu, son, d, hata)

        threading.Thread(target=is_, daemon=True).start()
        return False

    def guncelleme_goster(self, kurulu, son, d, hata):
        self.g_etiket["kurulu"].set_text(kurulu or "kurulu değil")
        self.g_etiket["son"].set_text(son or "-")
        self.geri_btn.set_sensitive(os.path.isfile(KURULU_YOL + ".yedek"))
        if hata:
            self.g_etiket["yayin"].set_text("alınamadı (internet yok ya da adres engelli)")
            self.g_etiket["not"].set_text("-")
            self.guncelle_btn.set_sensitive(False)
            self.yeni_btn.hide()
            return False
        yayin = str(d.get("surum", "?"))
        karsi = kurulu or SURUM
        yeni = surum_demet(yayin) > surum_demet(karsi) and not d.get("durdur")
        ek = ""
        if d.get("durdur"):
            ek = " · güncellemeler durduruldu"
        elif yeni:
            ek = " · yeni"
        else:
            ek = " · güncel"
        self.g_etiket["yayin"].set_text(yayin + ek)
        self.g_etiket["not"].set_text(d.get("not") or "-")
        self.guncelle_btn.set_sensitive(yeni and not self.calisiyor)
        if yeni:
            self.yeni_btn.set_label("Yeni sürüm " + yayin)
            self.yeni_btn.show()
        else:
            self.yeni_btn.hide()
        return False

    def guncelle(self, _):
        self.yetkili_calistir(["--guncelle", "--asil-yol=" + BETIK], bitince=lambda: self.bilgi(
            "Güncelleme bitti", "Yeni sürümün açılması için aracı kapatıp yeniden aç."))

    def geri_al(self, _):
        if self.soru("Önceki sürüme dönülsün mü?",
                     "Tahtaya kurulu araç bir önceki sürümüne döner. Geri alınan sürüm otomatik "
                     "olarak yeniden kurulmaz.", "Önceki sürüme dön"):
            self.yetkili_calistir(["--geri-al"], bitince=self.guncelleme_denetle)

    def kanal_degisti(self, kutu):
        if self.kanal_yukleniyor:
            return
        self.yetkili_calistir(["--kanal=" + (kutu.get_active_id() or "kararli")], bitince=self.guncelleme_denetle)

    # ---------------- Sıfırla ----------------
    def sifirla_sayfasi(self):
        dis, ic = self.sayfa_yap("Sıfırla", "Her işlem önce onay ister. Öğretmen dosyaları silinmez.")

        def satir(baslik, aciklama, etiket, tikla, *siniflar):
            s = Gtk.Box(spacing=16)
            m = dikey(3)
            m.pack_start(yazi(baslik, "baslik", sar=True, genislik=50), False, False, 0)
            m.pack_start(yazi(aciklama, "alt", sar=True, genislik=62), False, False, 0)
            s.pack_start(m, True, True, 0)
            b = dugme(etiket, tikla, *siniflar)
            b.set_valign(Gtk.Align.CENTER)
            s.pack_end(b, False, False, 0)
            return s, b

        s1, self.sifirla_btn = satir("Bu aracın ayarlarını kaldır", self.sifirla_metni(), "Kaldır…", self.sifirla, "tehlike")
        s2, self.fabrika_btn = satir("İlk açılış ayarlarına döndür", "Yukarıdakine ek olarak görev çubuğu, masaüstü ve görünüm ayarları ilk haline döner. "
                                     "Tahta yeniden başlayınca uygulanır.", "Döndür…", self.fabrika, "tehlike")
        s0, self.oto_btn = satir("Otomatik giriş", "", "", self.oto_giris)
        self.oto_yazi = s0.get_children()[0].get_children()[1]
        ic.pack_start(self.bolum("Oturum", [s0]), False, False, 0)
        ic.pack_start(self.bolum("Seçenekler", [s1, s2]), False, False, 0)
        self.oto_goster()
        return dis

    # Otomatik oturum açma (2.15.0): tek başına açılır / kapanır
    def oto_goster(self):
        acik = os.path.exists(OTO_GIRIS_DOSYA)
        self.oto_btn.set_label("Kapat…" if acik or KILIT_VAR else "Aç…")
        self.oto_btn.set_sensitive(not KILIT_VAR and not self.calisiyor)
        self.oto_yazi.set_text("Kilit kurulu: otomatik girişi kilit yönetir, buradan değişmez." if KILIT_VAR else
                               "Açık. Tahta ogretmen hesabıyla kendiliğinden açılır." if acik else "Kapalı. Tahta giriş ekranıyla açılır.")

    def oto_giris(self, _):
        acik = os.path.exists(OTO_GIRIS_DOSYA)
        if self.soru("Otomatik giriş kapatılsın mı?" if acik else "Otomatik giriş açılsın mı?",
                     "Tahta yeniden başlayınca giriş ekranı gelir. Öteki ayarlar değişmez." if acik else
                     "Tahta yeniden başlayınca ogretmen hesabıyla kendiliğinden açılır.", "Kapat" if acik else "Aç"):
            self.yetkili_calistir(["--oto-giris=" + ("kapat" if acik else "ac")], bitince=self.oto_bitti)

    def oto_bitti(self):
        self.adim_kutulari["giris"].set_active(os.path.exists(OTO_GIRIS_DOSYA))
        self.oto_goster()

    @staticmethod
    def sifirla_metni():
        t = "Tarayıcı ayarları kaldırılır, bilgisayar adı eski haline döner. "
        if KILIT_VAR:
            return t + "Otomatik giriş kilitte kaldığı için değişmez."
        t += "Otomatik giriş kapanır ve tahtaya kurulu araç silinir."
        return t + (" Tahta artık panelden yönetilemez." if mod_yazisi().endswith("panelden yönetilir") else "")

    # ---------------- İşlem ekranı ----------------
    def islem_ekrani(self):
        kaydir = Gtk.ScrolledWindow(hscrollbar_policy=Gtk.PolicyType.NEVER)
        k = dikey(16)
        k.set_property("margin", 32)
        k.set_halign(Gtk.Align.CENTER)
        k.set_size_request(680, -1)
        kaydir.add(k)
        ust = Gtk.Box(spacing=16)
        yan = dikey(4)
        self.i_baslik = yazi("", "islem-baslik", sar=True, genislik=40)
        self.i_simdi = yazi("", "islem-simdi", sar=True, genislik=60)
        yan.pack_start(self.i_baslik, False, False, 0)
        yan.pack_start(self.i_simdi, False, False, 0)
        ust.pack_start(yan, True, True, 0)
        self.i_sayac = yazi("", "sayac", valign=Gtk.Align.END)
        ust.pack_end(self.i_sayac, False, False, 0)
        k.pack_start(ust, False, False, 0)
        self.i_cubuk = Gtk.ProgressBar()
        k.pack_start(self.i_cubuk, False, False, 0)
        self.i_adimlar = dikey(0, "panel")
        self.i_adimlar.set_no_show_all(True)
        k.pack_start(self.i_adimlar, False, False, 0)
        self.i_uyari = sinif(Gtk.Box(spacing=10), "serit", "uyari")
        self.i_uyari.pack_start(Simge("uyari", "amber", 22), False, False, 0)
        self.i_uyari_yazi = yazi("", sar=True, genislik=70)
        self.i_uyari.pack_start(self.i_uyari_yazi, True, True, 0)
        self.i_uyari.show_all()
        self.i_uyari.set_no_show_all(True)
        self.i_uyari.hide()
        k.pack_start(self.i_uyari, False, False, 0)
        self.i_dugmeler = Gtk.Box(spacing=8)
        self.i_dugmeler.pack_start(dugme("Ana ekrana dön", lambda _: self.sayfa_ac(self.sayfalar.get_visible_child_name()), "ana"), False, False, 0)
        self.i_dugmeler.pack_start(dugme("Durumu gör", lambda _: self.sayfa_ac("durum")), False, False, 0)
        self.i_dugmeler.show_all()
        self.i_dugmeler.set_no_show_all(True)
        self.i_dugmeler.hide()
        k.pack_start(self.i_dugmeler, False, False, 0)
        self.i_ayrinti_btn = sinif(Gtk.Button(label="Ayrıntıları göster", halign=Gtk.Align.START), "duz")
        self.i_ayrinti_btn.connect("clicked", lambda _: self.ayrinti(not self.i_gunluk.get_visible()))
        k.pack_start(self.i_ayrinti_btn, False, False, 0)
        self.i_gunluk = sinif(Gtk.ScrolledWindow(min_content_height=220), "cerceve")
        self.cikti = sinif(Gtk.TextView(editable=False, cursor_visible=False, wrap_mode=Gtk.WrapMode.WORD_CHAR, left_margin=12, right_margin=12,
                                        top_margin=10, bottom_margin=10), "gunluk")
        self.i_gunluk.add(self.cikti)
        self.cikti.show()
        self.i_gunluk.set_no_show_all(True)
        k.pack_start(self.i_gunluk, False, False, 0)
        return kaydir

    def ayrinti(self, acik):
        self.i_gunluk.set_visible(acik)
        self.i_ayrinti_btn.set_label("Ayrıntıları gizle" if acik else "Ayrıntıları göster")

    def islem_baslat(self, argumanlar):
        mod = argumanlar[0].split("=")[0]
        self.i_kur = mod == "--kur"
        self.i_oto = mod == "--oto-giris"
        baslik = {"--kur": "Ayarlar uygulanıyor", "--sifirla": "Ayarlar kaldırılıyor", "--fabrika": "İlk ayarlara dönülüyor", "--duzen": "Masaüstü düzeni işleniyor", "--oto-giris": "Otomatik giriş değiştiriliyor",
                  "--guncelle": "Araç güncelleniyor", "--geri-al": "Önceki sürüme dönülüyor", "--kanal": "Yayın kanalı değişiyor"}.get(mod, "İşlem sürüyor")
        self.i_baslik.set_text(baslik)
        self.i_simdi.set_text("Yönetici yetkisi alınıyor…" if os.getuid() else "Başlıyor…")
        sinif_sec(self.i_simdi, None)
        sinif_sec(self.i_cubuk, None)
        self.i_cubuk.set_fraction(0)
        self.i_sayac.set_text("")
        self.uyarilar = []
        self.i_uyari.hide()
        self.i_dugmeler.hide()
        self.ayrinti(False)
        for c in self.i_adimlar.get_children():
            self.i_adimlar.remove(c)
        secili = next((a.split("=", 1)[1].split(",") for a in argumanlar if a.startswith("--adimlar=")), []) if self.i_kur else []
        self.i_plan = []
        self.i_sira = -1
        for kimlik, ad in ISLEM_ADIMLARI:
            if kimlik in secili:
                s = sinif(Gtk.Box(spacing=12), "adim")
                simge = Simge("bekle", "girdi")
                s.pack_start(simge, False, False, 0)
                s.pack_start(yazi(ad), True, True, 0)
                s.show_all()
                self.i_adimlar.pack_start(s, False, False, 0)
                self.i_plan.append((kimlik, ad, s, simge))
        self.i_adimlar.set_visible(bool(self.i_plan))
        self.yigin.set_visible_child_name("islem")
        self.i_nabiz = GLib.timeout_add(120, self.nabiz)

    def nabiz(self):
        if not self.calisiyor:
            return False
        if self.i_sira < 0:
            self.i_cubuk.pulse()
        return True

    def adim_isaretle(self, i, durum):
        _, _, satir, simge = self.i_plan[i]
        sinif_sec(satir, durum)
        simge.ayarla(*{"bitti": ("tamam", "yesil"), "simdi": ("yenile", "dugme"), "hata": ("hata", "kirmizi")}[durum])

    def adim_geldi(self, kimlik):
        i = next((n for n, p in enumerate(self.i_plan) if p[0] == kimlik), -1)
        if i <= self.i_sira:
            return False
        for n in range(max(self.i_sira, 0), i):
            self.adim_isaretle(n, "bitti")
        self.i_sira = i
        self.adim_isaretle(i, "simdi")
        self.i_simdi.set_text(self.i_plan[i][1])
        self.i_sayac.set_text("%d / %d" % (i + 1, len(self.i_plan)))
        self.i_cubuk.set_fraction((i + 0.5) / len(self.i_plan))
        return False

    def yetkili_calistir(self, argumanlar, bitince=None, gecici=()):
        """Yönetici yetkisi gereken işlemler. Parola pencere açıkken bir kez sorulur, betiğe stdin ile verilir."""
        if os.getuid() == 0:
            self.calistir(argumanlar, bitince, gecici)
            return
        if self.parola is None:
            self.parola = self.parola_sor("Bu işlem için " + ETAP_ADMIN + " parolası gerekiyor. "
                                          "Parola hiçbir yere kaydedilmez, pencere kapanınca unutulur.")
        # İptal edilirse betik kendi parola penceresini açar (pkexec)
        self.calistir(argumanlar, bitince, gecici, parola=self.parola)

    def kapanirken(self, _):
        self.parola = None

    # ---------------- Ortak ----------------
    def tema_uygula(self, koyu):
        Simge.koyu = koyu
        self.ayar.set_property("gtk-application-prefer-dark-theme", koyu)
        r = dict(RENK[koyu], dugme_yazi="#8fb4e3" if koyu else "#1d4fc4")
        self.stil.load_from_data(("".join("@define-color %s %s;\n" % x for x in r.items()) + CSS).encode("utf-8"))
        self.tema_simge.ad = "gunes" if koyu else "ay"
        for s in list(Simge.hepsi):
            s.ciz()

    def tema_degistir(self, _):
        self.tema_uygula(not Simge.koyu)

    def pencere(self, baslik, metin, dugmeler, govde=None):
        """Ortak iletişim penceresi. dugmeler: [(etiket, cevap, sınıf)]; son düğme varsayılandır."""
        d = Gtk.Dialog(transient_for=self, modal=True, resizable=False, title=baslik)
        d.set_decorated(False)
        ic = d.get_content_area()
        ic.set_property("margin", 24)
        ic.set_spacing(12)
        ic.pack_start(yazi(baslik, "pencere-baslik", sar=True, genislik=44), False, False, 0)
        m = yazi(metin, "pencere-metin", sar=True, genislik=56)
        ic.pack_start(m, False, False, 0)
        if govde:
            ic.pack_start(govde, False, False, 0)
        alt = Gtk.Box(spacing=8, halign=Gtk.Align.END, margin_top=8)
        for etiket, cevap, sinif_ in dugmeler:
            b = dugme(etiket, lambda _, c=cevap: d.response(c), *([sinif_] if sinif_ else []))
            alt.pack_start(b, False, False, 0)
        ic.pack_start(alt, False, False, 0)
        d.show_all()
        return d, m

    def soru(self, baslik, metin, evet="Devam et", tehlike=False):
        d, _ = self.pencere(baslik, metin, [("Vazgeç", Gtk.ResponseType.CANCEL, None), (evet, Gtk.ResponseType.OK, "tehlike" if tehlike else "ana")])
        cevap = d.run()
        d.destroy()
        return cevap == Gtk.ResponseType.OK

    def bilgi(self, baslik, metin):
        d, _ = self.pencere(baslik, metin, [("Tamam", Gtk.ResponseType.OK, "ana")])
        d.run()
        d.destroy()

    def parola_sor(self, baslik):
        """Parolayı sorar ve doğrular. İptal edilirse None döner."""
        giris = Gtk.Entry(visibility=False, placeholder_text=ETAP_ADMIN + " parolası")
        d, m = self.pencere("Yönetici parolası", baslik, [("Vazgeç", Gtk.ResponseType.CANCEL, None), ("Tamam", Gtk.ResponseType.OK, "ana")], giris)
        giris.connect("activate", lambda _: d.response(Gtk.ResponseType.OK))
        giris.grab_focus()
        try:
            while True:
                if d.run() != Gtk.ResponseType.OK or not giris.get_text():
                    return None
                parola = giris.get_text()
                if parola_dogrula(parola) is False:
                    m.set_text("Parola yanlış. Tekrar deneyin.")
                    giris.set_text("")
                    giris.grab_focus()
                    continue
                return parola
        finally:
            d.destroy()

    def kapanabilir_mi(self, *_):
        return self.calisiyor and not self.soru("İşlem sürüyor", "Pencere şimdi kapanırsa işin sonucu görünmez ve iş yarıda kalabilir.", "Yine de kapat", True)

    def paylas(self, _):
        self.listeleri_kaydet()  # kopya güncel listeleri taşısın
        d = Gtk.FileChooserDialog(title="Betiği kopyalanacak klasörü seç (ör. USB bellek)", transient_for=self,
                                  action=Gtk.FileChooserAction.SELECT_FOLDER)
        d.add_buttons("Vazgeç", Gtk.ResponseType.CANCEL, "Kopyala", Gtk.ResponseType.OK)
        if d.run() == Gtk.ResponseType.OK:
            hedef = os.path.join(d.get_filename(), os.path.basename(BETIK))
            try:
                shutil.copy2(BETIK, hedef)
                self.bilgi("Kopyalandı", hedef)
            except Exception as e:
                self.bilgi("Kopyalanamadı", str(e))
        d.destroy()

    def yaz(self, metin):
        m = re.match(r"^@@ADIM ([a-z-]+)\s*$", metin)
        if m:
            return self.adim_geldi(m.group(1))
        if metin.startswith(("[UYARI]", "[HATA]")):
            self.uyarilar.append(metin.split("]", 1)[1].strip())
        tampon = self.cikti.get_buffer()
        tampon.insert(tampon.get_end_iter(), metin)
        self.cikti.scroll_to_iter(tampon.get_end_iter(), 0, False, 0, 0)
        return False

    def dugmeler(self, acik):
        for b in (self.kur_btn, self.sifirla_btn, self.fabrika_btn, self.geri_btn, self.kanal_kutu, self.duzen_btn):
            b.set_sensitive(acik)
        self.duzen_sil_btn.set_sensitive(acik and os.path.exists(DUZEN_DOSYA))
        self.oto_goster()
        if not acik:
            self.guncelle_btn.set_sensitive(False)

    def calistir(self, argumanlar, bitince=None, gecici=(), temizle=True, parola=None):
        if self.calisiyor:
            return
        self.calisiyor = True
        self.dugmeler(False)
        self.islem_baslat(argumanlar)
        if temizle:
            self.cikti.get_buffer().set_text("")

        def is_parcacigi():
            try:
                # Parola komut satırında değil stdin'de gider (ps ile görünmesin)
                ek = ["--parola-stdin"] if parola else []
                p = subprocess.Popen(["bash", BETIK, *argumanlar, "--adim-isaret", *ek],
                                     stdin=subprocess.PIPE if parola else subprocess.DEVNULL,
                                     stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
                if parola:
                    try:
                        p.stdin.write((parola + "\n").encode("utf-8"))
                        p.stdin.close()
                    except OSError:
                        pass
                for satir in iter(p.stdout.readline, b""):
                    GLib.idle_add(self.yaz, satir.decode("utf-8", "replace").replace("\r", ""))
                kod = p.wait()
            except Exception as e:
                GLib.idle_add(self.yaz, "[HATA] %s\n" % e)
                kod = 1
            for g in gecici:
                try:
                    os.remove(g)
                except OSError:
                    pass
            GLib.idle_add(self.bitti, kod, bitince)

        threading.Thread(target=is_parcacigi, daemon=True).start()

    def bitti(self, kod, bitince):
        self.calisiyor = False
        self.dugmeler(True)
        hal = "hata" if kod else "uyari" if self.uyarilar else "tamam"
        for n in range(len(self.i_plan)):
            if not kod or n < self.i_sira:
                self.adim_isaretle(n, "bitti")
            elif n == max(self.i_sira, 0):
                self.adim_isaretle(n, "hata")
        self.i_baslik.set_text({"tamam": "İşlem tamamlandı", "uyari": "İşlem uyarıyla bitti", "hata": "İşlem tamamlanamadı"}[hal])
        self.i_simdi.set_text("Hata kodu %d. Ayrıntılar aşağıda." % kod if kod else
                              "Otomatik giriş ve bilgisayar adı yeniden başlatınca geçerli olur." if self.i_kur and not KILIT_VAR else "Yeniden başlatınca geçerli olur." if self.i_oto else "Tahta kullanıma hazır.")
        sinif_sec(self.i_simdi, hal)
        sinif_sec(self.i_cubuk, hal)
        self.i_cubuk.set_fraction(1 if not kod else max(0.05, (self.i_sira + 0.5) / max(1, len(self.i_plan))))
        if self.i_plan and not kod:
            self.i_sayac.set_text("%d / %d" % (len(self.i_plan), len(self.i_plan)))
        if self.uyarilar:
            self.i_uyari_yazi.set_text("\n".join(self.uyarilar[:4]) + ("\n… (%d tane daha)" % (len(self.uyarilar) - 4) if len(self.uyarilar) > 4 else ""))
            self.i_uyari.show()
        self.i_dugmeler.show()
        self.ayrinti(bool(kod))
        if kod == 0 and bitince:
            bitince()
        return False

    def yeniden_baslat_sor(self):
        if self.soru("Yeniden başlatılsın mı?", "Değişikliklerin tamamı tahta yeniden başlayınca uygulanır.", "Yeniden başlat"):
            subprocess.Popen(["systemctl", "reboot"])

    def gecici_dosya(self, icerik):
        fd, yol = tempfile.mkstemp(prefix="tahta-liste-", suffix=".txt")
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(icerik + "\n")
        os.chmod(yol, 0o644)
        return yol

    def kur(self, _):
        imler, branslar, hatali = self.listeleri_kaydet()
        if hatali and not self.soru("Eksik yer imleri var",
                                    "Şunların adı ya da adresi eksik:\n\n" + "\n".join(hatali[:10]) +
                                    "\n\nBunlar olmadan devam edilsin mi?"):
            self.sayfa_ac("listeler")
            return
        f_imler = self.gecici_dosya("\n".join(imler))
        f_brans = self.gecici_dosya("\n".join(branslar))
        secili = [k for k, cb in self.adim_kutulari.items() if cb.get_active()]
        ad = tahta_adi_duzelt(self.tahta_adi.get_text())
        try:
            os.makedirs(os.path.dirname(SECIM_DOSYA), exist_ok=True)
            with open(SECIM_DOSYA, "w", encoding="utf-8") as f:
                d = {k: cb.get_active() for k, cb in self.adim_kutulari.items()}
                d["tahta_adi"] = self.tahta_adi.get_text().strip()
                json.dump(d, f, ensure_ascii=False, indent=2)
        except Exception:
            pass
        if not secili and not ad:
            self.bilgi("Hiçbir adım seçilmedi", "En az bir adım seç ya da tahta adı yaz.")
            for g in (f_imler, f_brans):
                os.remove(g)
            return
        arg = ["--kur", "--adimlar=" + ",".join(secili) if secili else "--adimlar=yok",
               "--yer-imleri=" + f_imler, "--branslar=" + f_brans]
        if ad:
            arg.append("--tahta-adi=" + ad)
        arg += ["ogretmen", self.anasayfa.get_text().strip() or "https://www.google.com"]
        if "chrome" in secili and subprocess.run(["pgrep", "-x", "chrome|chromium"], capture_output=True).returncode == 0:
            if not self.soru("Chrome kapatılacak",
                             "Chrome açık. Yer imlerini çubuğa yazmak için Chrome bütün hesaplarda kapatılacak. "
                             "Açık sayfalarda kaydedilmemiş bir şey varsa önce kaydet.\n\nDevam edilsin mi?"):
                for g in (f_imler, f_brans):
                    os.remove(g)
                return
        self.yetkili_calistir(arg, bitince=self.guncelleme_denetle, gecici=(f_imler, f_brans))

    def sifirla(self, _):
        if self.soru("Bu aracın ayarları kaldırılsın mı?",
                     self.sifirla_metni() + " " + KLASOR_ADI + " klasörüne dokunulmaz.", "Ayarları kaldır", True):
            self.yetkili_calistir(["--sifirla"], bitince=self.guncelleme_denetle)

    def fabrika(self, _):
        if self.soru("İlk açılış ayarlarına döndürülsün mü?",
                     self.sifirla_metni() + " Ayrıca tahta yeniden başlayınca etapadmin dışındaki "
                     "tüm kullanıcıların görev çubuğu, masaüstü ve görünüm ayarları ilk haline döner.\n\n"
                     "Dosyalar silinmez. Eski ayarlar her kullanıcının ev klasöründe "
                     ".tahta-yedek-TARİH klasörüne taşınır.", "İlk ayarlara döndür", True):
            self.yetkili_calistir(["--fabrika"], bitince=self.yeniden_baslat_sor)


GLib.set_prgname("tahta-ayar")
p = Pencere()
p.connect("destroy", Gtk.main_quit)
p.show_all()
p.sayfa_ac("kurulum")
Gtk.main()
PY
)"

# Sağlık denetimi: güncellemede yeni sürüm kurulmadan önce çalıştırılır
if [ "${1:-}" = "--saglik" ]; then
  # python3 yoksa (ör. Windows'ta yayınlarken) bu denetim atlanır
  if python3 -c '' >/dev/null 2>&1; then
    python3 -c 'import ast, sys; ast.parse(sys.argv[1])' "$GUI_KOD" || { echo "[HATA] Arayüz kodu bozuk."; exit 1; }
  fi
  echo "$SURUM"
  exit 0
fi

if [ "$#" -eq 0 ] && [ "$(id -u)" -ne 0 ] && { [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; } \
   && command -v python3 >/dev/null 2>&1 && python3 -c 'import gi; gi.require_version("Gtk","3.0"); from gi.repository import Gtk' 2>/dev/null; then
  exec python3 -c "$GUI_KOD" "$(readlink -f "$0")" "$SURUM" "$YER_IMLERI" "$BRANSLAR" "$KLASOR_ADI" "$ANASAYFA_VARSAYILAN" \
    "$ETAP_ADMIN" "$GUNCELLEME_ADRESLERI" "$KURULU_YOL" "$AYAR_DIZIN"
fi

# ---------- Yardımcılar ----------
# Betikteki "# >>> AD >>>" ile "# <<< AD <<<" arasını değiştirir. İçerik 3. parametre.
blok_yaz() {
  BLOK_ICERIK="$3" python3 - "$1" "$2" <<'PY'
import os, re, sys
yol, ad = sys.argv[1:]
with open(yol, encoding="utf-8") as f:
    s = f.read()
m = re.search(r"^# >>> %s >>>\n.*?^# <<< %s <<<$" % (ad, ad), s, re.S | re.M)
if not m:
    sys.exit("[HATA] %s içinde %s bölümü yok" % (yol, ad))
yeni = s[:m.start()] + "# >>> %s >>>\n%s\n# <<< %s <<<" % (ad, os.environ["BLOK_ICERIK"], ad) + s[m.end():]
# Yeni dosyaya yazılıp yerine taşınır: o an çalışan betik eski dosyayı okumaya devam eder
st = os.stat(yol)
gecici = yol + ".blok"
with open(gecici, "w", encoding="utf-8") as f:
    f.write(yeni)
os.chmod(gecici, st.st_mode & 0o7777)
try:
    os.chown(gecici, st.st_uid, st.st_gid)
except OSError:
    pass
os.replace(gecici, yol)
PY
}

# Betikteki bir bölümün içeriğini yazar
blok_oku() {
  python3 - "$1" "$2" <<'PY'
import re, sys
yol, ad = sys.argv[1:]
with open(yol, encoding="utf-8") as f:
    s = f.read()
m = re.search(r"^# >>> %s >>>\n(.*?)\n?^# <<< %s <<<$" % (ad, ad), s, re.S | re.M)
if not m:
    sys.exit(1)
print(m.group(1))
PY
}

# ---------- Parola izleri (2.0.x ve öncesinden kalan) ----------
# Eski sürümler parolayı base64 olarak betik dosyasına yazıyordu (PAROLA bölümü).
PAROLA_IZ_DESEN="^ETAP_PAROLA_KAYIT='[^']+'"
PAROLA_IZ_DIZINLER="/usr/local/bin /usr/local/sbin /home /root /tmp /var/tmp /opt /srv /media /run/media"
# Testlerde gerçek sistem yerine sahte bir kök kullanılabilir
KOK="${TAHTA_TEST_KOK:-}"

# İçinde parola izi olan dosyaları listeler. $1 verilirse en çok o kadar saniye arar; süre dolarsa 3 döner (2.28.1).
# Ağ klasörleri (gvfs) taranmaz: yanıt vermeyen bir paylaşım taramayı durdurabilir.
parola_izli_dosyalar() {
  local d kalan sure="${1:-}" bas=$SECONDS durum
  for d in $PAROLA_IZ_DIZINLER; do
    [ -d "$KOK$d" ] || continue
    kalan=0   # timeout 0: sınırsız
    if [ -n "$sure" ]; then kalan=$((sure - (SECONDS - bas))); [ "$kalan" -gt 0 ] || return 3; fi
    timeout -k 2 "$kalan" find "$KOK$d" \( -name .cache -o -name .gvfs -o -fstype fuse.gvfsd-fuse \) -prune -o -type f -size -4M -print0 2>/dev/null \
      | timeout -k 2 "$kalan" xargs -0 -r grep -lsIE "$PAROLA_IZ_DESEN" 2>/dev/null
    durum=("${PIPESTATUS[@]}")
    case " ${durum[*]} " in *" 124 "*|*" 137 "*) return 3 ;; esac
  done
  return 0
}

# Eski sürümlerin bıraktığı parola izlerini siler. Çıktı: silinen/düzeltilen dosyalar.
# 2.8.5: bütün evleri ve takılı USB'leri dosya dosya taramak uzun sürüyor, saat eşitleme gibi küçük bir iş de bunu
# bekliyordu. "parola_temizle panel": tarama bu tahtada bir kez sorunsuz bittiyse ($DURUM_DIZIN/parola-tarandi)
# atlanır; kurulu araç, yedekler ve geçici dosyalar yine temizlenir. Sıfırlama ve --temizle hep tarar.
# 2.28.1: Tahta Ayar penceresindeki Kur ("parola_temizle kur") da bir kez tarar ve en çok 60 sn bekler. Her Kur'da bütün
# evler sessizce tarandığı için pencere "Ayarlar uygulanıyor"da kalmış görünüyordu. Süre dolarsa tarandı sayılmaz.
parola_temizle() {
  local f n=0 kaldi=0 kurulu yedek sure="" liste bitti=1
  kurulu="$KOK$KURULU_YOL"
  # Eski arayüz parolayı yeniden kaydedebilir: kurulu araç eskiyse bu sürümle değiştirilir
  if [ -f "$kurulu" ] && [ "$(readlink -f "$0")" != "$(readlink -f "$kurulu")" ]; then
    local ks
    ks="$(bash "$kurulu" --saglik 2>/dev/null | tail -1)"
    if [ -z "$ks" ] || surum_yeni_mi "2.1.0" "$ks"; then
      local L
      L="$(blok_oku "$kurulu" LISTELER 2>/dev/null || true)"
      cp "$(readlink -f "$0")" "$kurulu.yeni"
      [ -n "$L" ] && blok_yaz "$kurulu.yeni" LISTELER "$L"
      if bash -n "$kurulu.yeni" && bash "$kurulu.yeni" --saglik >/dev/null 2>&1; then
        chown --reference="$kurulu" "$kurulu.yeni" 2>/dev/null
        chmod --reference="$kurulu" "$kurulu.yeni" 2>/dev/null
        mv -f "$kurulu.yeni" "$kurulu"
        echo "[OK] Kurulu araç ${ks:-?} -> $SURUM (parolasız sürüm)."
      else
        rm -f "$kurulu.yeni"
        echo "[UYARI] Kurulu araç yenilenemedi, yalnız parola satırı silinecek."
      fi
    fi
  fi
  # Eski sürümlerin yedekleri: geri alınırsa parola yeniden kaydedilebilir, silinir
  for yedek in "$kurulu.yedek" "$kurulu.iptal" "$kurulu.yeni"; do
    [ -f "$yedek" ] || continue
    ks="$(bash "$yedek" --saglik 2>/dev/null | tail -1)"
    if [ -z "$ks" ] || surum_yeni_mi "2.1.0" "$ks"; then
      rm -f "$yedek" && echo "[OK] Eski sürüm yedeği silindi: ${yedek#"$KOK"} (${ks:-?})"
    fi
  done
  # Arayüzün ve su geçişinin geçici dosyaları (açık parola içerebilir)
  for f in "$KOK"/tmp/tahta-p-* "$KOK"/tmp/tahta-kurulum.*.sh "$KOK"/var/tmp/tahta-p-*; do
    [ -e "$f" ] || continue
    [ "$(readlink -f "$f")" = "$(readlink -f "$0")" ] && continue  # şu an çalışan kopya
    rm -f "$f" && echo "[OK] Geçici dosya silindi: ${f#"$KOK"}"
  done
  case "${1:-}" in panel|kur) [ -f "$KOK$DURUM_DIZIN/parola-tarandi" ] && return 0 ;; esac
  if [ "${1:-}" = "kur" ]; then
    sure="${TAHTA_TEST_IZ_SURE:-60}"
    echo "[BİLGİ] Eski sürümlerden kalan parola izi aranıyor (bir kez, en çok $sure sn)..."
  fi
  liste="$(parola_izli_dosyalar "$sure")" || bitti=0
  # Kalan her dosyada parola satırı boşaltılır (USB'ye ya da eve kopyalanmış betikler)
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    if sed -i -E "s/$PAROLA_IZ_DESEN/ETAP_PAROLA_KAYIT=''/" "$f"; then
      n=$((n + 1))
      echo "[OK] Parola satırı silindi: ${f#"$KOK"}"
    else
      kaldi=1
      echo "[UYARI] Düzeltilemedi: ${f#"$KOK"}"
    fi
  done <<< "$liste"
  if [ "$bitti" -eq 0 ]; then
    echo "[BİLGİ] Tarama süresi doldu, ayarlar etkilenmez ($n dosya düzeltildi). Tamamı için: sudo tahta-ayar --temizle"
    return 0
  fi
  # Hiç iz bulunmadıysa ikinci kez taranmaz
  if { [ "$n" -eq 0 ] && [ "$kaldi" -eq 0 ]; } || [ -z "$(parola_izli_dosyalar)" ]; then
    mkdir -p "$KOK$DURUM_DIZIN" 2>/dev/null && touch "$KOK$DURUM_DIZIN/parola-tarandi" 2>/dev/null
    echo "[OK] Parola izi temizliği bitti ($n dosya düzeltildi)."
    return 0
  fi
  echo "[UYARI] Bazı dosyalarda parola izi kaldı (salt okunur disk?). --parola-izi ile bak."
  return 1
}

# Chrome'da yer imlerini doğrudan yer imi çubuğuna yazar (klasörsüz).
# Politika (ManagedBookmarks) hep tek bir klasör açtığı için kullanıcının profil dosyası düzenlenir.
# Bizim eklediklerimiz "tahta_ayar" işaretiyle tanınır: yeniden kurulumda yenilenir, sıfırlamada silinir.
# $1 kullanıcı, $2 tarayıcı veri klasörü (ör. ~/.config/google-chrome), $3 yaz|sil
chrome_imleri() {
  local ev
  ev="$(getent passwd "$1" | cut -d: -f6)"
  [ -n "$ev" ] && [ -d "$ev" ] || return 0
  # Tarayıcı açıkken yazılan dosyayı tarayıcı kapanırken kendi bildiğiyle ezer.
  # Bu yüzden önce tarayıcı kapatılır (yalnızca süreç adı tam "chrome"/"chromium" olanlar).
  if pgrep -u "$1" -x 'chrome|chromium' >/dev/null 2>&1; then
    pkill -TERM -u "$1" -x 'chrome|chromium' 2>/dev/null
    local i
    for i in $(seq 1 20); do
      pgrep -u "$1" -x 'chrome|chromium' >/dev/null 2>&1 || break
      sleep 0.5
    done
    if pgrep -u "$1" -x 'chrome|chromium' >/dev/null 2>&1; then
      pkill -KILL -u "$1" -x 'chrome|chromium' 2>/dev/null
      sleep 1
    fi
    echo "[BİLGİ] $1 hesabında açık olan tarayıcı kapatıldı."
  fi
  python3 - "$ev/$2" "$3" "$(id -u "$1")" "$(id -g "$1")" "$YER_IMLERI" <<'PY'
import json, os, sys, time
kok, mod, uid, gid, yer_imleri = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), sys.argv[5]

def sahiplen(yol):
    try:
        os.chown(yol, uid, gid)
    except OSError:
        pass

profiller = []
if os.path.isdir(kok):
    profiller = [os.path.join(kok, d) for d in sorted(os.listdir(kok))
                 if (d == "Default" or d.startswith("Profile ")) and os.path.isdir(os.path.join(kok, d))]
if not profiller:
    if mod != "yaz":
        sys.exit(0)
    # Tarayıcı bu hesapta hiç açılmamış: boş bir profil hazırlanır
    for yol in (os.path.dirname(kok), kok, os.path.join(kok, "Default")):
        if not os.path.isdir(yol):
            os.makedirs(yol)
            sahiplen(yol)
    profiller = [os.path.join(kok, "Default")]

simdi = str(int((time.time() + 11644473600) * 1000000))
bos_klasor = lambda kimlik, ad: {"children": [], "date_added": simdi, "date_modified": "0",
                                  "id": kimlik, "name": ad, "type": "folder"}
toplam = 0
for profil in profiller:
    dosya = os.path.join(profil, "Bookmarks")
    veri = None
    if os.path.isfile(dosya):
        try:
            with open(dosya, encoding="utf-8") as f:
                veri = json.load(f)
        except Exception:
            veri = None
    if veri is None:
        if mod != "yaz":
            continue
        veri = {"roots": {"bookmark_bar": bos_klasor("1", "Yer işareti çubuğu"),
                          "other": bos_klasor("2", "Diğer yer işaretleri"),
                          "synced": bos_klasor("3", "Mobil yer işaretleri")},
                "version": 1}
    cubuk = veri["roots"]["bookmark_bar"]
    # Eski sürümlerin bıraktıkları ve önceki kurulumdan kalanlar çıkarılır
    cubuk["children"] = [c for c in cubuk.get("children", [])
                         if c.get("meta_info", {}).get("tahta_ayar") != "1"]
    if mod == "yaz":
        enbuyuk = [0]
        def tara(dugum):
            try:
                enbuyuk[0] = max(enbuyuk[0], int(dugum.get("id", 0)))
            except ValueError:
                pass
            for c in dugum.get("children", []):
                tara(c)
        for r in veri["roots"].values():
            if isinstance(r, dict):
                tara(r)
        yeni = []
        for satir in yer_imleri.strip().splitlines():
            ad, url = satir.split("|", 1)
            enbuyuk[0] += 1
            yeni.append({"date_added": simdi, "id": str(enbuyuk[0]), "meta_info": {"tahta_ayar": "1"},
                         "name": ad, "type": "url", "url": url})
        cubuk["children"] = yeni + cubuk["children"]
        toplam = len(yeni)
    # Sağlama değeri artık tutmaz; yoksa tarayıcı dosyayı olduğu gibi kabul eder
    veri.pop("checksum", None)
    gecici = dosya + ".tahta-gecici"
    with open(gecici, "w", encoding="utf-8") as f:
        json.dump(veri, f, ensure_ascii=False, indent=3)
    os.replace(gecici, dosya)
    sahiplen(dosya)
    # Yeni Chrome sürümleri (159 vb.) yer imlerini şifreli dosyada tutar ve düz dosyayı ezer.
    # Şifreli dosya kenara alınınca Chrome düz dosyadan yükleyip şifreliyi yeniden oluşturur.
    # Düz dosya Chrome'un son halinin kopyası olduğu için kullanıcının kendi yer imleri kaybolmaz.
    for ad in os.listdir(profil):
        if ad.startswith("Encrypted") and "Bookmarks" in ad and not ad.endswith(".tahta-yedek"):
            os.replace(os.path.join(profil, ad), os.path.join(profil, ad + ".tahta-yedek"))
if mod == "yaz":
    print("[OK] %d yer imi çubuğa eklendi: %s (%d profil)" % (toplam, kok, len(profiller)))
else:
    print("[OK] Yer imleri çubuktan kaldırıldı: %s" % kok)
PY
  # Site simgeleri yalnız asıl kullanıcı için alınır (her site için Chrome açılır, bütün hesaplarda çok uzun sürer)
  [ "$3" = "yaz" ] && [ "$1" = "$KULLANICI" ] && chrome_simgeleri "$1" "$ev/$2"
  return 0
}

# 2.8.1: yer imleri bütün hesaplara yazılır (etapadmin, öğretmenlerin EBA hesapları). Firefox politikası zaten
# herkes için geçerliydi, Chrome'da yalnız ogretmen'e yazılıyordu. $1 tarayıcı veri klasörü
chrome_imleri_herkes() {
  local ad uid ev kabuk
  chrome_imleri "$KULLANICI" "$1" yaz
  while IFS=: read -r ad _ uid _ _ ev kabuk; do
    [ "$uid" -ge 1000 ] && [ "$uid" -lt 60000 ] && [ "$ad" != "$KULLANICI" ] || continue
    [ -n "$ev" ] && [ "$ev" != "/" ] && [ -d "$ev" ] || continue
    case "$kabuk" in */nologin|*/false) continue ;; esac
    chrome_imleri "$ad" "$1" yaz
  done < <(getent passwd)
}

# Site simgeleri (favicon) Chrome'a ancak site bir kez açılınca gelir.
# Bu yüzden her yer imi görünmez (headless) Chrome ile kullanıcının profilinde bir kez açılır.
# İnternet yoksa sessizce geçilir, simgeler ilk tıklamada gelir.
# 2.8.4: her site için yalnız bir kez denenir ($DURUM_DIZIN/simge-denenen); aynı liste yeniden gelince Chrome açılmaz.
# 2.8.6: site başına en çok 15 sn, hepsi için en çok 45 sn. Süreye sığmayan siteler denenmiş sayılmaz, sonraki işte alınır.
# $1 kullanıcı, $2 tarayıcı veri klasörü
chrome_simgeleri() {
  local bas=$SECONDS kalan=0 azami="${TAHTA_TEST_SIMGE_SURE:-45}"
  local bin gecici satir url n=0 yeni=0 denenen="$KOK$DURUM_DIZIN/simge-denenen"
  case "$2" in
    */chromium) bin="$(command -v chromium || command -v chromium-browser || true)" ;;
    *) bin="$(command -v google-chrome-stable || command -v google-chrome || true)" ;;
  esac
  [ -n "$bin" ] && [ -n "$YER_IMLERI" ] || return 0
  command -v runuser >/dev/null 2>&1 || return 0
  gecici="$(mktemp -d)"
  chown "$1": "$gecici"
  while IFS= read -r satir; do
    url="${satir#*|}"
    [ -n "$url" ] || continue
    grep -qxF -- "$2|$url" "$denenen" 2>/dev/null && continue
    if [ $((SECONDS - bas)) -ge "$azami" ]; then kalan=$((kalan + 1)); continue; fi
    yeni=$((yeni + 1))
    mkdir -p "$(dirname "$denenen")" && printf '%s\n' "$2|$url" >> "$denenen"
    # 2.28.1: süresi dolan Chrome zorla kapatılınca bash "Süreç durduruldu" yazıyordu; hata sanılmasın diye grubun çıktısı kapalı
    if { timeout -k 2 15 runuser -u "$1" -- env HOME="$(getent passwd "$1" | cut -d: -f6)" "$bin" \
         --headless=new --no-first-run --disable-gpu --user-data-dir="$2" --profile-directory=Default \
         --virtual-time-budget=8000 --screenshot="$gecici/s.png" "$url" >/dev/null 2>&1; } 2>/dev/null; then
      n=$((n + 1))
    fi
  done <<< "$YER_IMLERI"
  rm -rf "$gecici"
  [ "$kalan" -gt 0 ] && echo "[BİLGİ] $kalan sitenin simgesi sonraki işe kaldı (süre doldu); site açılınca da gelir."
  [ "$yeni" -gt 0 ] || return 0
  if [ "$n" -gt 0 ]; then
    echo "[OK] Site simgeleri alındı ($n site)."
  else
    echo "[BİLGİ] Site simgeleri alınamadı (internet yok?). Siteler ilk açılınca gelir."
  fi
}

# Arayüz parolayı standart girdiden verir (--parola-stdin). Dosyaya ya da komut satırına yazılmaz.
ARGLAR=()
PAROLA_STDIN=0
SALT_OKU=0
for arg in "$@"; do
  case "$arg" in
    --parola-stdin) PAROLA_STDIN=1 ;;
    --durum) SALT_OKU=1; ARGLAR+=("$arg") ;;
    --parola-dosya=*|--parola-kaydet) ;;  # 2.0.x arayüzünden kalma, yok sayılır
    *) ARGLAR+=("$arg") ;;
  esac
done
if [ "$PAROLA_STDIN" -eq 1 ]; then
  IFS= read -r ETAP_PAROLA || true
fi
set -- ${ARGLAR[@]+"${ARGLAR[@]}"}

# su ile yönetici hesabına geçip orada sudo ile root olan yardımcı.
# Parola stdin'den okunur; su sorusuna ve hesap açılınca sudo'ya pty üzerinden verilir.
SU_KOD='
import os, pty, shlex, sys

admin, betik, *arglar = sys.argv[1:]
parola = sys.stdin.readline().rstrip("\n")
isaret = b"TAHTA_HAZIR"
# Yönetici hesabında: yankı kapalı, hazır işareti, parolayı oku ve sudo ya ver
ic = ("stty -echo 2>/dev/null; printf \"%s\\n\" TAHTA_HAZIR; IFS= read -r P; "
      "printf \"%s\\n\" \"$P\" | sudo -S -p \"\" bash -c " +
      shlex.quote("exec bash \"$0\" \"$@\" </dev/null") + " " +
      " ".join(shlex.quote(a) for a in [betik, *arglar]))
os.environ["LC_ALL"] = "C"

pid, fd = pty.fork()
if pid == 0:
    os.execvp("su", ["su", "-", admin, "-c", ic])

asama = 0  # 0: su parolası bekleniyor, 1: hazır işareti bekleniyor, 2: çıktı akıyor
tampon = b""
gosterildi = 0
while True:
    try:
        veri = os.read(fd, 4096)
    except OSError:
        break
    if not veri:
        break
    tampon += veri
    if asama == 0 and b"assword" in tampon:
        os.write(fd, (parola + "\n").encode())
        asama = 1
        gosterildi = len(tampon)
        continue
    if asama == 1:
        i = tampon.find(isaret, gosterildi)
        if i < 0:
            continue
        os.write(fd, (parola + "\n").encode())
        asama = 2
        j = tampon.find(b"\n", i)
        gosterildi = len(tampon) if j < 0 else j + 1
    if asama == 2:
        # Yankı kapanmadıysa bile parola ekrana basılmasın
        sys.stdout.buffer.write(tampon[gosterildi:].replace(parola.encode(), b"***"))
        sys.stdout.buffer.flush()
        gosterildi = len(tampon)
parola = None

_, durum = os.waitpid(pid, 0)
kod = os.WEXITSTATUS(durum) if os.WIFEXITED(durum) else 1
# Parola yanlış ya da hesap yoksa 77: sıradaki hesap denensin
if asama < 2 and (b"Authentication failure" in tampon or b"does not exist" in tampon):
    kod = 77
sys.exit(kod)
'

# Root yardımcı (kilit) zaten root'tur. --durum salt okunur, yetki istemez.
if [ "$(id -u)" -ne 0 ] && [ "$SALT_OKU" -eq 0 ]; then
  # 1) Bu hesapta sudo yetkisi varsa parolayı stdin'den ver, root olarak yeniden başlat
  #    Root kopyanın girdisi kapatılır: parola sonraki komutlara ulaşmaz.
  if [ -n "$ETAP_PAROLA" ] && printf '%s\n' "$ETAP_PAROLA" | sudo -S -p '' -v 2>/dev/null; then
    printf '%s\n' "$ETAP_PAROLA" | sudo -S -p '' bash -c 'exec bash "$0" "$@" </dev/null' "$0" "$@"
    exit $?
  fi

  # 2) Sudo yetkisi yok (ör. ogretmen): su ile yönetici hesabına geç, orada sudo çalışır.
  #    Önce ETAP_ADMIN, yoksa sudo/wheel/admin grubundaki hesaplar denenir.
  if [ -n "$ETAP_PAROLA" ] && command -v python3 >/dev/null 2>&1; then
    ADAYLAR=""
    getent passwd "$ETAP_ADMIN" >/dev/null && ADAYLAR="$ETAP_ADMIN"
    for g in sudo wheel admin; do
      for u in $(getent group "$g" | cut -d: -f4 | tr ',' ' '); do
        [ "$u" = "$(id -un)" ] && continue
        case " $ADAYLAR " in *" $u "*) ;; *) ADAYLAR="$ADAYLAR $u" ;; esac
      done
    done
    # Yönetici hesabı ogretmen'in dosyasını okuyamayabilir: parolasız bir kopya kullanılır
    GECICI="$(mktemp /tmp/tahta-kurulum.XXXXXX.sh)"
    cp "$0" "$GECICI" && chmod 755 "$GECICI"
    for ADMIN in $ADAYLAR; do
      echo "[BİLGİ] Yönetici yetkisi $ADMIN hesabıyla alınıyor..."
      # Parola python'a da su'ya da standart girdiden gider, komut satırında görünmez
      printf '%s\n' "$ETAP_PAROLA" | python3 -c "$SU_KOD" "$ADMIN" "$GECICI" "$@"
      SONUC=$?
      if [ "$SONUC" -ne 77 ]; then
        rm -f "$GECICI"
        exit $SONUC
      fi
      echo "[BİLGİ] $ADMIN hesabına bu parolayla girilemedi."
    done
    rm -f "$GECICI"
  fi

  # 3) Parola verilmedi ya da işe yaramadı: yönetici parolasını pencereyle sor
  if { [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; } && command -v pkexec >/dev/null 2>&1; then
    echo "[BİLGİ] Açılan pencereye yönetici parolasını yaz."
    pkexec bash "$(readlink -f "$0")" "$@"
    exit $?
  fi

  # 4) Terminalden çalışıyorsa sudo parolayı kendisi sorsun
  if [ -t 0 ]; then
    echo "[BİLGİ] Yönetici parolasını yaz."
    sudo bash "$0" "$@"
    exit $?
  fi

  echo "[HATA] Yönetici yetkisi alınamadı. Arayüzü açıp yönetici parolasını gir."
  exit 1
fi

# Yer imi kaynağını "Ad|Adres" satırlarına çevirir. $1: JSON metni, @dosya ya da dosya yolu.
# $2=1 (panel): yalnız JSON ve https kabul edilir. Hata olursa açıklamayı yazar, 1 döner.
yer_imleri_coz() {
  python3 - "$1" "$2" <<'PY'
import json, re, sys
from urllib.parse import urlsplit
kaynak, panel = sys.argv[1], sys.argv[2] == "1"
def hata(m):
    print(m); sys.exit(1)
if kaynak.lstrip().startswith("["):
    metin = kaynak
else:
    yol = kaynak[1:] if kaynak.startswith("@") else kaynak
    try:
        with open(yol, encoding="utf-8") as f:
            metin = f.read(65536)
    except OSError:
        hata("Yer imi dosyası okunamadı.")
KONTROL = re.compile(r"[\x00-\x1f\x7f|]")
if metin.lstrip().startswith("["):
    try:
        liste = json.loads(metin)
    except ValueError:
        hata("Yer imi JSON'u bozuk.")
    if not isinstance(liste, list):
        hata("Yer imleri bir liste olmalı.")
    if len(liste) > 30:
        hata("En çok 30 yer imi olabilir.")
    satirlar = []
    for i, o in enumerate(liste, 1):
        if not isinstance(o, dict) or set(o) - {"ad", "url"}:
            hata("%d. yer imi yalnız 'ad' ve 'url' içermeli." % i)
        ad, url = o.get("ad"), o.get("url")
        if not isinstance(ad, str) or not isinstance(url, str):
            hata("%d. yer iminde ad ya da url yok." % i)
        ad = ad.strip()
        if not 1 <= len(ad) <= 60 or KONTROL.search(ad):
            hata("%d. yer iminin adı 1-60 karakter olmalı, | içermemeli." % i)
        if len(url) > 500 or re.search(r"[\s\x00-\x1f\x7f|'\"<>\\]", url):
            hata("%d. yer iminin adresi geçersiz." % i)
        u = urlsplit(url)
        if u.scheme != "https" or not u.hostname or "." not in u.hostname:
            hata("%d. yer iminin adresi https:// ile başlamalı." % i)
        satirlar.append(ad + "|" + url)
    print("\n".join(satirlar))
elif panel:
    hata("Panelden gelen yer imleri JSON olmalı.")
else:
    print(metin.strip())
PY
}

# ---------- Parametreler ----------
MOD="kur"
TAM_KALDIR=0
GUNCELLE=1
# Kurulum adımları. Arayüzde her biri ayrı seçilir.
ADIMLAR="guncelle chrome firefox varsayilan giris klasor temizlik saat kayit oto"
ADIMLAR_VERILDI=0
TAHTA_ADI=""
KANAL=""
OTO=0
ASIL_YOL=""
KONUMSAL=()
# Panel yolu: makine okunur JSON çıktı, yalnız beyaz listedeki adımlar
JSON=0
PANEL=0
MOD_VERILDI=0
YER_IMI_KAYNAK=""
KURULUM_YOLU=""
PANEL_ADIMLARI="chrome firefox varsayilan klasor temizlik saat"
SISTEM_GUNCELLE=0
GUNCELLENEN=0
GUC_ISLEM=""
DUZEN_ISLEM=""
DUZEN_GELEN=""
OTO_GIRIS_ISLEM=""
SIFIR_SECIM=""
PANEL_VARSAYILAN="chrome firefox varsayilan klasor"
for arg in "$@"; do
  case "$arg" in
    --kur) MOD="kur"; MOD_VERILDI=1 ;;
    --uygula) MOD="kur"; MOD_VERILDI=1; JSON=1; PANEL=1 ;;
    --cek) MOD="cek"; MOD_VERILDI=1 ;;
    --dinle) MOD="dinle"; MOD_VERILDI=1 ;;
    --uzak-iste|--uzak-oturum|--uzak-hazirla) MOD="${arg#--}"; MOD_VERILDI=1 ;;
    --saglik-rapor) MOD="saglik-rapor"; MOD_VERILDI=1 ;;
    --sogutma-testi) MOD="sogutma-testi"; MOD_VERILDI=1 ;;
    --servis-esitle) MOD="servis-esitle"; MOD_VERILDI=1 ;;
    --guc=kapat|--guc=yeniden-baslat|--guc=kilit-kur) MOD="guc"; MOD_VERILDI=1; GUC_ISLEM="${arg#*=}" ;;
    --guc=*) MOD="gecersiz"; MOD_VERILDI=1; JSON=1; PANEL=1 ;;
    --sistem-guncelle) MOD="kur"; MOD_VERILDI=1; JSON=1; PANEL=1; SISTEM_GUNCELLE=1 ;;
    --durum) MOD="durum"; MOD_VERILDI=1 ;;
    --sifirla) MOD="sifirla"; MOD_VERILDI=1 ;;
    --kaldir) MOD="sifirla"; MOD_VERILDI=1; TAM_KALDIR=1 ;;
    --sifirla=betik) MOD="sifirla"; MOD_VERILDI=1; JSON=1; PANEL=1 ;;
    --sifirla=fabrika) MOD="fabrika"; MOD_VERILDI=1; JSON=1; PANEL=1 ;;
    --sifirla=secili:*)
      MOD="sifirla"; MOD_VERILDI=1; JSON=1; PANEL=1; SIFIR_SECIM=" $(printf '%s' "${arg#*:}" | tr ',' ' ') "
      [ -n "${SIFIR_SECIM// /}" ] || MOD="gecersiz"
      for a in $SIFIR_SECIM; do case "$a" in chrome|firefox|varsayilan|duzen) ;; *) MOD="gecersiz" ;; esac; done ;;
    --sifirla=*) MOD="gecersiz"; MOD_VERILDI=1; JSON=1; PANEL=1 ;;
    --fabrika) MOD="fabrika"; MOD_VERILDI=1 ;;
    --duzen=kaydet|--duzen=kaydet-cubuk|--duzen=sil) MOD="duzen"; MOD_VERILDI=1; DUZEN_ISLEM="${arg#*=}" ;;
    --duzen=*) MOD="gecersiz"; MOD_VERILDI=1 ;;
    --oto-giris=ac|--oto-giris=kapat) MOD="oto-giris"; MOD_VERILDI=1; OTO_GIRIS_ISLEM="${arg#*=}" ;;
    --oto-giris-panel=ac|--oto-giris-panel=kapat) MOD="oto-giris"; MOD_VERILDI=1; JSON=1; PANEL=1; OTO_GIRIS_ISLEM="${arg#*=}" ;;
    --oto-giris=*) MOD="gecersiz"; MOD_VERILDI=1 ;;
    --oto-giris-panel=*) MOD="gecersiz"; MOD_VERILDI=1; JSON=1; PANEL=1 ;;
    --duzen-al=@*) MOD="duzen-al"; MOD_VERILDI=1; JSON=1; PANEL=1; DUZEN_GELEN="${arg#*=@}" ;;
    --guncelle) MOD="guncelle"; MOD_VERILDI=1 ;;
    --guncelle-oto) MOD="guncelle"; MOD_VERILDI=1; OTO=1 ;;
    --geri-al) MOD="geri-al"; MOD_VERILDI=1 ;;
    --esitle) MOD="esitle"; MOD_VERILDI=1; JSON=1; PANEL=1 ;;
    --esitle=panel|--esitle=usb) MOD="esitle"; MOD_VERILDI=1; JSON=1; PANEL=1; KURULUM_YOLU="${arg#*=}" ;;
    --esitle=*) MOD="gecersiz"; MOD_VERILDI=1; JSON=1; PANEL=1 ;;
    --kanal=*) MOD="kanal"; KANAL="${arg#*=}" ;;
    --temizle) MOD="temizle" ;;
    --parola-izi) MOD="parola-izi" ;;
    --asil-yol=*) ASIL_YOL="${arg#*=}" ;;
    --adim-isaret) TAHTA_ADIM_ISARET=1 ;;  # 2.8.0: arayüzün ilerleme ekranı (ortam değişkeni sudo'dan geçmez)
    --guncellemesiz) GUNCELLE=0 ;;
    --adimlar=*) ADIMLAR="$(printf '%s' "${arg#*=}" | tr ',' ' ')"; ADIMLAR_VERILDI=1 ;;
    --tahta-adi=*) TAHTA_ADI="${arg#*=}" ;;
    --yer-imleri=*) YER_IMI_KAYNAK="${arg#*=}" ;;
    --branslar=*)
      f="${arg#*=}"
      if [ -r "$f" ]; then BRANSLAR="$(cat "$f")"; else echo "[UYARI] Okunamadı: $f, varsayılan branşlar kullanılıyor."; fi ;;
    *) KONUMSAL+=("$arg") ;;
  esac
done
# Tek başına --yer-imleri=... panelden gelir: listeyi kaydet, yalnız tarayıcılara uygula
if [ -n "$YER_IMI_KAYNAK" ] && [ "$MOD_VERILDI" -eq 0 ]; then
  MOD="yer-imleri"; JSON=1; PANEL=1
fi
PANEL_UYARI=""
if [ "$PANEL" -eq 1 ]; then
  # Panel yolu sabittir: kullanıcı ogretmen, ana sayfa listeden, tahta adı değişmez
  KONUMSAL=()
  if [ -n "$TAHTA_ADI" ]; then
    PANEL_UYARI="Tahta adı panel yolunda değiştirilmez (görünen ad kilit uygulamasında)."
    TAHTA_ADI=""
  fi
  if [ "$MOD" = "yer-imleri" ]; then
    ADIMLAR="chrome firefox kayit"
  elif [ "$MOD" = "kur" ] && [ "$SISTEM_GUNCELLE" -eq 1 ]; then
    # Panelden sistem güncellemesi: başka adım yok, --guncellemesiz yok sayılır
    ADIMLAR="guncelle kayit"; GUNCELLE=1
  elif [ "$MOD" = "kur" ]; then
    [ "$ADIMLAR_VERILDI" -eq 1 ] || ADIMLAR="$PANEL_VARSAYILAN"
    A=""
    for a in $ADIMLAR; do
      case " $PANEL_ADIMLARI " in
        *" $a "*) A="$A $a" ;;
        *) PANEL_UYARI="${PANEL_UYARI:+$PANEL_UYARI }Panel yolunda izinli olmayan adım atlandı: $a." ;;
      esac
    done
    ADIMLAR="${A# } kayit"
  fi
fi
# Yer imleri: GUI'den "Ad|Adres" satırlı dosya, panelden JSON (satır içi ya da @dosya)
YER_IMI_HATA=""
if [ -n "$YER_IMI_KAYNAK" ]; then
  if Y="$(yer_imleri_coz "$YER_IMI_KAYNAK" "$PANEL")"; then
    YER_IMLERI="$Y"
  else
    YER_IMI_HATA="$Y"
  fi
fi
# Yer imi listesini temizle: yalnızca "Ad|http(s)://..." biçimindeki satırlar kalır
YER_IMLERI="$(printf '%s\n' "$YER_IMLERI" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//;s/[[:space:]]*|[[:space:]]*/|/' | grep -E '^[^|]+\|https?://' || true)"
KULLANICI="${KONUMSAL[0]:-ogretmen}"
ANASAYFA="${KONUMSAL[1]:-$ANASAYFA_VARSAYILAN}"
if [ "$GUNCELLE" -eq 0 ]; then
  ADIMLAR=" $ADIMLAR "
  ADIMLAR="${ADIMLAR// guncelle / }"
fi
# İlerleme işareti (2.7.0): Kilit-Pano kurulum penceresi adımları buradan izler. Yalnız TAHTA_ADIM_ISARET=1 iken yazılır.
isaret() { [ "${TAHTA_ADIM_ISARET:-}" = "1" ] && echo "@@ADIM $1"; return 0; }
adim() {
  case " $ADIMLAR " in *" $1 "*) return 0 ;; esac
  return 1
}

# uBlock Origin Lite (MV3). Eski uBlock Origin güncel Chrome'da çalışmıyor.
UBLOCK_ID="ddkjiahejlhfcafbddmgiahcphecmpfh"
GUNCELLEME_URL="https://clients2.google.com/service/update2/crx"

CHROME_DIZINLERI="/etc/opt/chrome/policies/managed /etc/chromium/policies/managed"
CHROME_DOSYA="tahta-ayar.json"
FIREFOX_DOSYALARI="/etc/firefox/policies/policies.json /etc/firefox-esr/policies/policies.json /usr/lib/firefox-esr/distribution/policies.json /usr/lib/firefox/distribution/policies.json"
GDM_CONF="/etc/gdm3/daemon.conf"
LIGHTDM_CONF="/etc/lightdm/lightdm.conf.d/50-tahta-otomatik-giris.conf"
LIGHTDM_ANA="/etc/lightdm/lightdm.conf"
# 1.3 sürümünün dosyaları (artık kurulmuyor, sıfırlamada temizlenir)
EKRAN_BETIK="/usr/local/bin/tahta-ekran-acik"
EKRAN_AUTOSTART="/etc/xdg/autostart/tahta-ekran-acik.desktop"
KAPANIS_CRON="/etc/cron.d/tahta-kapanis"
# İlk açılış ayarlarına dönüş (açılışta, giriş ekranından önce bir kez çalışır)
FABRIKA_ISARET="/var/lib/tahta-kurulum/fabrika"
FABRIKA_BETIK="/usr/local/sbin/tahta-fabrika-uygula"
FABRIKA_SERVIS="/etc/systemd/system/tahta-fabrika.service"
DURUM_DIZIN="/var/lib/tahta-kurulum"
MIMEAPPS_SISTEM="/etc/xdg/mimeapps.list"
KAYIT_DOSYA="/var/log/tahta-kurulum.log"
# Kendini güncelleme
GUNCELLE_SERVIS="/etc/systemd/system/tahta-ayar-guncelle.service"
GUNCELLE_ZAMAN="/etc/systemd/system/tahta-ayar-guncelle.timer"
UYGULA_SERVIS="/etc/systemd/system/tahta-ayar-uygula.service"
BEKLEYEN_AYAR="$DURUM_DIZIN/bekleyen-ayar"
SON_GUNCELLEME="$DURUM_DIZIN/son-guncelleme"
ATLANAN_SURUM="$DURUM_DIZIN/atlanan-surum"
SON_UYGULAMA="$DURUM_DIZIN/son-uygulama.json"
# Otomatik giriş kilit uygulamasının dosyasındadır (2.2.0)
KILIT_LIGHTDM="/etc/lightdm/lightdm.conf.d/99-tahta-kilit.conf"
KILIT_DIZIN="/opt/tahta-kilit"
KURULUM_YOLU_DOSYA="$DURUM_DIZIN/kurulum-yolu"
# 2.12.0: masaüstü düzeni. Kanca, Xsession içinde Cinnamon'dan önce çalışır; düzen kaydedilmemişse kanca da yoktur.
DUZEN_DOSYA="$DURUM_DIZIN/masaustu-duzeni.json"
# 2.16.0: panelin genel ayarı. kilitli (dosya yoksa da): açılışta geri yüklenir, simge sürüklenemez. sabit: sürüklenir, açılışta
# geri döner. pasif: düzene dokunulmaz (kayıt silinmez).
DUZEN_MODU="$DURUM_DIZIN/duzen-modu"
# 2.29.0: kurulum penceresinde seçilen mod ("<mod> <zaman ms>"). Panel bunu bu tahtanın kendi ayarı olarak alana kadar durur.
DUZEN_SECIM="$DURUM_DIZIN/duzen-secim"
DUZEN_KILIT_DIZIN="/usr/local/lib/tahta-ayar/kilit"
DUZEN_ARAC="/usr/local/lib/tahta-ayar/tahta-duzen"
DUZEN_KANCA="/etc/X11/Xsession.d/80tahta-duzen"
# 2.29.0: masaüstündeki "Öğretmen Dosyaları" ve "Gelen" klasörlerinin simgeleri (düzenin modundan bağımsız)
SIMGE_DIZIN="/usr/local/share/tahta-ayar/simgeler"
SIMGE_ARAC="/usr/local/lib/tahta-ayar/klasor-simgesi"
SIMGE_KANCA="/etc/X11/Xsession.d/81tahta-klasor-simgesi"
# Tek başına kurulumda otomatik giriş seçildiyse işaret kalır: kilit kaldırılınca geri açılır
OTO_GIRIS_ISARET="$DURUM_DIZIN/oto-giris"
# Yönetilen mod: kilit uygulaması kurulu
yonetilen_mi() { [ -d "$KOK$KILIT_DIZIN" ]; }
# Kilitsiz okul: panelden okul paketi çekme (2.5.0)
UZAK_AYAR="$AYAR_DIZIN/uzak.json"
UZAK_SURUM="$DURUM_DIZIN/uzak-surum"
SISTEM_YUZDE="/run/tahta-ayar/sistem-yuzde"
# Bu tahtaya özel paketin sürümü (2.6.0)
UZAK_TAHTA_SURUM="$DURUM_DIZIN/uzak-tahta-surum"
SON_CEK="$DURUM_DIZIN/son-cek.json"
PANEL_AD="$DURUM_DIZIN/panel-ad.json"  # 2.8.0: panelde görünen tahta adı
CEK_SERVIS="/etc/systemd/system/tahta-ayar-cek.service"
# 2.7.0: zil dinleyici. Panel paket gönderince hemen uygulanır (kilit uygulamasındaki gibi).
DINLE_SERVIS="/etc/systemd/system/tahta-ayar-dinle.service"
# Zil geldi işareti /run'da durur: açılışta silinir, açılış çalışması zil sanılmaz.
ZIL_ISARET="/run/tahta-ayar/zil"
ZIL_SAYAC="/run/tahta-ayar/zil-sayac"
ZIL_GUNLUK_SINIR=300
ZIL_KOK_VARSAYILAN="https://ppng.io/"
# "Açılışta" seçilen sistem güncellemesi zil ile gelince burada bekler, bir sonraki açılışta yapılır.
SISTEM_BEKLEYEN="$DURUM_DIZIN/uzak-sistem-bekleyen"
# 2.11.0: tahtada bekleyen Kilit-Pano kurulum paketi (USB kurulumu ya da kilidin kaldir.sh --depola'sı koyar)
KILIT_DEPO="/var/lib/tahta-kilit-depo"
# 2.30.0: kilitsiz tahtada uzaktan ekran. Kod ve arka masaüstü programları burada; tahtanın kutu anahtarı yalnız root okur.
UZAK_EKRAN="/var/lib/tahta-ayar-uzak"
UZAK_KUTU="$AYAR_DIZIN/uzak-kutu.json"
# 2.9.1: tahta uzaktan yönetime yeni katıldı (yeni kurulum ya da kilidin kaldırılması). İlk --cek bunu görünce tahtayı hemen
# panel listesine yazar ve katılmadan önce gönderilmiş paketlerin sistem güncellemesini atlar.
UZAK_YENI="$DURUM_DIZIN/uzak-yeni"
UZAK_YARIM="$DURUM_DIZIN/uzak-yarim.json"   # 2.23.0: başlayıp bitmemiş paket
FIRESTORE_ADRES="${TAHTA_TEST_FIRESTORE:-https://firestore.googleapis.com/v1/projects/digitalpano-84947/databases/(default)/documents}"
FIRESTORE_ANAHTAR='AIzaSyB9mFJzlFR-Bm87jn9WbzHlVu-_kzdN1c4'
# ---------- Tahta sağlığı (2.21.0) ----------
# Hafif izleyici iki modda da (kilitli, yalnız betik) çalışır. Kayıt tahtada kalır (/var/log/tahta-saglik, 7 gün); panel yalnız
# istenince okur: --saglik-rapor. İnternete ya da Firestore'a kendiliğinden bir şey gitmez.
SAGLIK_ARAC="/usr/local/lib/tahta-ayar/tahta-saglik"
TAKILDI_ARAC="/usr/local/lib/tahta-ayar/tahta-takildi"   # 2.25.0
TAKILDI_UYGULAMA="/usr/share/applications/tahta-takildi.desktop"
SAGLIK_SERVIS="/etc/systemd/system/tahta-ayar-saglik.service"
SAGLIK_KAYIT="/var/log/tahta-saglik"
saglik_kod() {
  cat <<'PY'
#!/usr/bin/python3
# Tahta Ayar: tahta sağlığı (2.21.0). Mehmet Karadeniz, 2026-2027
#   tahta-saglik izle  -> 15 sn'de bir /proc'a bakar; 5 dakikada bir özet satır, sorun olunca olay yazar (tahta-ayar-saglik.service)
#   tahta-saglik olc   -> şimdi ölçer, son 7 günün olaylarıyla tek satır JSON yazar (panelin "Sağlık" düğmesi)
# Yalnız program adı kaydedilir; pencere başlığı, site ya da dosya adı okunmaz. İnternete bir şey göndermez.
import collections, fcntl, hashlib, http.client, json, mmap, os, re, signal, socket, ssl, subprocess, sys, threading, time
KOK = os.environ.get("TAHTA_TEST_KOK", "")
PROC = os.environ.get("TAHTA_TEST_PROC", "/proc")
DIZIN = KOK + "/var/log/tahta-saglik"
GUN, AZAMI_BOY = 7, 1024 * 1024
TIK, SAYFA = os.sysconf("SC_CLK_TCK"), os.sysconf("SC_PAGE_SIZE")
PARDUS = "Pardus güncellemesi"
ESIK = {"bellek": 92, "islemci": 90, "disk": 45, "isi": 90}
AD = {"electron": "Kilit-Pano", "chrome": "Chrome", "chromium": "Chromium", "firefox-esr": "Firefox", "firefox": "Firefox", "soffice.bin": "LibreOffice",
      "Xorg": "Ekran (Xorg)", "cinnamon": "Masaüstü (Cinnamon)", "nemo-desktop": "Masaüstü (Nemo)", "nemo": "Dosyalar (Nemo)",
      "apt-get": PARDUS, "apt": PARDUS, "dpkg": PARDUS, "unattended-upgr": PARDUS, "packagekitd": PARDUS}

def oku(yol):
    try:
        with open(yol, encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return ""
def islemci():
    s = [int(x) for x in (oku(PROC + "/stat").split("\n", 1)[0].split()[1:9] or [0] * 8)]
    return sum(s), s[3] + s[4], s[4]   # toplam, boş (disk beklemesi dahil), disk beklemesi
def yuk(once, simdi):
    # (işlemci %, disk beklemesi %); sayaç ilerlemediyse 0
    top = simdi[0] - once[0]
    return (max(0, round(100 - (simdi[1] - once[1]) * 100 / top)), max(0, round((simdi[2] - once[2]) * 100 / top))) if top > 0 else (0, 0)
def bellek():
    m = {a: int(b) for a, b in re.findall(r"^(\w+):\s+(\d+)", oku(PROC + "/meminfo"), re.M)}
    t = m.get("MemTotal", 0)
    return {"toplam": t // 1024, "yuzde": round(100 - m.get("MemAvailable", t) * 100 / t) if t else 0,
            "takasMb": (m.get("SwapTotal", 0) - m.get("SwapFree", 0)) // 1024, "takasToplam": m.get("SwapTotal", 0) // 1024}
def isi():
    # Yalnız işlemci algılayıcıları; bozuk algılayıcı (0 ya da 120'den büyük) sayılmaz
    d = []
    for kok, ad, deger in (("/sys/class/hwmon", "name", None), ("/sys/class/thermal", "type", "temp")):
        try:
            adlar = os.listdir(KOK + kok)
        except OSError:
            continue
        for x in adlar:
            y = KOK + kok + "/" + x
            if not re.search(r"coretemp|k10temp|x86_pkg_temp|cpu", oku(y + "/" + ad), re.I):
                continue
            for f in [deger] if deger else [f for f in os.listdir(y) if re.fullmatch(r"temp\d+_input", f)]:
                try:
                    v = int(oku(y + "/" + f)) / 1000
                except ValueError:
                    continue
                if 0 < v < 120:
                    d.append(v)
    return round(max(d)) if d else None
def oom():
    m = re.search(r"^oom_kill (\d+)", oku(PROC + "/vmstat"), re.M)
    return int(m.group(1)) if m else 0
def python_adi(p):
    # "python3 /usr/.../x.py" -> x. Yalnız sistem klasörlerindeki programların adı okunur.
    a = oku(PROC + "/" + p + "/cmdline").split("\0")[1:]
    y = next((x for x in a if not x.startswith("-")), "") if "-c" not in a[:3] else ""
    if "-m" in a[:3] and y:
        return y[:30]
    if not y.startswith(("/usr/", "/opt/", "/etc/", "/var/lib/")):
        return "Python programı"
    l = [re.sub(r"\.py$", "", x) for x in y.split("/") if x]
    while len(l) > 2 and l[-1].lower() in ("main", "__main__", "app", "run", "start", "src", "bin", "lib"):
        l.pop()
    return {"tahta-saglik": "Sağlık günlüğü"}.get(l[-1], l[-1])
def surecler():
    # { ad: [işlemci tıkı, MB, adet] }. MB: başka süreçlerle ortak olmayan bellek (toplanınca şişmesin).
    r = {}
    try:
        pidler = [p for p in os.listdir(PROC) if p.isdigit()]
    except OSError:
        return r
    for p in pidler:
        s = oku(PROC + "/" + p + "/stat")
        i, j = s.find("("), s.rfind(")")
        if i < 0 or j < 0:
            continue
        a, b = s[j + 2:].split(), oku(PROC + "/" + p + "/statm").split()
        if len(a) < 13 or len(b) < 3 or b[1] == "0":   # çekirdek iş parçacığı
            continue
        ad = s[i + 1:j]
        ad = python_adi(p) if re.fullmatch(r"python[\d.]*", ad) else ad
        x = r.setdefault(AD.get(ad, ad), [0, 0, 0])
        x[0] += int(a[11]) + int(a[12]); x[1] += max(0, int(b[1]) - int(b[2])) * SAYFA / 1048576; x[2] += 1
    return r
def en_cok(once, simdi, sure, n=5):
    # İşlemci yüzdesi bir çekirdeğe göre değil, bütün işlemciye göre
    cek = os.cpu_count() or 1
    l = [{"ad": ad[:30], "mb": round(v[1]), "cpu": round(max(0, v[0] - once.get(ad, [0])[0]) * 100 / TIK / sure / cek) if sure > 0 else 0, "adet": v[2]} for ad, v in simdi.items()]
    s = sorted(l, key=lambda x: -x["mb"])[:n]
    return s + [x for x in sorted(l, key=lambda x: -x["cpu"])[:3] if x["cpu"] >= 5 and x not in s]

def acilis_sn():
    return float((oku(PROC + "/uptime").split() or ["0"])[0])
def dosya(z):
    return DIZIN + "/" + time.strftime("%Y-%m-%d", time.localtime(z)) + ".jsonl"
def yaz(k):
    try:
        os.makedirs(DIZIN, exist_ok=True)
        y = dosya(k["z"])
        if os.path.exists(y) and os.path.getsize(y) > AZAMI_BOY:
            return
        with open(y, "a", encoding="utf-8") as f:
            f.write(json.dumps(k, ensure_ascii=False, separators=(",", ":")) + "\n")
    except OSError:
        pass
def kayitlar():
    try:
        adlar = sorted(a for a in os.listdir(DIZIN) if re.fullmatch(r"\d{4}-\d\d-\d\d\.jsonl", a))[-GUN - 1:]
    except OSError:
        return []
    l = []
    for a in adlar:
        for s in oku(DIZIN + "/" + a).splitlines():
            try:
                k = json.loads(s)
                if isinstance(k, dict) and isinstance(k.get("z"), int):
                    l.append(k)
            except ValueError:   # elektrik kesilince yarım kalan satır
                pass
    return l
def eskiyi_sil():
    try:
        for a in sorted(x for x in os.listdir(DIZIN) if x.endswith(".jsonl"))[:-GUN]:
            os.remove(DIZIN + "/" + a)
    except OSError:
        pass

# ---- 2.27.0: tahta bir anda donup kapatılırsa son durumu ve bilinen nedeni kalsın ----
def dosya_yaz(ad, v):
    try:
        os.makedirs(DIZIN, exist_ok=True)
        with open(DIZIN + "/" + ad + ".yeni", "w", encoding="utf-8") as f:
            json.dump(v, f, ensure_ascii=False, separators=(",", ":"))
        os.replace(DIZIN + "/" + ad + ".yeni", DIZIN + "/" + ad)
    except OSError:
        pass
def son_durum(b):
    # Önceki açılıştan kalan son ölçümler; başka açılışınsa ya da dosya yarım kaldıysa None
    try:
        v = json.loads(oku(DIZIN + "/son.json") or "{}")
        o = [x for x in v["o"] if len(x) == 4] if v["b"] == b else []
        return {"z": int(v["z"]), "prog": v["prog"][:4], "olcu": {"cpu": max(x[0] for x in o), "bellek": max(x[1] for x in o), "disk": max(x[2] for x in o), "isi": max((x[3] or 0) for x in o) or None}} if o else None
    except (ValueError, KeyError, TypeError):
        return None
NEDENLER = (("ekranKarti", r"GPU HANG|\*ERROR\*.*(?:hang|timed out)"), ("disk", r"I/O error|Medium Error|failed command|EXT4-fs error|ata\d+(?:\.\d+)?: (?:hard resetting link|exception Emask)"),
            ("kilitlenme", r"soft lockup|hard LOCKUP|rcu.*detected.*stall|blocked for more than \d+ seconds"), ("cekirdek", r"Kernel panic|\bOops\b|BUG: (?!soft lockup)|general protection fault"),
            ("donanim", r"\[Hardware Error\]"), ("isi", r"critical temperature|temperature above threshold"), ("bellek", r"Out of memory|oom-kill"), ("guc", r"[Pp]ower key pressed"))
def donma_nedeni(b):
    # Önceki açılışın çekirdek ve güç düğmesi kaydı; yalnız kapanmadan önceki son 10 dakika
    if not re.fullmatch(r"[0-9a-f-]{32,36}", b or "") and not KOK:
        return []
    k = "_BOOT_ID=" + (b or "").replace("-", "")
    l = re.findall(r"^(\d+)(?:\.\d+)? (.*)$", komut(["journalctl", k, "_TRANSPORT=kernel", "+", k, "SYSLOG_IDENTIFIER=systemd-logind", "-n", "600", "-q", "--no-pager", "-o", "short-unix"], 20), re.M)
    if not l:
        return []
    son = "\n".join(m for z, m in l if int(z) >= int(l[-1][0]) - 600)
    return [ad for ad, desen in NEDENLER if re.search(desen, son)]
def ani_listesi():
    # Panelin üstündeki "sık düzgün kapanmıyor" uyarısı için son 7 günün zamanları
    s = time.time() - GUN * 86400
    dosya_yaz("ani.json", {"l": sorted({k["bas"] for k in kayitlar() if k.get("tur") == "ani" and isinstance(k.get("bas"), int) and k["bas"] > s})[-10:]})

def izle():
    aralik = float(os.environ.get("TAHTA_TEST_ARALIK", "15"))
    ozet_tur = int(os.environ.get("TAHTA_TEST_OZET", "20"))
    azami_tur = int(os.environ.get("TAHTA_TEST_TUR", "0"))
    acilis_no = oku(PROC + "/sys/kernel/random/boot_id").strip()
    eskiyi_sil()
    son = kayitlar()
    # Son kayıt "kapanis" değilse ve o günden beri tahta yeniden açıldıysa: fişten çekilmiş ya da donup kapatılmıştır
    onceki = [k for k in son if k.get("k") == "basladi"]
    if onceki and son[-1].get("k") != "kapanis" and onceki[-1].get("b") != acilis_no:
        eski_b = onceki[-1].get("b")
        sd = son_durum(eski_b) or {}
        ani_z = max(son[-1]["z"], sd.get("z", 0))
        ani = {"z": int(time.time()), "k": "olay", "tur": "ani", "bas": ani_z, "son": ani_z, **{a: sd[a] for a in ("prog", "olcu") if a in sd}}
        yaz(ani)
        def neden_bak():
            time.sleep(0 if KOK else 60)   # açılışı yormasın
            n = donma_nedeni(eski_b)
            if n:
                yaz({**ani, "z": int(time.time()), "neden": n})   # aynı olay, nedeniyle
        threading.Thread(target=neden_bak, daemon=True).start()
    yaz({"z": int(time.time()), "k": "basladi", "b": acilis_no, "u": int(acilis_sn())})
    ani_listesi()
    istek_hazirla()
    son_istek, son_bildirim, halka = istek_zamani(), 0, collections.deque(maxlen=max(1, round(300 / aralik)) if aralik >= 1 else 20)
    def bildirimi_yaz(simdi_cpu):
        # Öğretmen "Tahta takıldı"ya dokundu: son 5 dakikanın en yüksekleri ve şu an en çok yoranlar
        z, b = int(time.time()), bellek()
        h = list(halka) or [(0, b["yuzde"], 0, None)]
        # 2.26.0: panelin en üstündeki uyarı için son bildirim ayrı dosyada durur
        try:
            with open(DIZIN + "/bildirim.json.yeni", "w") as f:
                json.dump({"z": z, "cpu": round(max(x[0] for x in h)), "bellek": round(max([x[1] for x in h] + [b["yuzde"]]))}, f)
            os.replace(DIZIN + "/bildirim.json.yeni", DIZIN + "/bildirim.json")
        except OSError:
            pass
        yaz({"z": z, "k": "olay", "tur": "bildirim", "bas": z, "son": z, "en": 0, "prog": en_cok(sur, surecler(), time.monotonic() - sur_z)[:4],
             "olcu": {"cpu": max(x[0] for x in h), "bellek": max([x[1] for x in h] + [b["yuzde"]]), "disk": max(x[2] for x in h), "isi": max((x[3] or 0) for x in h) or None, "eba": gecikme("www.eba.gov.tr") if not KOK else 25}})
    def dur(*_):
        for t in list(acik):
            bitir(t)
        yaz({"z": int(time.time()), "k": "kapanis"})
        sys.exit(0)
    signal.signal(signal.SIGTERM, dur); signal.signal(signal.SIGINT, dur)
    acik, ust = {}, {}   # sürmekte olan olaylar; art arda eşiği aşan ölçüm sayısı
    def baslat(t, deger, z):
        acik[t] = {"z": z, "k": "olay", "tur": t, "bas": z, "son": z, "en": deger, "prog": en_cok(sur, surecler(), time.monotonic() - sur_z)[:4]}
        yaz({**acik[t], "acik": 1})   # tahta donup kapatılırsa da kalsın
    def bitir(t):
        o = acik.pop(t); o["z"] = int(time.time()); yaz(o)
    sur, sur_z, i0, oom0, son_prog = surecler(), time.monotonic(), islemci(), oom(), []
    t0, birikim, tur = time.monotonic(), [], 0
    while True:
        bitis = time.monotonic() + aralik
        while time.monotonic() < bitis:
            time.sleep(max(0, min(1, aralik, bitis - time.monotonic())))
            y = istek_zamani()
            if y != son_istek:
                son_istek = y
                if time.monotonic() - son_bildirim >= 60 or not son_bildirim:   # üst üste basma tek kayıt
                    son_bildirim = time.monotonic(); bildirimi_yaz(0)
        z, t1, i1, b, s = int(time.time()), time.monotonic(), islemci(), bellek(), isi()
        gecen, (cpu, disk) = t1 - t0, yuk(i0, i1)
        # monotonic uyku kipinde ilerlemez: gecikme gerçekten tahtanın donmasıdır
        if gecen > aralik + 10:
            yaz({"z": z, "k": "olay", "tur": "donma", "bas": z - round(gecen - aralik), "son": z, "en": round(gecen - aralik), "prog": en_cok(sur, surecler(), t1 - sur_z)[:4]})
        o1 = oom()
        if o1 > oom0:
            yaz({"z": z, "k": "olay", "tur": "kapatildi", "bas": z, "son": z, "en": o1 - oom0, "prog": en_cok(sur, surecler(), t1 - sur_z)[:4]})
        oom0 = o1
        for t, deger, ardarda in (("bellek", b["yuzde"], 1), ("islemci", cpu, 2), ("disk", disk, 2), ("isi", s or 0, 2)):
            if t in ("islemci", "disk") and acilis_sn() < 180:   # açılıştaki yük olağandır
                continue
            if deger >= ESIK[t]:
                ust[t] = max(0, ust.get(t, 0)) + 1
                if t in acik:
                    acik[t]["son"] = z; acik[t]["en"] = max(acik[t]["en"], deger)
                elif ust[t] >= ardarda:
                    baslat(t, deger, z)
            else:
                ust[t] = min(0, ust.get(t, 0)) - 1
                if t in acik and ust[t] <= -3:
                    bitir(t)
        birikim.append((cpu, b["yuzde"], disk, s)); halka.append((cpu, b["yuzde"], disk, s)); tur += 1
        if tur % 240 == 30:   # saatte bir bakılır, günde bir sayılır
            pardus_zamani()
        if tur % 5760 == 40:   # açılıştan 10 dakika sonra ve günde bir: disk sayaçları
            try:
                d = disk_kimlik(); disk_gecmisi(d["smart"] if d else None)
            except Exception:
                pass
        if len(birikim) >= ozet_tur:
            n = len(birikim)
            yaz({"z": z, "k": "ozet", "a": acilis_no, "c": round(sum(x[0] for x in birikim) / n), "cm": max(x[0] for x in birikim), "bm": max(x[1] for x in birikim),
                 "d": max(x[2] for x in birikim), "s": max((x[3] or 0) for x in birikim) or None})
            birikim = []; eskiyi_sil()
        if tur % 4 == 0:   # program yükü son bir dakikaya göre
            yeni = surecler()
            son_prog = en_cok(sur, yeni, time.monotonic() - sur_z)[:4]; sur, sur_z = yeni, time.monotonic()
        if tur % 4 == 0 or b["yuzde"] >= 80 or cpu >= 85 or (s or 0) >= 80:   # dakikada bir, tahta zorlanıyorsa her ölçümde
            dosya_yaz("son.json", {"b": acilis_no, "z": z, "o": list(halka)[-4:], "prog": son_prog})
        i0, t0 = i1, time.monotonic()
        if azami_tur and tur >= azami_tur:
            dur()

def komut(l, sure=6):
    if KOK:   # sınamada komut yerine hazır çıktı
        return oku(KOK + "/komut/" + os.path.basename(l[0]))
    try:
        return subprocess.run(l, capture_output=True, text=True, timeout=sure).stdout
    except (OSError, subprocess.SubprocessError):
        return ""
def gecikme(ad):
    t = time.monotonic()
    try:
        socket.create_connection((ad, 443), timeout=4).close()
        return round((time.monotonic() - t) * 1000)
    except OSError:
        return None
def olaylar(l, simdi):
    # Başlangıç satırı ("acik") ile bitiş satırı birleşir. Bitişi olmayan olay: tahta o sırada kapandı ya da sürüyor.
    d = {}
    for k in l:
        if k.get("k") != "olay" or not isinstance(k.get("bas"), int) or k["bas"] < simdi - GUN * 86400:
            continue
        o = {a: k[a] for a in ("tur", "bas", "son", "en", "acik", "olcu", "neden") if a in k}
        o["prog"] = [{a: p.get(a) for a in ("ad", "mb", "cpu")} for p in k.get("prog", [])[:3] if isinstance(p, dict)]
        d[(k.get("tur"), k["bas"])] = o
    return sorted(d.values(), key=lambda o: -o["bas"])
def acilislar(l, simdi):
    # Her açılış: ac, kap (son kayıt), duzgun. Servis güncellemede yeniden başlasa da aynı açılıştır (boot_id).
    d = []
    for k in l:
        if k.get("k") == "basladi":
            if not d or d[-1]["b"] != k.get("b"):
                d.append({"b": k.get("b"), "ac": k["z"] - (k.get("u") or 0), "kap": k["z"], "duzgun": False})
        elif k.get("tur") == "ani":   # önceki açılışa aittir, yeni açılışta yazılır
            if d and isinstance(k.get("bas"), int):
                x = d[-2] if len(d) > 1 and k["bas"] < d[-1]["ac"] else d[-1]   # neden sonradan eklenince yeni açılış başlamış olur
                x["kap"] = max(x["kap"], k["bas"])
            continue
        if d:
            d[-1]["kap"] = k["z"]; d[-1]["duzgun"] = k.get("k") == "kapanis"
    simdiki = oku(PROC + "/sys/kernel/random/boot_id").strip()
    return [{"ac": x["ac"], "kap": None, "duzgun": True} if x["b"] == simdiki else {a: x[a] for a in ("ac", "kap", "duzgun")}
            for x in reversed(d) if x["kap"] > simdi - GUN * 86400][:40]
# ---- Yalnız istenince bakılanlar (2.23.0). Okunamayan ölçüm yazılmaz; hiçbiri diske ya da ayara dokunmaz. ----
def sayi_oku(y):
    try:
        return int(oku(y).strip())
    except ValueError:
        return None
def kok_disk():
    # Pardus'un kurulu olduğu diskin adı (sda, nvme0n1)
    d = os.stat("/").st_dev
    y = os.path.realpath("/sys/dev/block/%d:%d" % (os.major(d), os.minor(d)))
    if os.path.exists(y + "/partition"):
        y = os.path.dirname(y)
    ad = os.path.basename(y)
    return ad if re.fullmatch(r"sd[a-z]+|nvme\d+n\d+|mmcblk\d+", ad) and os.path.exists("/dev/" + ad) else None
def smart_coz(b):
    # 512 baytlık SMART tablosu: 30 kayıt x 12 bayt (kimlik, bayrak, değer, en kötü, 6 bayt ham)
    if sum(b) & 255:
        return None
    a = {}
    for i in range(30):
        k = b[2 + 12 * i:14 + 12 * i]
        if k[0]:
            a[k[0]] = (k[3], int.from_bytes(k[5:9], "little"))
    if not a:
        return None
    saat = a[9][1] & 0xFFFFFF if 9 in a else None
    omur = next((a[k][0] for k in (231, 233, 202, 177) if k in a and 0 < a[k][0] <= 100), None)
    return {"yenidenAyrilan": a.get(5, (0, 0))[1] & 0xFFFF, "bekleyen": a.get(197, (0, 0))[1] & 0xFFFF, "okunamayan": a.get(198, (0, 0))[1] & 0xFFFF,
            "kablo": a.get(199, (0, 0))[1] & 0xFFFF, "saat": saat if saat is not None and saat < 200000 else None, "omur": omur}
def disk_kimlik():
    ad = kok_disk() if not KOK else None
    if not ad:
        return None
    r = {"ad": oku("/sys/block/%s/device/model" % ad).strip()[:40] or ad, "donen": sayi_oku("/sys/block/%s/queue/rotational" % ad) == 1, "smart": None}
    if ad.startswith("sd"):
        try:
            f = os.open("/dev/" + ad, os.O_RDONLY | os.O_NONBLOCK)
            try:
                b = bytearray(516); b[0], b[2], b[3] = 0xB0, 0xD0, 1   # HDIO_DRIVE_CMD: SMART READ DATA (yalnız okur)
                fcntl.ioctl(f, 0x031F, b, True)
                r["smart"] = smart_coz(bytes(b[4:516]))
            finally:
                os.close(f)
        except OSError:
            pass
    return r
def disk_gecmisi(s=None):
    # Günde bir kayıt (en çok 400): onarılan ve okunamayan bölüm sayısı artıyor mu? s: bugünün SMART değeri
    y = DIZIN + "/disk.json"
    try:
        l = [x for x in json.loads(oku(y) or "[]") if isinstance(x, list) and len(x) == 2 and isinstance(x[0], str) and isinstance(x[1], int)]
    except ValueError:
        l = []
    if s:
        n, g = s["yenidenAyrilan"] + s["bekleyen"] + s["okunamayan"], time.strftime("%Y-%m-%d")
        if not l or l[-1] != [g, n]:
            l = ([x for x in l if x[0] != g] + [[g, n]])
            l = l[:1] + l[1:][-399:]   # ilk ölçüm hep kalır
            try:
                os.makedirs(DIZIN, exist_ok=True)
                with open(y + ".yeni", "w") as f:
                    json.dump(l, f)
                os.replace(y + ".yeni", y)
            except OSError:
                pass
    if not l:
        return None
    once = [x for x in l if x[1] != l[-1][1]]
    return {"ilkGun": l[0][0], "ilk": l[0][1], "simdi": l[-1][1], "onceki": once[-1][1] if once else None, "degisti": next((x[0] for x in l if x[0] > once[-1][0]), None) if once else None}
def disk_hizi():
    # En çok 48 MB sıralı ve 40 küçük okuma, en çok 2 saniye; önbelleği doldurmaz (O_DIRECT)
    ad = kok_disk() if not KOK else None
    if not ad:
        return None
    try:
        boy = (sayi_oku("/sys/block/%s/size" % ad) or 0) * 512
        if boy < 2 ** 30:
            return None
        f, m = os.open("/dev/" + ad, os.O_RDONLY | os.O_DIRECT), mmap.mmap(-1, 2 ** 20)
        try:
            bas = (boy // 3) // 2 ** 20 * 2 ** 20; t = time.monotonic(); n = 0
            while n < 48 and time.monotonic() - t < 1.2:
                os.preadv(f, [m], bas + n * 2 ** 20); n += 1
            hiz = n / max(0.001, time.monotonic() - t)
            k, t, n = memoryview(m)[:4096], time.monotonic(), 0
            while n < 40 and time.monotonic() - t < 0.8:
                os.preadv(f, [k], (int.from_bytes(os.urandom(6), "little") % (boy // 4096)) * 4096); n += 1
            gec = (time.monotonic() - t) * 1000 / n
            k.release()
        finally:
            os.close(f)
        return {"mbSn": round(hiz), "gecikmeMs": round(gec, 1)}
    except (OSError, ValueError, BufferError):
        return None
def kisilma():
    # İşlemcinin sıcaktan kendini kaç kez yavaşlattığı (bu açılışta)
    kok, l = KOK + "/sys/devices/system/cpu", []
    try:
        for x in os.listdir(kok):
            if re.fullmatch(r"cpu\d+", x):
                l.append(sayi_oku(kok + "/" + x + "/thermal_throttle/core_throttle_count"))
    except OSError:
        return None
    l = [x for x in l if x is not None]
    return max(l) if l else None
def acilis_suresi():
    p = dict(x.split("=", 1) for x in komut(["systemctl", "show", "-p", "FinishTimestampMonotonic"]).splitlines() if "=" in x)
    try:
        sn = round(int(p["FinishTimestampMonotonic"]) / 1e6)
    except (KeyError, ValueError):
        return None
    if sn <= 0:   # açılış henüz bitmedi
        return None
    yavas = []
    for ad, dk, s in re.findall(r"([\w@.:\\-]+\.(?:service|mount|device)) (?:@\S+(?: \d[\d.]*m?s)? )?\+(?:(\d+)min )?([\d.]+m?s)", komut(["systemd-analyze", "critical-chain", "--no-pager"])):
        v = (int(dk or 0) * 60 + float(s.rstrip("ms"))) if not s.endswith("ms") else 0
        if v >= 3:
            yavas.append({"ad": re.sub(r"\.(service|mount|device)$", "", ad)[:40], "sn": round(v)})
    return {"sn": sn, "yavas": sorted(yavas, key=lambda x: -x["sn"])[:3]}
def ag_kalitesi():
    yol = None
    for x in oku(PROC + "/net/route").splitlines()[1:]:
        a = x.split()
        if len(a) > 7 and a[1] == "00000000" and a[2] != "00000000" and (yol is None or int(a[6]) < yol[2]):
            yol = (a[0], ".".join(str(int(a[2][i:i + 2], 16)) for i in (6, 4, 2, 0)), int(a[6]))
    if not yol:
        return None
    n = KOK + "/sys/class/net/" + yol[0]
    kablosuz, hiz = os.path.exists(n + "/wireless"), sayi_oku(n + "/speed")
    r = {"kablosuz": kablosuz, "hiz": hiz if not kablosuz and hiz and hiz > 0 else None, "hata": sayi_oku(n + "/statistics/rx_crc_errors"), "kayip": None, "ms": None}
    m = re.search(r"inet ([\d.]+/\d+)", komut(["ip", "-4", "-o", "addr", "show", "dev", yol[0], "scope", "global"]))
    r["adres"] = m.group(1) if m else None
    p = komut(["ping", "-n", "-q", "-c", "20", "-i", "0.2", "-W", "1", yol[1]], 8)
    k, g = re.search(r"([\d.]+)% packet loss", p), re.search(r"= [\d.]+/([\d.]+)/", p)
    if k and float(k.group(1)) < 100:   # hiç yanıt yoksa ağ geçidi ping'e kapalıdır, kayıp sayılmaz
        r["kayip"], r["ms"] = round(float(k.group(1))), round(float(g.group(1)), 1) if g else None
    return r
def dokunmatik():
    # Doğrudan dokunulan ekran (INPUT_PROP_DIRECT). kopma: son 7 günde USB'den kaç kez düştüğü
    kok = KOK + "/sys/class/input"
    try:
        adlar = sorted(x for x in os.listdir(kok) if re.fullmatch(r"event\d+", x))
    except OSError:
        return None
    for x in adlar:
        try:
            if not int((oku(kok + "/" + x + "/device/properties").split() or ["0"])[-1], 16) & 2:
                continue
        except ValueError:
            continue
        usb = [y for y in os.path.realpath(kok + "/" + x).split("/") if re.fullmatch(r"\d+-[\d.]+", y)]
        return {"var": True, "ad": oku(kok + "/" + x + "/device/name").strip()[:40], "usb": usb[-1] if usb else None}
    return {"var": False}
def grafik():
    # Masaüstü ve tarayıcı ekran kartını (/dev/dri) açmış mı; açmadıysa çizimi işlemci yapıyordur
    def acik(p):
        try:
            return any(os.readlink(PROC + "/" + p + "/fd/" + f).startswith("/dev/dri/") for f in os.listdir(PROC + "/" + p + "/fd"))
        except OSError:
            return None
    r = {"surucu": None, "masaustu": None, "tarayici": None}
    for x in ("card0", "card1"):
        y = KOK + "/sys/class/drm/" + x + "/device/driver"
        if r["surucu"] is None and os.path.exists(y):
            r["surucu"] = os.path.basename(os.path.realpath(y))
    sekme = 0
    for p in os.listdir(PROC):
        if not p.isdigit():
            continue
        ad = oku(PROC + "/" + p + "/comm").strip()
        if ad == "cinnamon":
            r["masaustu"] = acik(p)
        elif ad in ("chrome", "chromium"):
            c = oku(PROC + "/" + p + "/cmdline").replace("\0", " ")   # Chrome yeniden adlandırınca ayraç boşluk olur
            if "--type=gpu-process" in c:
                r["tarayici"] = acik(p)
            elif "--type=renderer" in c and "--extension-process" not in c:
                sekme += 1
    return r, sekme
def saat_farki():
    # Tahtanın saati ile internet saati (sn). Saat yanlışsa sertifika da geçmez; yalnız tarih okunduğu için denetlenmez.
    if KOK:
        return None
    from email.utils import parsedate_to_datetime
    for ad in ("ppng.io", "www.eba.gov.tr"):
        try:
            b = http.client.HTTPSConnection(ad, timeout=4, context=ssl._create_unverified_context())
            t = time.time(); b.request("HEAD", "/"); d = b.getresponse().getheader("Date"); b.close()
            if d:
                return round((t + time.time()) / 2 - parsedate_to_datetime(d).timestamp())
        except (OSError, http.client.HTTPException, ValueError, TypeError):
            pass
    return None
def pardus():
    m = re.search(r'^PRETTY_NAME="?([^"\n]+)', oku(KOK + "/etc/os-release"), re.M)
    c = komut(["apt-get", "-s", "-q", "-o", "Debug::NoLocking=true", "dist-upgrade"], 10)
    try:
        yas = int((time.time() - os.stat(KOK + "/var/lib/apt/lists").st_mtime) / 86400)
    except OSError:
        yas = None
    return {"ad": m.group(1)[:40] if m else None, "bekleyen": len(re.findall(r"^Inst ", c, re.M)) if c else None, "listeGun": yas, "yarim": bool(komut(["dpkg", "--audit"]).strip())}
def cekirdek_kaydi():
    # Son 7 günün çekirdek kaydından: çöken programlar, ekran kartı kilitlenmesi, USB kopmaları
    c = komut(["journalctl", "_TRANSPORT=kernel", "--since=-7d", "-q", "--no-pager", "-o", "cat"], 9)
    cok = {}
    for ad in re.findall(r"^(?:traps: )?([^\[\n]{1,20})\[\d+\](?:: segfault at| trap | general protection)", c, re.M):
        ad = AD.get(ad.strip(), ad.strip()); cok[ad] = cok.get(ad, 0) + 1
    return {"coken": [{"ad": a, "adet": n} for a, n in sorted(cok.items(), key=lambda x: -x[1])[:5]], "ekranKarti": len(re.findall(r"GPU HANG|\*ERROR\*.*(?:hang|timed out)", c)),
            "kopma": re.findall(r"usb (\d+-[\d.]+): USB disconnect", c)}
# ---- 2.25.0: bekleyen Pardus güncellemesi (günde bir), gece açık kalma, fan, bellek modülleri, "Tahta takıldı" düğmesi ----
ISTEK = KOK + "/run/tahta-saglik/takildi"
def pardus_say():
    # Ayrı serviste çalışır (apt belleği günlüğün sınırını aşar). Paket listesi 7 günden eskiyse önce yenilenir.
    p = pardus()
    if p["listeGun"] is None or p["listeGun"] >= 7:
        komut(["apt-get", "update", "-qq", "-o", "DPkg::Lock::Timeout=5", "-o", "Acquire::http::Timeout=20", "-o", "Acquire::https::Timeout=20"], 300)
        p = pardus()
    if p["bekleyen"] is not None:
        os.makedirs(DIZIN, exist_ok=True)
        with open(DIZIN + "/pardus.json.yeni", "w") as f:
            json.dump({"z": int(time.time()), "bekleyen": p["bekleyen"], "yarim": p["yarim"]}, f)
        os.replace(DIZIN + "/pardus.json.yeni", DIZIN + "/pardus.json")
def pardus_zamani():
    try:
        z = json.loads(oku(DIZIN + "/pardus.json") or "{}").get("z", 0)
    except (ValueError, AttributeError):
        z = 0
    if time.time() - z < 20 * 3600 or KOK:
        return
    try:
        subprocess.Popen(["systemd-run", "--quiet", "--collect", "--unit=tahta-ayar-pardus-say", "-p", "Nice=15", "-p", "IOSchedulingClass=idle", "-p", "MemoryMax=400M", "-p", "RuntimeMaxSec=400",
                          "/usr/bin/python3", os.path.realpath(sys.argv[0]), "pardus"], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except OSError:
        pass
def istek_hazirla():
    # Öğretmen oturumunun yazabildiği tek dosya; içeriği okunmaz, yalnız değişme zamanına bakılır
    try:
        os.makedirs(os.path.dirname(ISTEK), exist_ok=True); os.chmod(os.path.dirname(ISTEK), 0o755)
        if not os.path.exists(ISTEK):
            open(ISTEK, "w").close()
        os.chmod(ISTEK, 0o666)
    except OSError:
        pass
def istek_zamani():
    try:
        return os.lstat(ISTEK).st_mtime_ns
    except OSError:
        return 0
def gece_acik(l):
    # Son 7 günde 01.00-05.00 arasında çalışırken görüldüğü gece sayısı
    return len({time.strftime("%Y-%m-%d", time.localtime(k["z"])) for k in l if k.get("k") == "ozet" and 1 <= time.localtime(k["z"]).tm_hour < 5 and k["z"] > time.time() - GUN * 86400})
def fanlar():
    d = []
    try:
        for x in sorted(os.listdir(KOK + "/sys/class/hwmon")):
            y = KOK + "/sys/class/hwmon/" + x
            d += [v for v in (sayi_oku(y + "/" + f) for f in sorted(os.listdir(y)) if re.fullmatch(r"fan\d+_input", f)) if v is not None]
    except OSError:
        pass
    return d[:6] or None
def bellek_modulleri():
    # SMBIOS tür 17: yuva başına bir kayıt. 0x0C boy (MB; 15. bit KB), 0x7FFF ise 0x1C'deki uzun boy
    kok, m, yuva = KOK + "/sys/firmware/dmi/entries", [], 0
    try:
        adlar = [x for x in os.listdir(kok) if x.startswith("17-")]
    except OSError:
        return None
    for x in adlar:
        try:
            with open(kok + "/" + x + "/raw", "rb") as f:
                b = f.read()
        except OSError:
            continue
        if len(b) < 0x0E:
            continue
        yuva += 1
        n = int.from_bytes(b[0x0C:0x0E], "little")
        if n == 0x7FFF and len(b) >= 0x20:
            n = int.from_bytes(b[0x1C:0x20], "little") & 0x7FFFFFFF
        elif n & 0x8000:
            n = (n & 0x7FFF) // 1024
        if 0 < n != 0xFFFF:
            m.append(n)
    return {"moduller": sorted(m, reverse=True)[:8], "yuva": yuva} if yuva else None
def orta(l):
    l = sorted(l)
    return l[len(l) // 2] if l else None
def isi_yuk(l):
    # Son 7 günün 5 dakikalık özetlerinden: boştayken ve yükteyken olağan sıcaklık (tahtaları karşılaştırmak için)
    o = [(k.get("c") or 0, k["s"]) for k in l if k.get("k") == "ozet" and isinstance(k.get("s"), int)]
    bos, yuk_ = [s for c, s in o if c < 15], [s for c, s in o if c >= 40]
    return {"bos": orta(bos) if len(bos) >= 3 else None, "yuk": orta(yuk_) if len(yuk_) >= 3 else None}
def islemci_modeli():
    m = re.search(r"^model name\s*:\s*(.+)", oku(PROC + "/cpuinfo"), re.M)
    return re.sub(r"\s+", " ", re.sub(r"\(R\)|\(TM\)|CPU|@.*", "", m.group(1))).strip()[:40] if m else None
def sogut():
    # Soğutma testi: 2 sn boş, 14 sn tam yük, 5 sn soğuma. 90 derecede kendini durdurur. Yük düşük önceliklidir.
    sure, soguma, adim = (float(x) for x in os.environ.get("TAHTA_TEST_SOGUT", "14,5,0.5").split(","))
    def bit(**k):
        print(json.dumps(k), flush=True); os._exit(0)
    i0, b = islemci(), []
    for _ in range(4):
        time.sleep(adim); b.append(isi())
    if None in b:
        bit(durum="algilayici-yok")
    bas = round(sum(b) / len(b))
    if bas >= 75:
        bit(durum="sicak", bas=bas)
    if yuk(i0, islemci())[0] >= 50:
        bit(durum="mesgul", bas=bas)
    k0, cocuk, t0 = kisilma(), [], time.monotonic()
    for _ in range(os.cpu_count() or 1):
        p = os.fork()
        if p == 0:
            signal.signal(signal.SIGTERM, signal.SIG_DFL)
            while time.monotonic() - t0 < sure + 1:   # ana süreç ölse de kendisi biter
                hashlib.pbkdf2_hmac("sha512", b"tahta", b"sogutma", 5000)
            os._exit(0)
        cocuk.append(p)
    egri, durdu = [], False
    try:
        while time.monotonic() - t0 < sure:
            time.sleep(adim); s = isi() or bas; egri.append((time.monotonic() - t0, s))
            if s >= ESIK["isi"]:
                durdu = True
                break
    finally:
        for p in cocuk:
            try:
                os.kill(p, 9); os.waitpid(p, 0)
            except OSError:
                pass
    gecen, t1, son = time.monotonic() - t0, time.monotonic(), []
    while time.monotonic() - t1 < soguma:
        time.sleep(adim); son.append((time.monotonic() - t1, isi() or bas))
    en, bir = max(s for _, s in egri), sure * 3 / 14
    k1 = kisilma()
    bit(durum="tamam", bas=bas, en=en, ilk3=max(s for t, s in egri if t <= bir + adim) - bas, dus3=en - min(s for t, s in son if t <= soguma * 3 / 5 + adim), son=son[-1][1], sn=round(gecen, 1), durdu=durdu,
        kisilma=max(0, k1 - k0) if k0 is not None and k1 is not None else None, egri=[s for _, s in egri][::2][:20], model=islemci_modeli())
def ek_olcumler(cpu, disk_bekleme, sure=11):
    r = {"diskHiz": disk_hizi() if cpu < 70 and disk_bekleme < 25 else None, "kisilma": kisilma()}
    isler = {"diskSaglik": disk_kimlik, "acilisSure": acilis_suresi, "agKalite": ag_kalitesi, "dokunma": dokunmatik, "grafik": grafik, "saatFarki": saat_farki, "pardus": pardus, "cekirdek": cekirdek_kaydi}
    def yap(ad, f):
        try:
            r[ad] = f()
        except Exception:   # tek ölçüm bozulursa ötekiler yine gider
            r[ad] = None
    l = [threading.Thread(target=yap, args=x, daemon=True) for x in isler.items()]
    for t in l:
        t.start()
    son = time.monotonic() + sure
    for t in l:
        t.join(max(0, son - time.monotonic()))
    r = {k: r.get(k) for k in ["diskHiz", "kisilma", *isler]}
    try:
        r["diskGecmis"] = disk_gecmisi((r["diskSaglik"] or {}).get("smart"))
    except Exception:
        r["diskGecmis"] = None
    kl = kayitlar()
    r["isiYuk"], r["model"], r["geceAcik"], r["fan"], r["ram"] = isi_yuk(kl), islemci_modeli(), gece_acik(kl), fanlar(), bellek_modulleri()
    g, c, d = r.pop("grafik"), r.pop("cekirdek"), r["dokunma"]
    r["grafik"], r["sekme"] = g if g else (None, None)
    r["coken"], r["ekranKarti"] = (c["coken"], c["ekranKarti"]) if c else (None, None)
    if d and d.get("var"):
        usb = d.pop("usb"); d["kopma"] = c["kopma"].count(usb) if c and usb else None
    return r
def olc():
    sure = float(os.environ.get("TAHTA_TEST_OLCUM", "5"))
    i0, s0, t0 = islemci(), surecler(), time.monotonic()
    ag = {"eba": gecikme("www.eba.gov.tr"), "panel": gecikme("ppng.io")} if not KOK else {"eba": 20, "panel": 30}
    time.sleep(max(0.2, sure - (time.monotonic() - t0)))
    i1, s1, gecen = islemci(), surecler(), time.monotonic() - t0
    cpu, disk = yuk(i0, i1)
    v = os.statvfs(KOK + "/" if KOK else "/")
    hata = None
    if not KOK:
        hata = len(re.findall(r"I/O error|Medium Error|critical medium error|failed command", komut(["journalctl", "-k", "-b", "-q", "--no-pager", "-o", "cat"])))
    oturum = set()
    for s in komut(["loginctl", "list-sessions", "--no-legend"]).splitlines() if not KOK else []:
        k = dict(x.split("=", 1) for x in komut(["loginctl", "show-session", s.split()[0], "-p", "Name", "-p", "Type", "-p", "Class"]).splitlines() if "=" in x)
        if k.get("Class") == "user" and k.get("Type") in ("x11", "wayland"):
            oturum.add(k.get("Name"))
    ek = ek_olcumler(cpu, disk)
    l, simdi = kayitlar(), int(time.time())
    ol = olaylar(l, simdi)
    gunler = {}
    for k in l:
        if k.get("k") == "ozet":
            g = gunler.setdefault(time.strftime("%Y-%m-%d", time.localtime(k["z"])), {"n": 0, "c": 0, "bm": 0, "s": 0})
            g["n"] += 1; g["c"] += k.get("c") or 0; g["bm"] = max(g["bm"], k.get("bm") or 0); g["s"] = max(g["s"], k.get("s") or 0)
    print(json.dumps({
        "zaman": simdi, "acikSn": int(acilis_sn()), "cekirdek": os.cpu_count() or 1,
        "cpu": cpu, "diskBekleme": disk, "bellek": bellek(), "isi": isi(),
        "disk": {"bosMb": v.f_bavail * v.f_frsize // 1048576, "toplamMb": v.f_blocks * v.f_frsize // 1048576, "hata": hata}, "ag": ag,
        "prog": en_cok(s0, s1, gecen), "oturum": len(oturum), "guncelleme": PARDUS in s1 and s1[PARDUS][0] > s0.get(PARDUS, [0])[0],
        "yenidenBaslat": os.path.exists(KOK + "/var/run/reboot-required"), "izleniyor": bool(l) and simdi - l[-1]["z"] < 900, "ilk": l[0]["z"] if l else None,
        "acilislar": acilislar(l, simdi), "olaySayi": len(ol), "olaylar": ol[:40],
        "gunler": [{"gun": g, "cpu": round(x["c"] / x["n"]), "bellek": x["bm"], "isi": x["s"] or None} for g, x in sorted(gunler.items())][-GUN:], **ek}, ensure_ascii=False), flush=True)
    os._exit(0)   # süresi dolan ölçüm beklenmez

{"izle": izle, "olc": olc, "sogut": sogut, "pardus": pardus_say}.get(sys.argv[1] if len(sys.argv) > 1 else "", lambda: sys.exit("izle ya da olc"))()
PY
}
if [ "$MOD" = "sogutma-testi" ]; then
  [ -n "$KOK" ] || [ "$(id -u)" -eq 0 ] || { echo "[HATA] --sogutma-testi root ister."; exit 1; }
  if [ -z "$KOK" ] && [ -x "$SAGLIK_ARAC" ] && command -v systemd-run >/dev/null 2>&1; then
    exec systemd-run --quiet --pipe --wait --collect --unit=tahta-ayar-sogutma -p Nice=10 -p MemoryMax=200M -p RuntimeMaxSec=26 /usr/bin/python3 "$SAGLIK_ARAC" sogut 2>/dev/null </dev/null
  fi
  python3 <(saglik_kod) sogut
  exit $?
fi
if [ "$MOD" = "saglik-rapor" ]; then
  [ -n "$KOK" ] || [ "$(id -u)" -eq 0 ] || { echo "[HATA] --saglik-rapor root ister."; exit 1; }
  # Ayrı ve düşük öncelikli serviste çalışır: çağıran servisin bellek sınırına takılmaz, dersi yavaşlatmaz.
  if [ -z "$KOK" ] && [ -x "$SAGLIK_ARAC" ] && command -v systemd-run >/dev/null 2>&1; then
    CIKTI="$(systemd-run --quiet --pipe --wait --collect -p Nice=10 -p IOSchedulingClass=idle -p MemoryMax=400M -p RuntimeMaxSec=25 /usr/bin/python3 "$SAGLIK_ARAC" olc 2>/dev/null </dev/null)"
    [ -n "$CIKTI" ] && { printf '%s\n' "$CIKTI"; exit 0; }
  fi
  python3 <(saglik_kod) olc
  exit $?
fi
# "Tahta takıldı" düğmesi (2.25.0): öğretmen dokununca günlüğe o an işaretlenir. Yönetici yetkisi istemez, soru sormaz.
takildi_kod() {
  cat <<'PY'
#!/usr/bin/python3
# Tahta Ayar: "Tahta takıldı" düğmesi. Mehmet Karadeniz, 2026-2027
import os
import gi
gi.require_version("Gtk", "3.0"); gi.require_version("Gdk", "3.0")
from gi.repository import Gdk, GLib, Gtk
try:
    fd = os.open("/run/tahta-saglik/takildi", os.O_WRONLY)
    os.write(fd, b"."); os.close(fd)
    yazi, alt = "Kaydedildi, teşekkürler", "Bu andaki durum incelenmek üzere kaydedildi."
except OSError:
    yazi, alt = "Kaydedilemedi", "Lütfen bilişim öğretmenine bildirin."
c = Gtk.CssProvider()
c.load_from_data(b"window{background:#1e3a5f}.b{color:#fff;font-size:26px;font-weight:600}.a{color:#c8d6e8;font-size:17px}")
Gtk.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), c, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
w = Gtk.Window(type=Gtk.WindowType.POPUP); w.set_position(Gtk.WindowPosition.CENTER)
k = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8, margin=34)
for m, s in ((yazi, "b"), (alt, "a")):
    e = Gtk.Label(label=m); e.get_style_context().add_class(s); k.add(e)
w.add(k); w.show_all()
GLib.timeout_add(3500, Gtk.main_quit); Gtk.main()
PY
}
takildi_yaz() {
  local uyg="$KOK$TAKILDI_UYGULAMA" arac="$KOK$TAKILDI_ARAC" d
  takildi_kod | cmp -s - "$arac" || { takildi_kod > "$arac.yeni" && chmod 755 "$arac.yeni" && mv -f "$arac.yeni" "$arac"; }
  if [ ! -f "$uyg" ]; then
    mkdir -p "$(dirname "$uyg")"
    printf '[Desktop Entry]\nType=Application\nName=Tahta takıldı\nComment=Tahta yavaşladığında ya da takıldığında dokunun\nExec=/usr/bin/python3 %s\nIcon=dialog-warning\nTerminal=false\nCategories=Utility;\n' "$TAKILDI_ARAC" > "$uyg"; chmod 644 "$uyg"
  fi
  # Masaüstüne öğretmen hesabıyla kopyalanır. Nemo yeni simgeyi boş kareye koyar, ötekiler oynamaz.
  d="$(getent passwd "$KULLANICI" 2>/dev/null | cut -d: -f6)"
  [ -n "$KOK" ] && d="$KOK/home/$KULLANICI"
  [ -n "$d" ] || return 0
  for d in "$d/Masaüstü" "$d/Desktop"; do
    [ -d "$d" ] || continue
    if [ ! -e "$d/tahta-takildi.desktop" ]; then
      if [ -n "$KOK" ]; then install -m 755 "$uyg" "$d/tahta-takildi.desktop"
      else runuser -u "$KULLANICI" -- install -m 755 "$uyg" "$d/tahta-takildi.desktop" 2>/dev/null; fi
    fi
    break
  done
  return 0
}
saglik_esitle() {
  [ -f "$KOK$KURULU_YOL" ] || return 0
  local birim degisti=0
  birim="[Unit]
Description=Tahta Ayar: tahta sagligi ve takilma gunlugu
[Service]
Type=simple
ExecStart=/usr/bin/python3 $SAGLIK_ARAC izle
Restart=on-failure
RestartSec=60
MemoryMax=48M

[Install]
WantedBy=multi-user.target"
  mkdir -p "$(dirname "$KOK$SAGLIK_ARAC")" "$(dirname "$KOK$SAGLIK_SERVIS")"
  if ! saglik_kod | cmp -s - "$KOK$SAGLIK_ARAC"; then
    saglik_kod > "$KOK$SAGLIK_ARAC.yeni" && chmod 755 "$KOK$SAGLIK_ARAC.yeni" && mv -f "$KOK$SAGLIK_ARAC.yeni" "$KOK$SAGLIK_ARAC"; degisti=1
  fi
  takildi_yaz
  if [ "$(cat "$KOK$SAGLIK_SERVIS" 2>/dev/null)" != "$birim" ]; then printf '%s\n' "$birim" > "$KOK$SAGLIK_SERVIS"; degisti=1; fi
  [ -z "$KOK" ] || return 0
  if [ "$degisti" -eq 1 ]; then
    systemctl daemon-reload
    systemctl enable tahta-ayar-saglik.service >/dev/null 2>&1
    systemctl restart tahta-ayar-saglik.service >/dev/null 2>&1
  fi
  return 0
}
# 2.21.0: ortak oturumda parola kaydedilmesin. Politikası önceden yazılmış tahtada adım yeniden çalıştırılmadan eklenir;
# tarayıcı ayarı hiç yapılmamış tahtaya dokunulmaz.
parola_politikasi_ekle() {
  local f l=()
  for f in $CHROME_DIZINLERI; do l+=("$KOK$f/$CHROME_DOSYA"); done
  for f in $FIREFOX_DOSYALARI; do l+=("$KOK$f"); done
  python3 - "${l[@]}" <<'PY'
import json, os, sys
for yol in sys.argv[1:]:
    try:
        with open(yol, encoding="utf-8") as f:
            v = json.load(f)
        if yol.endswith("policies.json"):
            p = v["policies"]
            if "uBlock0@raymondhill.net" not in p.get("ExtensionSettings", {}):
                continue
            ek = {"PasswordManagerEnabled": False, "OfferToSaveLogins": False, "DisableFirefoxAccounts": True}
        else:
            p, ek = v, {"PasswordManagerEnabled": False, "BrowserSignin": 0, "SyncDisabled": True, "AutofillCreditCardEnabled": False}
        if all(p.get(k) == d for k, d in ek.items()):
            continue
        p.update(ek)
        with open(yol + ".yeni", "w", encoding="utf-8") as f:
            json.dump(v, f, ensure_ascii=False, indent=2)
        os.chmod(yol + ".yeni", 0o644)
        os.replace(yol + ".yeni", yol)
        print("[OK] Parola kaydetme kapatıldı: " + yol)
    except (OSError, ValueError, KeyError, TypeError, AttributeError):
        pass
PY
}
# Açılış servisi yalnız tek başına modda ve uzak.json varken durur. Kilit kurulunca kapanır, kaldırılınca geri gelir.
# Servis açılışı bekletmez (Type=exec): uzun bir sistem güncellemesi giriş ekranını geciktirmez.
cek_servis_esitle() {
  saglik_esitle
  if [ -f "$KOK$UZAK_AYAR" ] && ! yonetilen_mi; then
    mkdir -p "$(dirname "$KOK$CEK_SERVIS")"
    local yeni_cek yeni_dinle degisti=0
    yeni_cek="[Unit]
Description=Tahta Ayar: panelden gelen okul ayarlarini uygula (acilista ve zil gelince)
Wants=network-online.target
After=network-online.target
ConditionPathExists=$UZAK_AYAR
ConditionPathExists=!$KILIT_DIZIN

[Service]
Type=exec
ExecStart=/bin/bash $KURULU_YOL --cek
Nice=10
TimeoutStopSec=120

[Install]
WantedBy=multi-user.target"
    yeni_dinle="[Unit]
Description=Tahta Ayar: panel zilini dinle (hafif, yedek hat)
Wants=network-online.target
After=network-online.target
ConditionPathExists=$UZAK_AYAR
ConditionPathExists=!$KILIT_DIZIN

[Service]
Type=simple
ExecStart=/bin/bash $KURULU_YOL --dinle
Restart=always
RestartSec=30
Nice=10
MemoryMax=64M

[Install]
WantedBy=multi-user.target"
    local ilk=0
    if [ ! -f "$KOK$CEK_SERVIS" ]; then
      ilk=1
      mkdir -p "$KOK$DURUM_DIZIN"; rm -f "$KOK$SISTEM_BEKLEYEN"
      # 2.17.0: kurulumda "Masaüstü düzeni" seçilmediyse tahta katılırken okulun düzenini almaz
      if [ "${TAHTA_DUZENSIZ:-0}" = 1 ]; then echo duzensiz > "$KOK$UZAK_YENI"; else : > "$KOK$UZAK_YENI"; fi
    fi
    if [ "$(cat "$KOK$CEK_SERVIS" 2>/dev/null)" != "$yeni_cek" ]; then printf '%s\n' "$yeni_cek" > "$KOK$CEK_SERVIS"; degisti=1; fi
    if [ "$(cat "$KOK$DINLE_SERVIS" 2>/dev/null)" != "$yeni_dinle" ]; then printf '%s\n' "$yeni_dinle" > "$KOK$DINLE_SERVIS"; degisti=1; fi
    if [ -z "$KOK" ]; then
      [ "$degisti" -eq 1 ] && systemctl daemon-reload
      systemctl enable tahta-ayar-cek.service >/dev/null 2>&1
      systemctl enable --now tahta-ayar-dinle.service >/dev/null 2>&1
    fi
    [ "$ilk" -eq 1 ] && echo "[OK] Uzaktan yönetim açık: panelden gönderilen paket hemen (kapalıysa açılışta) uygulanır."
    [ "$ilk" -eq 0 ] && [ "$degisti" -eq 1 ] && echo "[OK] Uzaktan yönetim servisleri güncellendi."
  elif [ -f "$KOK$CEK_SERVIS" ] || [ -f "$KOK$DINLE_SERVIS" ]; then
    if [ -z "$KOK" ]; then
      systemctl disable --now tahta-ayar-dinle.service >/dev/null 2>&1
      systemctl disable tahta-ayar-cek.service >/dev/null 2>&1
    fi
    rm -f "$KOK$CEK_SERVIS" "$KOK$DINLE_SERVIS"
    [ -z "$KOK" ] && systemctl daemon-reload
    echo "[OK] Uzaktan paket çekme kapatıldı (kilit kurulu: ayarlar kilit panelinden gelir)."
  fi
  return 0
}

# Masaüstü düzeni aracının kodu (2.12.0). Durum buradan çalıştırır: tahtadaki kopya eski sürümden kalmış olabilir.
duzen_kod() {
  cat <<'PY'
#!/usr/bin/python3
# Tahta Ayar: masaüstü düzeni (2.12.0). Oturumun sahibi olarak çalışır, root gerekmez.
#   tahta-duzen oku [--cubuk]     -> şimdiki düzeni JSON olarak yazar
#   tahta-duzen simdi            -> şimdiki masaüstünün panele giden hâli; kaydetmek gerekmez (2.31.0)
#   tahta-duzen kur <eski dosya>  -> panelden gelen düzeni (stdin) bu tahtanın kısayollarıyla tamamlayıp yazar (2.13.0)
#   tahta-duzen uygula <dosya>    -> düzeni geri yükler (oturum açılırken, masaüstü başlamadan önce)
# Öğretmenin dosyalarını silmez ve değiştirmez. Yalnız simge yerleri, eksik kısayollar ve seçildiyse görev çubuğu.
import base64, json, os, re, subprocess, sys, time
import gi
from gi.repository import Gio, GLib

EV = os.path.expanduser("~")
NEMO = os.path.join(EV, ".config/nemo/desktop-metadata")
YER, YER_ZAMAN = "nemo-icon-position", "nemo-icon-position-timestamp"
SABIT = ("home", "trash", "computer", "network")
NEMO_AYAR = ("show-desktop-icons", "computer-icon-visible", "home-icon-visible", "trash-icon-visible", "network-icon-visible",
             "volumes-visible", "use-desktop-grid", "desktop-layout", "horizontal-grid-adjust", "vertical-grid-adjust")
CUBUK_AYAR = ("panels-enabled", "panels-height", "panels-autohide", "panel-zone-icon-sizes", "panel-zone-symbolic-icon-sizes",
              "panel-zone-text-sizes", "enabled-applets", "next-applet-id", "favorite-apps")
APPLET_KOK = (".config/cinnamon/spices", ".cinnamon/configs")
EN_BUYUK = 256 * 1024
UYGULAMALAR = ("/usr/share/applications", "/usr/local/share/applications", "/var/lib/flatpak/exports/share/applications")
KLASORLER = ("Öğretmen Dosyaları", "Gelen")


def masaustu():
    try:
        y = subprocess.run(["xdg-user-dir", "DESKTOP"], capture_output=True, text=True, timeout=5).stdout.strip()
    except Exception:
        y = ""
    if y and os.path.isdir(y) and os.path.realpath(y) != os.path.realpath(EV):
        return y
    return next((os.path.join(EV, a) for a in ("Masaüstü", "Desktop") if os.path.isdir(os.path.join(EV, a))), None)


def ayar(sema):
    k = Gio.SettingsSchemaSource.get_default()
    s = k.lookup(sema, True) if k else None
    return (Gio.Settings.new(sema), set(s.list_keys())) if s else (None, set())


def ayar_oku(sema, anahtarlar):
    s, var = ayar(sema)
    return {a: s.get_value(a).print_(True) for a in anahtarlar if a in var}


def ayar_yaz(sema, degerler, anahtarlar):
    s, var = ayar(sema)
    for a, d in degerler.items():
        if a not in var or a not in anahtarlar:
            continue
        eski = s.get_value(a)
        try:
            yeni = GLib.Variant.parse(eski.get_type(), d, None, None)
        except GLib.Error:
            continue
        if not eski.equal(yeni):
            s.set_value(a, yeni)
    if s:
        Gio.Settings.sync()


def ust(yol):
    """Dosyanın masaüstü bilgileri: {ad: değer} (metadata:: öneki olmadan)."""
    try:
        b = Gio.File.new_for_path(yol).query_info("metadata::*", Gio.FileQueryInfoFlags.NOFOLLOW_SYMLINKS, None)
    except GLib.Error:
        return {}
    return {a.split("::", 1)[1]: b.get_attribute_string(a) for a in b.list_attributes("metadata")
            if b.get_attribute_type(a) == Gio.FileAttributeType.STRING}


def ust_yaz(yol, ad, deger):
    Gio.File.new_for_path(yol).set_attribute_string("metadata::" + ad, deger, Gio.FileQueryInfoFlags.NOFOLLOW_SYMLINKS, None)


def ust_sil(yol, *adlar):
    # PyGObject boş değerle öznitelik silemiyor, gio komutu siler
    for a in adlar:
        subprocess.run(["gio", "set", "-n", "-t", "unset", yol, "metadata::" + a], capture_output=True, timeout=5)


def nemo_ac():
    k = GLib.KeyFile()
    try:
        k.load_from_file(NEMO, GLib.KeyFileFlags.KEEP_COMMENTS)
    except GLib.Error:
        pass
    return k


def kf(k, grup, ad):
    try:
        return k.get_string(grup, ad)
    except GLib.Error:
        return None


def yer_coz(s):
    m = re.fullmatch(r"(-?\d+),(-?\d+)", s or "")
    return (int(m[1]), int(m[2])) if m else None


def kisayol_oku(yol):
    if os.path.islink(yol):
        return {"baglanti": os.readlink(yol)}
    if os.path.isfile(yol) and os.path.getsize(yol) <= EN_BUYUK:
        with open(yol, "rb") as f:
            return {"icerik": base64.b64encode(f.read()).decode(), "calisir": bool(os.stat(yol).st_mode & 0o100)}
    return {}


def ekran():
    """Bağlı ekranın çözünürlüğü (en, boy). Birden çok ekran varsa ya da okunamazsa None."""
    bulunan = []
    try:
        for ad in sorted(os.listdir("/sys/class/drm")):
            y = os.path.join("/sys/class/drm", ad)
            try:
                if open(os.path.join(y, "status")).read().strip() == "connected":
                    m = re.match(r"(\d+)x(\d+)", open(os.path.join(y, "modes")).read())
                    if m:
                        bulunan.append((int(m[1]), int(m[2])))
            except OSError:
                pass
    except OSError:
        pass
    return bulunan[0] if len(bulunan) == 1 else None


def ver(kaynak):
    """Kayıtlı düzenin panele giden hâli: yalnız kısayol adları, bilinen klasörler ve yerleri. Öğretmen dosyalarının adı gitmez."""
    try:
        with open(kaynak, encoding="utf-8") as f:
            d = json.load(f)
    except (OSError, ValueError):
        return None
    return panele(d)


def panele(d):
    uygun = lambda y: bool(re.fullmatch(r"\d{1,5},\d{1,5}", y or ""))
    e = ekran()
    return {"v": 1, "ekran": "%dx%d" % e if e else None,
            "simgeler": [{"ad": a, "yer": s["yer"]} for a, s in d["simgeler"].items() if uygun(s.get("yer")) and len(a) <= 120 and (a.endswith(".desktop") or a in KLASORLER)][:80],
            "sabit": {g: s["yer"] for g, s in d["sabit"].items() if g in SABIT and uygun(s.get("yer"))},
            "gorunur": {g: d.get("nemo", {}).get(g + "-icon-visible") == "true" for g in SABIT}}


def kur(eski):
    g = json.load(sys.stdin)
    yer = lambda y: isinstance(y, str) and re.fullmatch(r"\d{1,5},\d{1,5}", y)
    if not (isinstance(g, dict) and g.get("v") == 1 and isinstance(g.get("simgeler"), list) and 1 <= len(g["simgeler"]) <= 80
            and all(isinstance(x, dict) and isinstance(x.get("ad"), str) and 1 <= len(x["ad"]) <= 120 and not re.search(r"[/\x00-\x1f\x7f]", x["ad"])
                    and not x["ad"].startswith(".") and (x["ad"].endswith(".desktop") or x["ad"] in KLASORLER) and yer(x.get("yer")) for x in g["simgeler"])
            and isinstance(g.get("sabit"), dict) and all(k in SABIT and yer(v) for k, v in g["sabit"].items())
            and isinstance(g.get("gorunur"), dict) and all(k in SABIT and isinstance(v, bool) for k, v in g["gorunur"].items())):
        sys.exit("gelen düzen bozuk")
    # Yeni kurulan tahtada ogretmen henüz oturum açmamış olabilir: klasör ve ETAP kısayolları ilk oturumda oluşur
    dizin = masaustu() or os.path.join(EV, "Desktop")
    uyari, atlanan, simgeler = [], [], {}
    m, e = re.fullmatch(r"(\d{3,5})x(\d{3,5})", g.get("ekran") or ""), ekran()
    if m and e and (int(m[1]), int(m[2])) != e:
        fark = "Ekran çözünürlüğü farklı: düzen %s, bu tahta %dx%d." % (m[0], *e)
        if e[0] < int(m[1]) or e[1] < int(m[2]):
            sys.exit(fark + " Simgeler ekrana sığmayabilir, bu tahtada düzeni ayrı kaydedin.")
        uyari.append(fark)
    for x in g["simgeler"]:
        ad, yol = x["ad"], os.path.join(dizin, x["ad"])
        s = {"yer": x["yer"], "monitor": "0", "olcek": "1"}
        if ad.endswith(".desktop"):
            if os.path.lexists(yol):
                s.update(kisayol_oku(yol))
                t = ust(yol).get("trusted")
                if t:
                    s["guvenilir"] = t
            else:
                kaynak = next((os.path.join(u, ad) for u in UYGULAMALAR if os.path.isfile(os.path.join(u, ad))), None)
                # Kurulu değilse yalnız yeri saklanır: kısayol sonradan gelirse o kareye oturur
                if kaynak:
                    with open(kaynak, "rb") as f:
                        s.update(icerik=base64.b64encode(f.read(EN_BUYUK)).decode(), calisir=True)
                else:
                    atlanan.append(ad[:-8])
        simgeler[ad] = s
    if atlanan:
        uyari.append("Bu tahtada kurulu olmayan %d kısayol atlandı: %s." % (len(atlanan), ", ".join(atlanan)[:150]))
    d = {"v": 1, "zaman": int(time.time()), "simgeler": simgeler, "sabit": {k: {"yer": v, "monitor": "0", "olcek": "1"} for k, v in g["sabit"].items()},
         "nemo": {k + "-icon-visible": "true" if v else "false" for k, v in g["gorunur"].items()}, "hizali": "true", "kaynak": "panel", "uyari": uyari}
    # Bu tahtada görev çubuğu sabitlenmişse öyle kalır
    try:
        with open(eski, encoding="utf-8") as f:
            c = json.load(f).get("cubuk")
        if c:
            d["cubuk"] = c
    except (OSError, ValueError):
        pass
    print(json.dumps(d, ensure_ascii=False))


def simdiki(cubuk):
    dizin = masaustu()
    if not dizin:
        sys.exit("masaüstü klasörü bulunamadı")
    simgeler = {}
    for ad in sorted(os.listdir(dizin)):
        if ad.startswith("."):
            continue
        yol = os.path.join(dizin, ad)
        u = ust(yol)
        s = {}
        if yer_coz(u.get(YER)):
            s = {"yer": u[YER], "monitor": u.get("monitor", "0"), "olcek": u.get("icon-scale", "1")}
        if ad.endswith(".desktop"):
            s.update(kisayol_oku(yol))
            if u.get("trusted"):
                s["guvenilir"] = u["trusted"]
        if s:
            simgeler[ad] = s
    k = nemo_ac()
    sabit = {g: {"yer": kf(k, g, YER), "monitor": kf(k, g, "monitor") or "0", "olcek": kf(k, g, "icon-scale") or "1"}
             for g in SABIT if yer_coz(kf(k, g, YER))}
    d = {"v": 1, "zaman": int(time.time()), "simgeler": simgeler, "sabit": sabit, "nemo": ayar_oku("org.nemo.desktop", NEMO_AYAR),
         "hizali": kf(k, "desktop-monitor-0", "nemo-icon-view-keep-aligned") or "true"}
    if cubuk:
        a = ayar_oku("org.cinnamon", CUBUK_AYAR)
        dosyalar = {}
        for kok in APPLET_KOK:
            for uid in sorted(set(re.findall(r":([^:'/]+@[^:'/]+)(?=[:'])", a.get("enabled-applets", "")))):
                y = os.path.join(EV, kok, uid)
                for ad in sorted(os.listdir(y)) if os.path.isdir(y) else []:
                    t = os.path.join(y, ad)
                    if ad.endswith(".json") and os.path.isfile(t) and os.path.getsize(t) <= EN_BUYUK:
                        with open(t, encoding="utf-8") as f:
                            dosyalar[os.path.join(kok, uid, ad)] = f.read()
        if a:
            d["cubuk"] = {"ayar": a, "dosyalar": dosyalar}
    return d


def sutuna(yer, simgeler):
    """Nemo'nun yana kaydırdığı sistem simgesini, 50 px'ten yakın ve en az iki simgeli sütuna oturtur (2.31.1). Satır değişmez."""
    y = yer_coz(yer)
    if not y:
        return yer
    xler = [b[0] for b in (yer_coz(s.get("yer")) for s in simgeler.values()) if b and abs(b[0] - y[0]) < 50]
    # Simge genişliği farkı birkaç piksel oynatır: 5 px içi aynı sütun
    yakin = lambda a: sum(abs(a - b) <= 5 for b in xler)
    x = max(xler, key=lambda a: (yakin(a), xler.count(a)), default=None)
    return "%d,%d" % (x, y[1]) if x is not None and yakin(x) >= 2 else yer


def uygula(kaynak):
    with open(kaynak, encoding="utf-8") as f:
        d = json.load(f)
    dizin = masaustu()
    if not dizin:
        return
    simdi = str(int(time.time()))
    dolu = [yer_coz(s.get("yer")) for s in list(d["simgeler"].values()) + list(d["sabit"].values())]
    dolu = [y for y in dolu if y]
    # Izgara aralığı 100 px civarında: bundan yakını aynı kare sayılır
    cakisir = lambda y: bool(y) and any(abs(y[0] - a) < 50 and abs(y[1] - b) < 50 for a, b in dolu)
    for ad, s in d["simgeler"].items():
        if "/" in ad or ad in (".", ".."):
            continue
        yol = os.path.join(dizin, ad)
        try:
            if not os.path.lexists(yol):
                if "baglanti" in s:
                    os.symlink(s["baglanti"], yol)
                elif "icerik" in s:
                    fd = os.open(yol, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o755 if s.get("calisir") else 0o644)
                    with os.fdopen(fd, "wb") as f:
                        f.write(base64.b64decode(s["icerik"]))
                elif ad == "Gelen":
                    # Kilit bu klasörü ilk dosyada oluşturur; düzende varsa önceden açılır (2.31.0)
                    os.mkdir(yol, 0o755)
                else:
                    continue
                if s.get("guvenilir"):
                    ust_yaz(yol, "trusted", s["guvenilir"])
            if s.get("yer"):
                for a, v in ((YER, s["yer"]), (YER_ZAMAN, simdi), ("monitor", s["monitor"]), ("icon-scale", s["olcek"])):
                    ust_yaz(yol, a, v)
        except (OSError, GLib.Error) as e:
            print("atlandı: %s (%s)" % (ad, e), file=sys.stderr)
    # Sonradan gelen dosya kayıtlı bir simgenin yerindeyse yeri boşaltılır, Nemo onu boş bir kareye koyar
    for ad in os.listdir(dizin):
        if ad in d["simgeler"] or ad.startswith("."):
            continue
        yol = os.path.join(dizin, ad)
        if cakisir(yer_coz(ust(yol).get(YER))):
            ust_sil(yol, YER, YER_ZAMAN)
    k = nemo_ac()
    k.set_string("desktop-monitor-0", "nemo-icon-view-keep-aligned", d["hizali"])
    # Otomatik düzenleme açık kalırsa kayıtlı yerler yok sayılır
    k.set_string("desktop-monitor-0", "nemo-icon-view-auto-layout", "false")
    # Damga varken Nemo her açılışta Ev, Çöp gibi sistem simgelerini kendi ızgarasına çeker (is_transient); yokken yazılan yerde
    # bırakır ve damgayı kendisi yeniden yazar (2.31.1)
    try:
        k.remove_key("desktop-monitor-0", "nemo-icon-view-layout-timestamp")
    except GLib.Error:
        pass
    for g, s in d["sabit"].items():
        for a, v in ((YER, sutuna(s["yer"], d["simgeler"])), (YER_ZAMAN, simdi), ("monitor", s["monitor"]), ("icon-scale", s["olcek"])):
            k.set_string(g, a, v)
    for g in k.get_groups()[0]:
        if g.endswith(".volume") and cakisir(yer_coz(kf(k, g, YER))):
            k.remove_key(g, YER)
    os.makedirs(os.path.dirname(NEMO), exist_ok=True)
    GLib.file_set_contents(NEMO, k.to_data()[0].encode())
    ayar_yaz("org.nemo.desktop", d.get("nemo", {}), NEMO_AYAR)
    c = d.get("cubuk")
    if c:
        for ad, icerik in c["dosyalar"].items():
            if ".." in ad.split("/") or not ad.startswith(APPLET_KOK):
                continue
            yol = os.path.join(EV, ad)
            os.makedirs(os.path.dirname(yol), exist_ok=True)
            GLib.file_set_contents(yol, icerik.encode())
        ayar_yaz("org.cinnamon", c["ayar"], CUBUK_AYAR)


if sys.argv[1:2] == ["oku"]:
    print(json.dumps(simdiki("--cubuk" in sys.argv), ensure_ascii=False))
elif sys.argv[1:2] == ["simdi"]:
    print(json.dumps(panele(simdiki(False)), ensure_ascii=False))
elif sys.argv[1:2] == ["ver"] and len(sys.argv) == 3:
    print(json.dumps(ver(sys.argv[2]), ensure_ascii=False))
elif sys.argv[1:2] == ["kur"] and len(sys.argv) == 3:
    kur(sys.argv[2])
elif sys.argv[1:2] == ["uygula"] and len(sys.argv) == 3:
    uygula(sys.argv[2])
else:
    sys.exit("kullanım: tahta-duzen oku [--cubuk] | simdi | ver <dosya> | kur <eski dosya> | uygula <dosya>")
PY
}

# ---------- Masaüstü düzeni (2.12.0) ----------
# Simge kilidi (2.16.0). Nemo'da böyle bir ayar yok; sürükleme gtk_drag_check_threshold "evet" deyince başlar. Yalnız masaüstü
# sürecine (nemo-desktop) aşağıdaki küçük kitaplık yüklenir, sürükleme hiç başlamaz. Tıklama, menü ve dosya pencereleri etkilenmez;
# masaüstünden açılan programlara geçmez. Kaynağı (gcc -shared -fPIC -Os -s -nostartfiles -Wl,-z,noseparate-code -Wl,--build-id=none):
#   #include <stdlib.h>
#   int gtk_drag_check_threshold(void *w, int a, int b, int c, int d) { (void)w; (void)a; (void)b; (void)c; (void)d; return 0; }
#   __attribute__((constructor)) static void temizle(void) { unsetenv("LD_PRELOAD"); }
DUZEN_KILIT_SHA="298509e8bc2934979b9372b8f8f31178b9bcb735fc93b1c2d99648a080cb7375"
duzen_kilit_yaz() {
  local d="$KOK$DUZEN_KILIT_DIZIN"
  rm -rf "$d"
  [ "$(uname -m)" = "x86_64" ] || return 0
  mkdir -p "$d"
  base64 -d <<'B64' | gzip -d > "$d/simge-kilidi.so" 2>/dev/null
H4sIAAAAAAACA+1YQWzURhT9tlOyEJRdKBVpQpMVECmtmtFmQxApKg0kEKBRCaGRkCphnF0nXrFrp7aXEoRKDr1W4lCp10q9VIgDF64IiWsPPfXUQ1UJKa04VKpa0R5YZuz/N55hnbQVR/9o/PbP/288M/+PMzO3
T8+d0TUNSAw4AZsawBTis0Ky7hjk+HMfvB75vgbpUuySEbAdwdvBy9XeWL86KON3mozE05HnIM8ZlHFdkzGH9C4s0JWoSGARZCTepSdh9f/w5pH3sRHrKr4LMlKzFzlvB/x7obAs4PvS5vMbTUaaVh0LxSMejN62
fXp87JOt3t/Py94O9VpUvwumcLzdZFgJr5lV31oxK45duWaGjm8HjlevQtMN7NB2r0O9tlRhgceOwuzcuVPTZpmV2UTcHy36O5QYd7O/tlNYRkEeL8WhZMgB6k6MXUhr4rcD/Dn8lD/zQ1PwR37wH0cYfv2l1Wot
3xF6a/hHbl3OD81AZD/75fu7hcfP3EPoY48ez82Y8wun5y6cnBHtDxjHRzCm97hPneP3HL/i+BPHyxyfchS++2i+bi6AdqOgDezuzt3R4vEdEPHift2JWJd4ucXraPyHeRHtHON10RB7C2d6+87nez7LrcMH/ZPv
jB8+SFzRj1KCS3lXwDU8+9GiiPmjrug7kEkmmWSSSSaZZJJJJv9daP9Ne+5DiG8q+/UB5fz05/OW1z6EJM6Yq6jTWWUE9V2oTyL2IPa1z7WxbAxBstm2nfbhtNfeT/66XP+DLveT+DsV/Xkr7v999G+hTvPwO+p3
0f63Yn/VQufjl86PODGz09PvFUcWl5pu2CyOjbNxVho92ozU8uflI6x0hJXfRgMAC5wg9ENrCdiK22SOFTjAqmtusNaIMfRjy3XbD2qeKykmt/l23RKO+Gu1HoJ4sMCuAAvtG1z1vaoVWsBsx1z2rYZtOlV/UwPm
eqEdNbvqe6u2H64Bq7m10LR831qLemE1ary1FS+M2694jYbthq9mPkV+/cVjRnnUTih981yWrM4p/DewDV3JY8KzibzVOuTbW2jTlXVBONnhPJ6UYcxJ4lMe3lXWl56CZcxx0inPCYsp/Sc5iWdPXVlXhH0p80f1
HyL/lLJONzrw93Tgz6t3HoaMxZR7FsJFhV80ZCxsw7+i8Ok7Sbh/m/hVsa6M+qwhY08Kn7COv2l+0+6nQLmfIrmp8NcNGW8p/mr8v8Bvqg5b36ul8b8WVx2JsLXvu3o7++cU/Bbn3lC+j3SvSPeHhsKj+N3D8av/
VzbyW/ef8AHyS6ofvmB0m/hpKXc0E8h/uE3+vABeZTm7+BUAAA==
B64
  if [ "$(sha256sum "$d/simge-kilidi.so" | cut -d' ' -f1)" != "$DUZEN_KILIT_SHA" ]; then rm -rf "$d"; echo "[UYARI] Simge kilidi kurulamadı."; return 0; fi
  # "Taşımaya izin ver" düğmesi bu oturum için serbest dosyasını koyar (/run, yeniden başlatınca silinir)
  cat > "$d/nemo-desktop" <<EOF
#!/bin/sh
[ -e "\${XDG_RUNTIME_DIR:-/nonexistent}/tahta-duzen-serbest" ] || { LD_PRELOAD="$DUZEN_KILIT_DIZIN/simge-kilidi.so"; export LD_PRELOAD; }
exec /usr/bin/nemo-desktop "\$@"
EOF
  chmod 644 "$d/simge-kilidi.so"; chmod 755 "$d/nemo-desktop" "$d"
}
# Klasör simgeleri (2.29.0). Simge, klasörün masaüstü bilgisine (metadata::custom-icon) yazılır; klasörün içi değişmez.
# Öğretmenin kendi seçtiği simgeye dokunulmaz. Araç ogretmen olarak çalışır: oturum açılırken, betik yenilenince ve
# kilit uygulaması "Gelen" klasörünü oluşturunca.
klasor_simge_yaz() {
  mkdir -p "$KOK$SIMGE_DIZIN" "$(dirname "$KOK$SIMGE_ARAC")" "$(dirname "$KOK$SIMGE_KANCA")"
  cat > "$KOK$SIMGE_DIZIN/gelen.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 96" width="96" height="96"><path d="M8 22a6 6 0 0 1 6-6h22a6 6 0 0 1 4.6 2.1L46 25h36a6 6 0 0 1 6 6v44a7 7 0 0 1-7 7H15a7 7 0 0 1-7-7z" fill="#1660b8"/><path d="M8 38a6 6 0 0 1 6-6h68a6 6 0 0 1 6 6v37a7 7 0 0 1-7 7H15a7 7 0 0 1-7-7z" fill="#3b8eea"/><path d="M48 38v22M37.5 50.500 48 61l10.500-10.500M31 63v4a5 5 0 0 0 5 5h24a5 5 0 0 0 5-5v-4" fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/></svg>
SVG
  cat > "$KOK$SIMGE_DIZIN/ogretmen-dosyalari.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 96" width="96" height="96"><path d="M8 22a6 6 0 0 1 6-6h22a6 6 0 0 1 4.6 2.1L46 25h36a6 6 0 0 1 6 6v44a7 7 0 0 1-7 7H15a7 7 0 0 1-7-7z" fill="#b85c00"/><path d="M8 38a6 6 0 0 1 6-6h68a6 6 0 0 1 6 6v37a7 7 0 0 1-7 7H15a7 7 0 0 1-7-7z" fill="#f59a23"/><path d="M48 39 22 51l26 12 26-12z" fill="#fff"/><path d="M33 59.500V68c0 3.500 6.700 7 15 7s15-3.500 15-7v-8.500L48 66.500z" fill="#fff"/><path d="M70 53v13" stroke="#fff" stroke-width="4" stroke-linecap="round"/><circle cx="70" cy="68" r="3.500" fill="#fff"/></svg>
SVG
  cat > "$KOK$SIMGE_ARAC.yeni" <<EOF
#!/bin/sh
# Tahta Ayar: "Öğretmen Dosyaları" ve "Gelen" klasörlerine simge verir. Yalnız masaüstü bilgisi yazılır.
S="file://$SIMGE_DIZIN"
D="\$(xdg-user-dir DESKTOP 2>/dev/null)"
if [ ! -d "\$D" ] || [ "\$D" = "\$HOME" ] || [ "\$D" = "\$HOME/" ]; then
  D="\$HOME/Masaüstü"; [ -d "\$D" ] || D="\$HOME/Desktop"
fi
ver() {
  [ -d "\$D/\$1" ] && [ ! -L "\$D/\$1" ] || return 0
  case "\$(gio info -n -a metadata::custom-icon "\$D/\$1" 2>/dev/null)" in
    *"\$S/\$2"*) return 0 ;;
    *metadata::custom-icon:*"\$S/"*) ;;
    *metadata::custom-icon:*) return 0 ;;
  esac
  # touch: açık masaüstü simgeyi hemen yeniler
  gio set -n "\$D/\$1" metadata::custom-icon "\$S/\$2" 2>/dev/null && touch -c "\$D/\$1"
}
ver "$KLASOR_ADI" ogretmen-dosyalari.svg
ver "Gelen" gelen.svg
exit 0
EOF
  chmod 755 "$KOK$SIMGE_ARAC.yeni" && mv -f "$KOK$SIMGE_ARAC.yeni" "$KOK$SIMGE_ARAC"
  # Xsession "set -e" ile okur: hata ya da takılma oturumu engellememeli
  cat > "$KOK$SIMGE_KANCA" <<EOF
# Tahta Ayar: masaüstündeki klasörlerin simgeleri
if [ "\$(id -un)" = "$KULLANICI" ] && [ -x "$SIMGE_ARAC" ]; then
  if [ -n "\${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
    timeout -k 2 5 "$SIMGE_ARAC" || true
  else
    GVFS_DISABLE_FUSE=1 timeout -k 2 5 dbus-run-session -- "$SIMGE_ARAC" 2>/dev/null || true
  fi
fi
EOF
  chmod 755 "$KOK$SIMGE_DIZIN"; chmod 644 "$KOK$SIMGE_KANCA" "$KOK$SIMGE_DIZIN"/*.svg
}
# Açık oturumda simgeyi hemen verir; oturum yoksa bir sonraki açılışta kanca verir
klasor_simge_ver() {
  local u ev
  [ -z "$KOK" ] && [ "$(id -u)" -eq 0 ] && [ -x "$SIMGE_ARAC" ] || return 0
  u="$(id -u "$KULLANICI" 2>/dev/null)" && [ -S "/run/user/$u/bus" ] || return 0
  ev="$(getent passwd "$KULLANICI" | cut -d: -f6)"
  (cd / && timeout -k 2 10 runuser -u "$KULLANICI" -- env -i "HOME=$ev" "USER=$KULLANICI" "LOGNAME=$KULLANICI" "PATH=/usr/bin:/bin" \
    "LANG=${LANG:-C.UTF-8}" "XDG_RUNTIME_DIR=/run/user/$u" "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus" "$SIMGE_ARAC") >/dev/null 2>&1
  return 0
}
klasor_simge_kaldir() {
  rm -f "$KOK$SIMGE_KANCA" "$KOK$SIMGE_ARAC" "$KOK$SIMGE_DIZIN/gelen.svg" "$KOK$SIMGE_DIZIN/ogretmen-dosyalari.svg"
  rmdir "$KOK$SIMGE_DIZIN" "$(dirname "$KOK$SIMGE_DIZIN")" "$(dirname "$KOK$SIMGE_ARAC")" 2>/dev/null
  return 0
}
# Kayıtlı düzen varsa geri yükleyici ve oturum kancası bu sürüme geçer (2.16.0; betik yenilenince çağrılır).
# 2.29.0: klasör simgeleri de buradan yenilenir.
duzen_tazele() { if [ -f "$KOK$DUZEN_DOSYA" ]; then duzen_arac_yaz; fi; klasor_simge_yaz; klasor_simge_ver; return 0; }
duzen_arac_yaz() {
  mkdir -p "$(dirname "$KOK$DUZEN_ARAC")" "$(dirname "$KOK$DUZEN_KANCA")"
  duzen_kod > "$KOK$DUZEN_ARAC.yeni"
  chmod 755 "$KOK$DUZEN_ARAC.yeni" && mv -f "$KOK$DUZEN_ARAC.yeni" "$KOK$DUZEN_ARAC"
  # Kancayı /etc/X11/Xsession "set -e" ile okur: hata ya da takılma oturumu engellememeli (|| true, en çok 10 sn).
  cat > "$KOK$DUZEN_KANCA" <<EOF
# Tahta Ayar: kayıtlı masaüstü düzenini masaüstü başlamadan önce geri yükler
TAHTA_DUZEN_MODU="\$(cat "$DUZEN_MODU" 2>/dev/null || echo kilitli)"
if [ "\$TAHTA_DUZEN_MODU" != pasif ] && [ "\$(id -un)" = "$KULLANICI" ] && [ -r "$DUZEN_DOSYA" ] && [ -x "$DUZEN_ARAC" ]; then
  if [ -n "\${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
    timeout -k 2 10 "$DUZEN_ARAC" uygula "$DUZEN_DOSYA" || true
  else
    GVFS_DISABLE_FUSE=1 timeout -k 2 10 dbus-run-session -- "$DUZEN_ARAC" uygula "$DUZEN_DOSYA" || true
  fi
  # Simge kilidi: Cinnamon nemo-desktop'u PATH'ten başlatır, önce kilitli sarmalayıcı bulunur
  if [ "\$TAHTA_DUZEN_MODU" != sabit ] && [ -x "$DUZEN_KILIT_DIZIN/nemo-desktop" ]; then
    PATH="$DUZEN_KILIT_DIZIN:\$PATH"; export PATH
  fi
fi
unset TAHTA_DUZEN_MODU
EOF
  duzen_kilit_yaz
  chmod 644 "$KOK$DUZEN_KANCA"
}

duzen_kaldir() {
  [ -f "$KOK$DUZEN_DOSYA" ] || [ -f "$KOK$DUZEN_KANCA" ] || return 0
  rm -f "$KOK$DUZEN_KANCA" "$KOK$DUZEN_DOSYA" "$KOK$DUZEN_ARAC"
  rm -rf "$KOK$DUZEN_KILIT_DIZIN"
  rmdir "$(dirname "$KOK$DUZEN_ARAC")" 2>/dev/null
  echo "[OK] Masaüstü düzeni sabitlemesi kaldırıldı. Simgeler şimdiki yerinde kalır."
}

# Masaüstünün o anki düzeni, panele giden hâliyle (2.31.0). Yalnız root sorunca; okunamazsa boş. Hiçbir şey yazılmaz.
duzen_simdi() {
  local u ev ortam
  [ -z "$KOK" ] && [ "$(id -u)" -eq 0 ] && u="$(id -u "$KULLANICI" 2>/dev/null)" || return 0
  ev="$(getent passwd "$KULLANICI" | cut -d: -f6)"
  ortam=(env -i "HOME=$ev" "USER=$KULLANICI" "LOGNAME=$KULLANICI" "PATH=/usr/local/bin:/usr/bin:/bin" "LANG=${LANG:-C.UTF-8}")
  if [ -S "/run/user/$u/bus" ]; then ortam+=("XDG_RUNTIME_DIR=/run/user/$u" "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus")
  else ortam+=("GVFS_DISABLE_FUSE=1" dbus-run-session --); fi
  (cd / && timeout -k 2 8 runuser -u "$KULLANICI" -- "${ortam[@]}" /usr/bin/python3 -c "$(duzen_kod)" simdi 2>/dev/null </dev/null)
  return 0
}

# ---------- Durum (salt okunur, JSON) ----------
if [ "$MOD" = "durum" ]; then
  KURULU_SURUM="$(bash "$KOK$KURULU_YOL" --saglik 2>/dev/null | tail -1)"
  PAROLA_IZI_KURULU=0
  for f in "$KOK$KURULU_YOL" "$KOK$KURULU_YOL.yedek" "$KOK$KURULU_YOL.iptal"; do
    [ -r "$f" ] && grep -qE "$PAROLA_IZ_DESEN" "$f" 2>/dev/null && PAROLA_IZI_KURULU=1
  done
  CHROME_VAR=0; FIREFOX_VAR=0
  for d in $CHROME_DIZINLERI; do [ -f "$KOK$d/$CHROME_DOSYA" ] && CHROME_VAR=1; done
  for f in $FIREFOX_DOSYALARI; do [ -f "$KOK$f" ] && grep -q 'uBlock0@raymondhill.net' "$KOK$f" 2>/dev/null && FIREFOX_VAR=1; done
  D_SURUM="$SURUM" D_KURULU="$KURULU_SURUM" D_IZ="$PAROLA_IZI_KURULU" D_CHROME="$CHROME_VAR" D_FIREFOX="$FIREFOX_VAR" \
  D_ANASAYFA="$ANASAYFA_VARSAYILAN" D_IMLER="$YER_IMLERI" D_SON="$KOK$SON_UYGULAMA" \
  D_LIGHTDM50="$KOK$LIGHTDM_CONF" D_KILIT="$KOK$KILIT_LIGHTDM" D_ZAMAN="$KOK$GUNCELLE_ZAMAN" D_UYGULA="$KOK$UYGULA_SERVIS" \
  D_KANAL="$KOK$AYAR_DIZIN/kanal" D_MOD="$(yonetilen_mi && echo yonetilen || echo tek-basina)" \
  D_DUZEN_MODU="$KOK$DUZEN_MODU" D_DUZEN_SIMDI="$(duzen_simdi)" D_DUZEN="$([ -f "$KOK$DUZEN_DOSYA" ] && timeout 10 python3 <(duzen_kod) ver "$KOK$DUZEN_DOSYA" 2>/dev/null)" \
  D_YOL="$KOK$KURULUM_YOLU_DOSYA" D_UZAK="$KOK$UZAK_AYAR" D_UZAK_SURUM="$KOK$UZAK_SURUM" D_UZAK_TAHTA_SURUM="$KOK$UZAK_TAHTA_SURUM" D_SON_CEK="$KOK$SON_CEK" python3 - <<'PY'
import json, os, socket
e = os.environ
def oku(y):
    try:
        with open(y, encoding="utf-8") as f:
            return f.read()
    except OSError:
        return None
try:
    son = json.loads(oku(e["D_SON"]) or "null")
except ValueError:
    son = None
imler = []
for s in e["D_IMLER"].splitlines():
    if "|" in s:
        ad, url = s.split("|", 1)
        imler.append({"ad": ad, "url": url})
def oto_kul(y):
    return next((s.split("=", 1)[1].strip() for s in (oku(y) or "").splitlines()
                 if s.strip().startswith("autologin-user=")), None)
oto_kilit, oto_betik = oto_kul(e["D_KILIT"]), oto_kul(e["D_LIGHTDM50"])
oto = oto_kilit or oto_betik
yol = (oku(e["D_YOL"]) or "").strip()
# 2.13.0: sabitlenmiş masaüstü düzeni (panel buradan alıp öteki tahtalara gönderir); yoksa null
try:
    duzen = json.loads(e["D_DUZEN"] or "null")
except ValueError:
    duzen = None
# 2.31.0: masaüstünün o anki hâli; panel düzeni buradan alır
try:
    duzen_simdi = json.loads(e["D_DUZEN_SIMDI"] or "null")
except ValueError:
    duzen_simdi = None
print(json.dumps({
    "islem": "durum",
    "sonuc": "tamam",
    "surum": e["D_SURUM"],
    "kurulu_surum": e["D_KURULU"] or None,
    "mod": e["D_MOD"],
    "kurulum_yolu": yol if yol in ("panel", "usb") else None,
    "uzak": (lambda u: {"okul": u.get("okul"), "tahta": u.get("tahta"), "paket": int((oku(e["D_UZAK_SURUM"]) or "0").strip() or 0),
                        "tahtaPaket": int((oku(e["D_UZAK_TAHTA_SURUM"]) or "0").strip() or 0),
                        "son": json.loads(oku(e["D_SON_CEK"]) or "null")} if isinstance(u, dict) else None)(json.loads(oku(e["D_UZAK"]) or "null")),
    "son_uygulama": son,
    "ayarlar": {
        "chrome": e["D_CHROME"] == "1",
        "firefox": e["D_FIREFOX"] == "1",
        "otomatik_giris": oto,
        "otomatik_giris_kaynagi": "kilit" if oto_kilit else ("betik" if oto_betik else None),
        "eski_zamanlayici": os.path.exists(e["D_ZAMAN"]) or os.path.exists(e["D_UYGULA"]),
    },
    "ana_sayfa": e["D_ANASAYFA"],
    "yer_imleri": imler,
    "masaustu": duzen,
    "masaustu_simdi": duzen_simdi,
    "masaustu_modu": (oku(e["D_DUZEN_MODU"]) or "kilitli").strip(),
    "kanal": (oku(e["D_KANAL"]) or "kararli").strip(),
    "parola_izi": e["D_IZ"] == "1",
    "tahta": socket.gethostname(),
}, ensure_ascii=False))
PY
  exit 0
fi

# ---------- Kilitsiz okul: panelden okul paketi çek (2.5.0) ----------
# Açılışta tahta-ayar-cek.service çağırır. Panelin imzalı paketi (Firestore betikPaket/<okul>) yeniyse bir kez
# uygulanır: önce sürüm işaretlenir (bozuk bir paket her açılışta yeniden denenmez), sonra betik sürümü, yer imleri,
# ayar adımları ve istenmişse sistem güncellemesi. Sonuç betikDurum/<okul>--<tahta>'ya yalnız iş yapıldıysa yazılır.
# İmza openssl ile (Ed25519) denetlenir; tutmazsa hiçbir şey yapılmaz. Yeniden başlatma yapılmaz.
if [ "$MOD" = "cek" ]; then
  if yonetilen_mi; then echo "[BİLGİ] Kilit kurulu: okul paketi kilit panelinden gelir, çekilmedi."; exit 0; fi
  [ -f "$KOK$UZAK_AYAR" ] || { echo "[BİLGİ] Uzaktan yönetim kurulu değil ($UZAK_AYAR yok)."; exit 0; }
  [ -n "$KOK" ] || [ "$(id -u)" -eq 0 ] || { echo "[HATA] --cek root ister."; exit 1; }
  # 2.7.0: servisler bu sürüme göre düzeltilir (2.6.0'dan gelen tahtada dinleyici ilk açılışta kurulur).
  cek_servis_esitle >/dev/null
  # Zil (2.7.0): dinleyici /run'a işaret koyup bu servisi başlatır. İşaret varsa bu çalışma "zil" çalışmasıdır:
  # paket birkaç kez değil iki kez denenir, "açılışta" seçilen sistem güncellemesi bir sonraki açılışa kalır.
  # Çalışırken yeni zil gelirse iş bitince bir kez daha bakılır. Günde en çok $ZIL_GUNLUK_SINIR zil çalışması.
  CEK_KOD=0; CEK_TUR=0
  while :; do
    CEK_ZIL=0
    if [ -f "$KOK$ZIL_ISARET" ]; then
      rm -f "$KOK$ZIL_ISARET"
      bugun="$(date +%Y%m%d)"; sayac="$(cat "$KOK$ZIL_SAYAC" 2>/dev/null)"
      [ "${sayac%% *}" = "$bugun" ] && adet="${sayac#* }" || adet=0
      case "$adet" in ''|*[!0-9]*) adet=0 ;; esac
      if [ "$adet" -ge "$ZIL_GUNLUK_SINIR" ]; then echo "[UYARI] Bugünkü zil sınırı doldu, açılışta bakılır."; break; fi
      printf '%s %s
' "$bugun" "$((adet+1))" > "$KOK$ZIL_SAYAC"
      CEK_ZIL=1
    elif [ "$CEK_TUR" -gt 0 ]; then
      break
    fi
    CEK_TUR=$((CEK_TUR+1))
    ONCEKI_BETIK="$(bash "$KOK$KURULU_YOL" --saglik 2>/dev/null | tail -1)"
  C_AYAR="$KOK$UZAK_AYAR" C_SURUM_DOSYA="$KOK$UZAK_SURUM" C_TAHTA_SURUM_DOSYA="$KOK$UZAK_TAHTA_SURUM" C_SON="$KOK$SON_CEK" C_PANEL_AD="$KOK$PANEL_AD" C_KAYIT="$KOK$KAYIT_DOSYA" \
  C_ADRES="$FIRESTORE_ADRES" C_ANAHTAR="$FIRESTORE_ANAHTAR" C_SURUM="$SURUM" C_KURULU="$KOK$KURULU_YOL" \
  C_PANEL_ADIMLARI="$PANEL_ADIMLARI" C_BEKLE="${TAHTA_TEST_BEKLE:-15}" C_ZIL="$CEK_ZIL" C_SISTEM_BEKLEYEN="$KOK$SISTEM_BEKLEYEN" C_YENI="$KOK$UZAK_YENI" C_YARIM="$KOK$UZAK_YARIM" C_DUZEN="$KOK$DUZEN_DOSYA" C_DUZEN_MODU="$KOK$DUZEN_MODU" C_DUZEN_SECIM="$KOK$DUZEN_SECIM" C_KOK="$KOK" python3 - <<'PY'
import base64, hashlib, json, os, re, socket, subprocess, sys, tempfile, threading, time, urllib.request, urllib.error
e = os.environ
KAYIT = e["C_KAYIT"]
def gunluk(s):
    print(s, flush=True)
    try:
        with open(KAYIT, "a", encoding="utf-8") as f:
            f.write(time.strftime("%d.%m.%Y %H:%M:%S ") + s + "\n")
    except OSError:
        pass
def oku_json(y, yedek=None):
    try:
        with open(y, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return yedek
def yaz(y, metin, mod=0o644):
    os.makedirs(os.path.dirname(y), exist_ok=True)
    with open(y + ".yeni", "w", encoding="utf-8") as f:
        f.write(metin)
    os.chmod(y + ".yeni", mod)
    os.replace(y + ".yeni", y)

ayar = oku_json(e["C_AYAR"], {}) or {}
okul, anahtar, tahta = ayar.get("okul"), ayar.get("anahtar"), ayar.get("tahta")
if not (isinstance(okul, str) and re.fullmatch(r"[a-z0-9-]{1,45}", okul) and isinstance(anahtar, str) and isinstance(tahta, str) and re.fullmatch(r"[a-z0-9-]{3,60}", tahta)):
    gunluk("[HATA] uzak.json bozuk (okul, anahtar, tahta).")
    sys.exit(1)

# ---- Paketler (2.6.0): önce okul paketi betikPaket/<okul>, sonra bu tahtaya özel paket betikPaket/<okul>--<tahta> ----
# Açılışta ağ geç gelebilir: okul paketi birkaç kez denenir; ağ gelince tahta paketi de okunur.
def belge_oku(kimlik, deneme_sayisi):
    adres = e["C_ADRES"] + "/betikPaket/" + kimlik + "?key=" + e["C_ANAHTAR"]
    hata = "?"
    for deneme in range(deneme_sayisi):
        try:
            with urllib.request.urlopen(adres, timeout=20) as r:
                return json.loads(r.read().decode("utf-8")), None
        except urllib.error.HTTPError as h:
            if h.code == 404:
                return None, None
            hata = "HTTP %d" % h.code
        except Exception as x:
            hata = str(x)[:120]
        if deneme < deneme_sayisi - 1:
            time.sleep(int(e["C_BEKLE"]))
    return None, hata

ZIL = e.get("C_ZIL") == "1"
okul_belge, hata = belge_oku(okul, 2 if ZIL else 8)
if hata:
    gunluk("[UYARI] Paket okunamadı (%s). Bir sonraki açılışta yeniden denenir." % hata)
    sys.exit(0)
tahta_belge, tahta_hata = belge_oku(okul + "--" + tahta, 2 if ZIL else 3)
if tahta_hata:
    gunluk("[UYARI] Tahta paketi okunamadı (%s). Bir sonraki açılışta yeniden denenir." % tahta_hata)
BEKLEYEN = e["C_SISTEM_BEKLEYEN"]
# 2.14.0: panele yeni katılan tahta okulun masaüstü düzenini bir kez okur (betikPaket/<okul>--masaustu). Kayıtlı düzeni olan tahta okumaz.
duzen_belge, duzen_hata = None, None
def duzensiz():
    try:
        with open(e["C_YENI"], encoding="utf-8") as f:
            return f.read(20).strip() == "duzensiz"
    except OSError:
        return False
if os.path.exists(e["C_YENI"]) and not duzensiz() and not os.path.exists(e["C_DUZEN"]):
    duzen_belge, duzen_hata = belge_oku(okul + "--masaustu", 2)
ad_belge, _ = belge_oku(okul + "--" + tahta + "--ad", 1)
if okul_belge is None and tahta_belge is None and ad_belge is None and duzen_belge is None and (ZIL or not os.path.exists(BEKLEYEN)):
    gunluk("[BİLGİ] Bu okul için panelde paket yok.")
    sys.exit(0)

# ---- İmza: panelin kanonik JSON'u (anahtarlar sıralı, boşluksuz) + Ed25519, openssl ile ----
def kanonik(v):
    if isinstance(v, list):
        return "[" + ",".join(kanonik(x) for x in v) + "]"
    if isinstance(v, dict):
        return "{" + ",".join(json.dumps(k, ensure_ascii=False) + ":" + kanonik(v[k]) for k in sorted(v)) + "}"
    return json.dumps(v, ensure_ascii=False)
def imza_dogru(govde, imza_b64, acik_b64):
    try:
        acik, imza = base64.b64decode(acik_b64), base64.b64decode(imza_b64)
    except Exception:
        return False
    if len(acik) != 32 or len(imza) != 64:
        return False
    with tempfile.TemporaryDirectory() as d:
        pem = os.path.join(d, "a.pem")
        with open(pem, "w") as f:
            f.write("-----BEGIN PUBLIC KEY-----\n" + base64.b64encode(bytes.fromhex("302a300506032b6570032100") + acik).decode() + "\n-----END PUBLIC KEY-----\n")
        with open(os.path.join(d, "m"), "wb") as f:
            f.write(kanonik(govde).encode("utf-8"))
        with open(os.path.join(d, "s"), "wb") as f:
            f.write(imza)
        r = subprocess.run(["openssl", "pkeyutl", "-verify", "-pubin", "-inkey", pem, "-rawin", "-in", os.path.join(d, "m"), "-sigfile", os.path.join(d, "s")], capture_output=True)
        return r.returncode == 0
def onceki_oku(y):
    try:
        return int(open(y).read().strip())
    except (OSError, ValueError):
        return 0

# Paketi denetler: (gövde, alanlar) ya da None. Bozuk paket günlüğe yazılır, hata sayılır.
kurulu = e["C_KURULU"]
bozuk = []
def denetle(belge, tur, ad):
    alan = belge.get("fields", {})
    try:
        zarf = json.loads((alan.get("zarf") or {}).get("stringValue") or "null")
    except ValueError:
        zarf = None
    g = zarf.get("govde") if isinstance(zarf, dict) else None
    if not isinstance(g, dict) or not imza_dogru(g, zarf.get("imza", ""), anahtar):
        gunluk("[HATA] %s imzası tutmadı, uygulanmadı." % ad)
        bozuk.append(ad + ": imza tutmadı")
        return None
    if g.get("t") != tur or g.get("okul") != okul or (tur == "betik-tahta" and g.get("tahta") != tahta) \
            or not isinstance(g.get("surum"), int) or isinstance(g.get("surum"), bool) or g["surum"] < 1:
        gunluk("[HATA] %s bu tahta için değil ya da bozuk, uygulanmadı." % ad)
        bozuk.append(ad + ": bu tahta için değil")
        return None
    return g, alan

# ---- Tahtanın paneldeki adı (2.8.0): betikPaket/<okul>--<tahta>--ad, ayrı imzalı belge ----
# Yalnız arayüzde gösterilir; bilgisayar adı (hostname) değişmez, ekranda bildirim çıkmaz, panele sonuç yazılmaz.
# Ayrı belge: ad değişince tahtanın bekleyen ayar paketi ezilmesin.
# 2.16.0: masaüstü düzeninin genel ayarı da bu belgededir (ek okuma olmasın).
def duzen_modu():
    try:
        return open(e["C_DUZEN_MODU"]).read().strip()
    except OSError:
        return "kilitli"
def duzen_modu_yaz(mod):
    if mod in ("kilitli", "sabit", "pasif") and mod != duzen_modu():
        yaz(e["C_DUZEN_MODU"], mod + "\n")
        gunluk("[OK] Masaüstü düzeni ayarı panelden: %s." % mod)
# Kurulumda seçilen mod (2.29.0): (mod, zaman) ya da None. Panelden bu seçimden sonra ayar gelince silinir.
def duzen_secimi():
    try:
        m, z = open(e["C_DUZEN_SECIM"]).read().split()
        return (m, int(z)) if m in ("kilitli", "sabit", "pasif") else None
    except (OSError, ValueError):
        return None
def ad_isle(belge):
    try:
        zarf = json.loads(((belge.get("fields") or {}).get("zarf") or {}).get("stringValue") or "null")
        g = zarf["govde"]
        if not imza_dogru(g, zarf.get("imza", ""), anahtar):
            raise ValueError("imza tutmadı")
        ad, zaman = g.get("ad"), g.get("zaman")
        if g.get("t") != "betik-ad" or g.get("okul") != okul or g.get("tahta") != tahta or not isinstance(zaman, int) \
                or not isinstance(ad, str) or not 1 <= len(ad.strip()) <= 60 or re.search(r"[\x00-\x1f\x7f]", ad):
            raise ValueError("bu tahta için değil ya da bozuk")
    except (ValueError, KeyError, TypeError, AttributeError) as x:
        gunluk("[UYARI] Tahta adı alınmadı: %s." % x)
        return
    eski = oku_json(e["C_PANEL_AD"], {}) or {}
    if eski.get("okul") == okul and isinstance(eski.get("zaman"), int) and zaman <= eski["zaman"]:
        return
    yaz(e["C_PANEL_AD"], json.dumps({"okul": okul, "ad": ad.strip(), "zaman": zaman}, ensure_ascii=False))
    secim = duzen_secimi()
    if not secim or zaman > secim[1]:
        duzen_modu_yaz(g.get("duzenModu"))
        if secim and g.get("duzenModu"):
            os.remove(e["C_DUZEN_SECIM"])
    if ad.strip() != eski.get("ad"):
        gunluk("[OK] Paneldeki tahta adı: " + ad.strip())
if ad_belge:
    ad_isle(ad_belge)
# Yeni katılan tahta: panelde düzen pasifse hiç kurulmaz (2.16.0)
yeni_duzen = None
if duzen_belge:
    try:
        zarf = json.loads(((duzen_belge.get("fields") or {}).get("zarf") or {}).get("stringValue") or "null")
        g = zarf["govde"]
        if not imza_dogru(g, zarf.get("imza", ""), anahtar) or g.get("t") != "betik-duzen" or g.get("okul") != okul:
            raise ValueError("imza ya da okul tutmadı")
        if not duzen_secimi():
            duzen_modu_yaz(g.get("mod"))
        if duzen_modu() != "pasif":
            yeni_duzen = g.get("duzen")
    except (ValueError, KeyError, TypeError, AttributeError) as x:
        gunluk("[UYARI] Okulun masaüstü düzeni alınmadı: %s." % x)

# ---- Ekranda bildirim (2.7.0): kilitsiz tahtada iş sürerken ortada "güncelleniyor, lütfen bekleyiniz",
# bitince "iyi dersler" yazar ve kalkar. Açık grafik oturumun kullanıcısıyla küçük bir GTK penceresi çalışır;
# durum /run/tahta-ayar/bildirim.json'dan okunur. Oturum yoksa (giriş ekranı) bir şey gösterilmez.
BILDIRIM_DIZIN = (e.get("C_KOK") or "") + "/run/tahta-ayar"
BILDIRIM_DURUM = BILDIRIM_DIZIN + "/bildirim.json"
BILDIRIM_PENCERE = r'''
import json, os, sys, time, gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, GLib, Gdk
YOL = sys.argv[1]
CSS = b"""
window { background: transparent; }
.kart { background: #1e3a5f; border-radius: 18px; padding: 34px 48px; }
.baslik { color: #ffffff; font-size: 30px; font-weight: 600; }
.alt { color: #c8d6e8; font-size: 20px; }
spinner { color: #ffffff; }
progressbar trough { background: #34537c; border: none; border-radius: 5px; min-height: 10px; }
progressbar progress { background: #ffffff; border: none; border-radius: 5px; min-height: 10px; }
.kart.bitti { background: #1f7a4d; }
.kart.hata { background: #9b2c2c; }
"""
p = Gtk.CssProvider(); p.load_from_data(CSS)
Gtk.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), p, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
w = Gtk.Window(type=Gtk.WindowType.POPUP)
w.set_keep_above(True); w.set_position(Gtk.WindowPosition.CENTER)
ekran = w.get_screen(); gorsel = ekran.get_rgba_visual()
if gorsel: w.set_visual(gorsel); w.set_app_paintable(True)
kart = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10); kart.get_style_context().add_class("kart")
ust = Gtk.Box(spacing=18); don = Gtk.Spinner(); don.set_size_request(40, 40); don.start()
b = Gtk.Label(label="Tahta güncelleniyor"); b.get_style_context().add_class("baslik"); ust.set_halign(Gtk.Align.CENTER)
ust.pack_start(don, False, False, 0); ust.pack_start(b, False, False, 0)
a = Gtk.Label(label="Lütfen tahtayı kapatmayınız. Birkaç dakika sürebilir."); a.get_style_context().add_class("alt"); a.set_xalign(0.5); a.set_justify(Gtk.Justification.CENTER)
kart.pack_start(ust, False, False, 0); kart.pack_start(a, False, False, 0)
c = Gtk.ProgressBar(); c.set_no_show_all(True); c.set_margin_top(8); kart.pack_start(c, False, False, 0)
w.add(kart); w.show_all()
# Sistem güncellemesinin yüzdesi (2.18.0); dosya yoksa çubuk görünmez
def yuzde():
    try:
        y = int(open(os.path.join(os.path.dirname(YOL), "sistem-yuzde")).read(8))
    except (OSError, ValueError):
        y = None
    c.set_visible(y is not None)
    b.set_text("Tahta güncelleniyor" + (" · %" + str(y) if y is not None else ""))
    if y is not None:
        c.set_fraction(min(max(y, 0), 100) / 100)
bas = time.time(); bitti = [False]
def bak():
    try:
        d = json.load(open(YOL, encoding="utf-8"))
    except Exception:
        d = {}
    if bitti[0]:
        return False
    if d.get("durum") in ("bitti", "hata") or time.time() - bas > 5 * 3600:
        bitti[0] = True
        don.stop(); don.hide(); c.hide()
        ok = d.get("durum") == "bitti"
        kart.get_style_context().add_class("bitti" if ok else "hata")
        b.set_text("Güncelleme bitti" if ok else "Güncelleme tamamlanamadı")
        a.set_text("İyi dersler!" if ok else "Tahta kullanılabilir. Ayrıntı panelde.")
        w.set_position(Gtk.WindowPosition.CENTER)
        GLib.timeout_add_seconds(6, Gtk.main_quit)
        return False
    if d.get("yazi"):
        a.set_text(d["yazi"])
    yuzde()
    return True
GLib.timeout_add(1000, bak)
Gtk.main()
'''
bildirim_acik, bildirim_suruyor, bildirim_surec = [False], [False], [None]
def oturum_bul():
    # Açık grafik oturum: DISPLAY'i olan, uid >= 1000 bir süreç; XAUTHORITY'si ya da ev dizinindeki .Xauthority
    import pwd
    for pid in sorted(os.listdir("/proc"), key=lambda x: (not x.isdigit(), x)):
        if not pid.isdigit():
            continue
        try:
            uid = os.stat("/proc/" + pid).st_uid
            if uid < 1000:
                continue
            ort = dict(x.split("=", 1) for x in open("/proc/%s/environ" % pid, "rb").read().decode("utf-8", "replace").split("\0") if "=" in x)
        except (OSError, ValueError):
            continue
        if ort.get("DISPLAY"):
            try:
                kul = pwd.getpwuid(uid)
            except KeyError:
                continue
            xa = ort.get("XAUTHORITY") or os.path.join(kul.pw_dir, ".Xauthority")
            return kul.pw_name, ort["DISPLAY"], xa
    return None
# 2.8.2: tahta açılırken iş, oturum açılmadan başlar. İş sürdükçe oturum beklenir, açılınca uyarı gösterilir.
def bildirim_ac(ara=2):
    while bildirim_suruyor[0]:
        try:
            o = oturum_bul()
            if o:
                pencere = BILDIRIM_DIZIN + "/bildirim.py"
                yaz(pencere, BILDIRIM_PENCERE)
                p = subprocess.Popen(["runuser", "-u", o[0], "--", "env", "DISPLAY=" + o[1], "XAUTHORITY=" + o[2], "python3", pencere, BILDIRIM_DURUM],
                                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
                time.sleep(ara)
                bildirim_surec[0] = p
                if p.poll() is None:   # oturum henüz hazır değilse pencere hemen kapanır, yeniden denenir
                    return
        except Exception:
            pass
        time.sleep(ara)
# Servis bitince systemd pencereyi de kapatır: "Güncelleme bitti" yazısı görünüp kalkana kadar beklenir.
def bildirim_bekle():
    p = bildirim_surec[0]
    if p and p.poll() is None:
        try:
            p.wait(timeout=10)
        except subprocess.TimeoutExpired:
            pass
def bildirim(durum, yazi=""):
    if durum == "suruyor":
        try:
            os.remove(BILDIRIM_DIZIN + "/sistem-yuzde")   # önceki güncellemeden kalan
        except OSError:
            pass
    if e.get("C_KOK"):
        # Testte yalnız durum dosyası yazılır
        os.makedirs(BILDIRIM_DIZIN, exist_ok=True)
        yaz(BILDIRIM_DURUM, json.dumps({"durum": durum, "yazi": yazi}, ensure_ascii=False))
        return
    try:
        os.makedirs(BILDIRIM_DIZIN, exist_ok=True)
        yaz(BILDIRIM_DURUM, json.dumps({"durum": durum, "yazi": yazi}, ensure_ascii=False))
        bildirim_suruyor[0] = durum == "suruyor"
        if durum == "suruyor" and not bildirim_acik[0]:
            bildirim_acik[0] = True
            threading.Thread(target=bildirim_ac, daemon=True).start()
    except Exception:
        pass

# 2.8.3: çıktı boruya değil dosyaya yazılır ve yalnız betiğin kendisi beklenir. Boruda, arkada kalan bir alt süreç
# (site simgesi için açılan Chrome) çıkışı açık tutunca iş bitse de süre dolana kadar bekleniyor, ekranda
# "Tahta güncelleniyor" dönüp duruyordu. Arkada kalanı servis kapanırken systemd kapatır.
def betik_cagir(*arg, zaman=600):
    with tempfile.TemporaryFile() as f:
        p = subprocess.Popen(["bash", kurulu] + list(arg), stdin=subprocess.DEVNULL, stdout=f, stderr=subprocess.DEVNULL, start_new_session=True)
        try:
            p.wait(timeout=zaman)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(p.pid, 9)
            except OSError:
                pass
            p.wait()
            return None
        f.seek(0)
        cikti = f.read().decode("utf-8", "replace")
    for s in reversed(cikti.strip().splitlines()):
        s = s.strip()
        if s.startswith("{"):
            try:
                return json.loads(s)
            except ValueError:
                pass
    return None
def surum_t(s):
    return tuple(int(x) for x in s.split("."))
def betik_surumu():
    try:
        return subprocess.run(["bash", kurulu, "--saglik"], capture_output=True, text=True).stdout.strip().splitlines()[-1]
    except Exception:
        return e["C_SURUM"]

def duzen_kur(duzen):
    with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False, encoding="utf-8") as f:
        json.dump(duzen, f, ensure_ascii=False)
        yol = f.name
    try:
        return betik_cagir("--duzen-al=@" + yol)
    finally:
        os.remove(yol)

yapilan, uyarilar, hatalar = [], [], []
paket_sayisi, yeniden = None, False

# Bir paketi uygular: betik, yer imleri, adımlar, sistem güncellemesi (bu sırayla).
def uygula(g, alan, on):
    global paket_sayisi, yeniden
    def metin(ad):
        return (alan.get(ad) or {}).get("stringValue")
    def topla(ad, j):
        ad = on + ad
        if not j:
            hatalar.append(ad + ": betik yanıt vermedi")
            return
        if j.get("sonuc") == "hata":
            hatalar.append(ad + ": " + "; ".join(j.get("hatalar") or ["hata"])[:200])
        elif j.get("sonuc") == "uyari":
            uyarilar.append(ad + ": " + "; ".join(j.get("uyarilar") or ["uyarı"])[:200])
            yapilan.append(ad)
        else:
            yapilan.append(ad)

    # 1) Betik sürümü
    b = g.get("betik")
    if isinstance(b, dict):
        hedef = b.get("surum")
        simdiki = betik_surumu()
        if not (isinstance(hedef, str) and re.fullmatch(r"\d+\.\d+\.\d+", hedef)):
            hatalar.append(on + "betik: sürüm geçersiz")
        elif re.fullmatch(r"\d+\.\d+\.\d+", simdiki) and surum_t(hedef) <= surum_t(simdiki):
            yapilan.append(on + "betik zaten v" + simdiki)
        else:
            try:
                veri = base64.b64decode(metin("dosya") or "")
            except Exception:
                veri = b""
            icerik = veri.decode("utf-8", "replace")
            if len(veri) != b.get("boyut") or hashlib.sha256(veri).hexdigest() != b.get("sha256"):
                hatalar.append(on + "betik: dosya özeti tutmadı, kurulmadı")
            elif not icerik.startswith("#!/bin/bash\n") or not re.search(r'^SURUM="%s"$' % re.escape(hedef), icerik[:1024], re.M):
                hatalar.append(on + "betik: dosya Tahta Ayar betiği değil")
            else:
                # Tahtadaki listeler ve uzak bölümü korunur
                try:
                    eski = open(kurulu, encoding="utf-8").read()
                except OSError:
                    eski = ""
                for ad in ("LISTELER", "UZAK"):
                    desen = re.compile(r"^# >>> %s >>>\n.*?^# <<< %s <<<$" % (ad, ad), re.S | re.M)
                    m = desen.search(eski)
                    if m and desen.search(icerik):
                        icerik = desen.sub(lambda _: m.group(0), icerik, count=1)
                yeni = kurulu + ".yeni"
                yaz(yeni, icerik, 0o755)
                n = subprocess.run(["bash", "-n", yeni], capture_output=True)
                s = subprocess.run(["bash", yeni, "--saglik"], capture_output=True, text=True)
                if n.returncode != 0 or s.returncode != 0 or s.stdout.strip().splitlines()[-1:] != [hedef]:
                    os.remove(yeni)
                    hatalar.append(on + "betik: v" + hedef + " sağlık denetiminden geçmedi, kurulmadı")
                else:
                    if os.path.exists(kurulu):
                        subprocess.run(["cp", "-p", kurulu, kurulu + ".yedek"])
                    os.replace(yeni, kurulu)
                    yapilan.append(on + "betik v" + hedef)
                    gunluk("[OK] Betik v%s kuruldu." % hedef)

    # 1b) Sıfırlama (2.19.0): yalnız bu tahtaya gönderilen pakette
    if g.get("t") == "betik-tahta" and g.get("sifirla") in ("betik", "fabrika"):
        topla("ayarlar geri alındı" if g["sifirla"] == "betik" else "fabrika ayarları", betik_cagir("--sifirla=" + g["sifirla"]))
        yeniden = True
    # Seçmeli (2.20.0): ["chrome", "duzen"] gibi
    elif g.get("t") == "betik-tahta" and isinstance(g.get("sifirla"), list) and g["sifirla"]:
        AD = {"chrome": "Chrome", "firefox": "Firefox", "varsayilan": "varsayılan tarayıcı", "duzen": "masaüstü düzeni"}
        sec = [a for a in AD if a in g["sifirla"]]
        if sec:
            topla(", ".join(AD[a] for a in sec) + " geri alındı", betik_cagir("--sifirla=secili:" + ",".join(sec)))

    # 2) Yer imleri (betiğe kaydedilir ve tarayıcılara uygulanır)
    imler = g.get("yerImleri")
    if isinstance(imler, list):
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False, encoding="utf-8") as f:
            json.dump(imler, f, ensure_ascii=False)
            imdosya = f.name
        try:
            topla("yer imleri", betik_cagir("--yer-imleri=@" + imdosya))
        finally:
            os.remove(imdosya)

    # 2b) Masaüstü düzeni (2.13.0): simgeler bir sonraki oturum açılışında yerine geçer
    if isinstance(g.get("duzen"), dict):
        topla("masaüstü düzeni", duzen_kur(g["duzen"]))

    # 2c) Otomatik oturum açma (2.15.0): yeniden başlayınca geçerli olur
    if g.get("otoGiris") in ("ac", "kapat"):
        topla("otomatik giriş (%s)" % ("açık" if g["otoGiris"] == "ac" else "kapalı"), betik_cagir("--oto-giris-panel=" + g["otoGiris"]))

    # 3) Ayar adımları (yalnız panelin beyaz listesi)
    izinli = e["C_PANEL_ADIMLARI"].split()
    adimlar = [a for a in (g.get("adimlar") or []) if a in izinli]
    if adimlar:
        topla("ayarlar", betik_cagir("--uygula", "--adimlar=" + ",".join(adimlar)))

    # 4) Sistem güncellemesi (yalnız paket isterse; saat sınırı yok)
    # 2.7.0: panel "açılışta" seçtiyse zil çalışmasında yapılmaz, bir sonraki açılışa bırakılır (ders bölünmez).
    if g.get("sistem") is True:
        if ZIL and g.get("sistemZaman") == "acilista":
            yaz(BEKLEYEN, "%s %d\n" % (g.get("t"), g["surum"]))
            yapilan.append(on + "sistem güncellemesi açılışta yapılacak")
            gunluk("[BİLGİ] Sistem güncellemesi bir sonraki açılışa bırakıldı.")
        else:
            sistem_guncelle()

def sistem_guncelle():
    global paket_sayisi, yeniden
    j = betik_cagir("--sistem-guncelle", zaman=4 * 3600)
    if not j:
        hatalar.append("sistem güncellemesi: betik yanıt vermedi")
    elif j.get("sonuc") == "hata":
        hatalar.append("sistem güncellemesi: " + "; ".join(j.get("hatalar") or ["hata"])[:200])
    elif j.get("sonuc") == "uyari":
        uyarilar.append("sistem güncellemesi: " + "; ".join(j.get("uyarilar") or ["uyarı"])[:200])
        yapilan.append("sistem güncellemesi")
    else:
        yapilan.append("sistem güncellemesi")
    if j:
        if isinstance(j.get("paket_sayisi"), int):
            paket_sayisi = (paket_sayisi or 0) + j["paket_sayisi"]
        yeniden = yeniden or bool(j.get("yeniden_baslat"))
    try:
        os.remove(BEKLEYEN)
    except OSError:
        pass

def tur_(v):
    if isinstance(v, bool):
        return {"booleanValue": v}
    if isinstance(v, int):
        return {"integerValue": str(v)}
    return {"stringValue": str(v)}
def gonder(alanlar):
    # Kurulumda seçilen düzen modu panele özet yazısıyla gider (Firestore kuralı yeni alan kabul etmez). Panel bu yazıyı okur.
    secim = duzen_secimi()
    if secim:
        ad = {"kilitli": "kilitli", "sabit": "taşınabilir", "pasif": "pasif"}[secim[0]]
        alanlar = {**alanlar, "ozet": ("kurulumda düzen: " + ad + " · " + alanlar["ozet"])[:300]}
    govde = json.dumps({"fields": {k: tur_(v) for k, v in alanlar.items()}}).encode("utf-8")
    istek = urllib.request.Request(e["C_ADRES"] + "/betikDurum/" + okul + "--" + tahta + "?key=" + e["C_ANAHTAR"], data=govde, method="PATCH", headers={"Content-Type": "application/json"})
    urllib.request.urlopen(istek, timeout=20).read()

bas = time.time()
okul_surum = onceki_oku(e["C_SURUM_DOSYA"])
tahta_surum = onceki_oku(e["C_TAHTA_SURUM_DOSYA"])

# ---- Yeni katılan tahta (2.9.1) ----
try:
    katildi = int(os.path.getmtime(e["C_YENI"]) * 1000)
except OSError:
    katildi = None
if katildi is not None:
    # Liste ilk paketin bitmesini beklemesin. Yazılamazsa paket bitince zaten yazılır.
    try:
        gonder({"okul": okul, "tahta": tahta, "ad": socket.gethostname()[:60], "betik": betik_surumu()[:20], "paket": okul_surum,
                "sonuc": "tamam", "ozet": "tahta panele katıldı", "paketSayisi": -1, "yenidenBaslat": False,
                "zaman": int(time.time() * 1000), "sureSn": 0})
    except Exception as x:
        gunluk("[UYARI] Tahta panel listesine yazılamadı: " + str(x)[:120])
    if not tahta_hata and not duzen_hata:
        os.remove(e["C_YENI"])
is_yapildi = False
# Yarıda kalan paket (2.23.0): iş sürerken tahta kapanırsa işaret kalır. Bir kez daha denenir, yine bitmezse hata bildirilir.
try:
    yarim = json.load(open(e["C_YARIM"], encoding="utf-8"))
    yarim = yarim if isinstance(yarim, dict) else {}
except (OSError, ValueError):
    yarim = {}
# Okul paketi önce, tahta paketi sonra: ikisi aynı ayara dokunursa tahtaya özel olan kalır.
for belge, tur, ad, on, dosya in ((okul_belge, "betik-okul", "Okul paketi", "", e["C_SURUM_DOSYA"]),
                                   (tahta_belge, "betik-tahta", "Tahta paketi", "tahta: ", e["C_TAHTA_SURUM_DOSYA"])):
    if belge is None:
        continue
    d = denetle(belge, tur, ad)
    if not d:
        continue
    g, alan = d
    onceki = onceki_oku(dosya)
    kalan = yarim.get(tur) if isinstance(yarim.get(tur), dict) and yarim[tur].get("surum") == g["surum"] == onceki else None
    if kalan and kalan.get("deneme") != 1:
        is_yapildi = True
        hatalar.append(on + "iş iki kez yarıda kaldı, yeniden gönderin")
        gunluk("[HATA] %s %d iki kez yarıda kaldı, bırakıldı." % (ad, g["surum"]))
        continue
    if g["surum"] <= onceki and not kalan:
        print("[BİLGİ] %s %d zaten uygulandı." % (ad, g["surum"]))
        continue
    # Önce işaretle: yarıda kalan ya da tahtayı bozan bir paket her açılışta yeniden çalışmaz (panelden yeniden gönderilir).
    yaz(dosya, "%d\n" % g["surum"])
    if tur == "betik-okul":
        okul_surum = g["surum"]
    else:
        tahta_surum = g["surum"]
    gunluk("== %s %d uygulanıyor (okul %s, tahta %s) ==" % (ad, g["surum"], okul, tahta))
    # 2.17.0: tahta katılmadan önce gönderilmiş paketin ayarları uygulanmaz (kurulumda ne seçildiyse o kalır); yalnız yeni betik alınır.
    if katildi is not None and isinstance(g.get("zaman"), int) and g["zaman"] < katildi:
        g = {**g, "adimlar": [], "yerImleri": None, "sistem": False, "duzen": None, "otoGiris": None, "sifirla": None}
        gunluk("[BİLGİ] Paketin ayarları atlandı: tahta katılmadan önce gönderilmiş.")
        if not g.get("betik"):
            continue
    yalniz_im = isinstance(g.get("yerImleri"), list) and not (g.get("betik") or g.get("adimlar") or g.get("sistem") or g.get("duzen") or g.get("otoGiris"))
    bildirim("suruyor", "Yer imleri yenileniyor, lütfen bekleyiniz." if yalniz_im else "Lütfen tahtayı kapatmayınız. Birkaç dakika sürebilir." if not g.get("sistem") or (ZIL and g.get("sistemZaman") == "acilista") else "Lütfen tahtayı kapatmayınız.\nSistem güncellemesi uzun sürebilir.")
    is_yapildi = True
    if kalan:
        gunluk("[BİLGİ] Paket yarıda kalmıştı, yeniden deneniyor.")
    yarim[tur] = {"surum": g["surum"], "deneme": 2 if kalan else 1}
    yaz(e["C_YARIM"], json.dumps(yarim))
    uygula(g, alan, on)

# Yeni katılan tahta: okulun masaüstü düzeni (2.14.0). Paketlerden biri düzen getirdiyse o kalır.
# Eksik kısayol uyarı sayılmaz; olmazsa tahtanın katılması bozulmaz, düzen panelden yeniden gönderilir.
if yeni_duzen and not os.path.exists(e["C_DUZEN"]):
    is_yapildi = True
    j = duzen_kur(yeni_duzen)
    if j and j.get("sonuc") != "hata":
        yapilan.append("masaüstü düzeni")
    else:
        uyarilar.append("masaüstü düzeni kurulamadı: " + "; ".join((j or {}).get("hatalar") or ["betik yanıt vermedi"])[:150])

# Zil çalışmasında bırakılan sistem güncellemesi: açılışta yapılır (bu açılışta bir paket zaten yaptıysa dosya silinmiştir).
if not ZIL and os.path.exists(BEKLEYEN):
    gunluk("== Bekleyen sistem güncellemesi yapılıyor ==")
    bildirim("suruyor", "Lütfen tahtayı kapatmayınız.\nSistem güncellemesi uzun sürebilir.")
    is_yapildi = True
    sistem_guncelle()

if not is_yapildi:
    # Katılırken atlanan eski paket panelde "bekliyor" görünmesin: sürümü bildirilir (2.18.0)
    if katildi is not None and okul_surum + tahta_surum > 0:
        try:
            gonder({"okul": okul, "tahta": tahta, "ad": socket.gethostname()[:60], "betik": betik_surumu()[:20], "paket": okul_surum, "tahtaPaket": tahta_surum,
                    "sonuc": "tamam", "ozet": "tahta panele katıldı", "paketSayisi": -1, "yenidenBaslat": False, "zaman": int(time.time() * 1000), "sureSn": 0})
        except Exception as x:
            gunluk("[UYARI] Paket sürümü panele yazılamadı: " + str(x)[:120])
    sys.exit(1 if bozuk else 0)

sonuc = "hata" if hatalar else ("uyari" if uyarilar else "tamam")
ozet = " · ".join(hatalar + uyarilar + yapilan)[:300] or "yapılacak iş yoktu"
durum = {"okul": okul, "tahta": tahta, "ad": socket.gethostname()[:60], "betik": betik_surumu()[:20], "paket": okul_surum,
         "sonuc": sonuc, "ozet": ozet, "paketSayisi": paket_sayisi if paket_sayisi is not None else -1,
         "yenidenBaslat": yeniden, "zaman": int(time.time() * 1000), "sureSn": int(time.time() - bas), "tahtaPaket": tahta_surum}
yaz(e["C_SON"], json.dumps(durum, ensure_ascii=False))
try:
    os.remove(e["C_YARIM"])
except OSError:
    pass
bildirim("hata" if sonuc == "hata" else "bitti")
gunluk("[%s] Paket (okul %d, tahta %d): %s" % ({"tamam": "OK", "uyari": "UYARI", "hata": "HATA"}[sonuc], okul_surum, tahta_surum, ozet))

# ---- Sonucu panele yaz (betikDurum/<okul>--<tahta>) ----
# tahtaPaket alanını bilmeyen eski Firestore kuralı yazımı reddeder (403): o zaman alansız yeniden yazılır.
alanlar = dict(durum)
for deneme in range(4):
    try:
        gonder(alanlar)
        break
    except urllib.error.HTTPError as h:
        if h.code == 403 and "tahtaPaket" in alanlar:
            alanlar.pop("tahtaPaket")
            continue
        hata = "HTTP %d" % h.code
    except Exception as x:
        hata = str(x)[:120]
    if deneme == 3:
        gunluk("[UYARI] Sonuç panele yazılamadı: " + hata)
    else:
        time.sleep(int(e["C_BEKLE"]))
bildirim_bekle()
sys.exit(1 if sonuc == "hata" or bozuk else 0)
PY
    CEK_KOD=$?
    # Betik bu çalışmada yenilendiyse servisleri yeni sürüm düzeltir ve dinleyici yeni kodla yeniden başlar.
    SONRAKI_BETIK="$(bash "$KOK$KURULU_YOL" --saglik 2>/dev/null | tail -1)"
    if [ -n "$SONRAKI_BETIK" ] && [ "$SONRAKI_BETIK" != "$ONCEKI_BETIK" ] \
       && [ "$(printf '%s\n%s\n' 2.7.0 "$SONRAKI_BETIK" | sort -V | head -1)" = "2.7.0" ]; then
      bash "$KOK$KURULU_YOL" --servis-esitle >/dev/null 2>&1
      [ -z "$KOK" ] && systemctl try-restart tahta-ayar-dinle.service >/dev/null 2>&1
    fi
    # Art arda ziller arasında en az 20 sn (Firestore okuması sınırlı kalsın)
    [ -f "$KOK$ZIL_ISARET" ] && sleep "${TAHTA_TEST_ZIL_ARA:-20}"
  done
  exit $CEK_KOD
fi

# ---------- Panelden kapatma / yeniden başlatma (2.10.0) ----------
# Yarıda kesilmemesi gereken iş: panel paketi / sistem güncellemesi ya da başka bir paket kurulumu (dpkg kilidi).
is_suruyor() {
  if [ -n "$KOK" ]; then [ -f "$KOK/is-suruyor" ]; return; fi
  systemctl is-active --quiet tahta-ayar-cek.service && return 0
  python3 - <<'PY'
import fcntl, sys
for y in ("/var/lib/dpkg/lock-frontend", "/var/lib/dpkg/lock"):
    try:
        with open(y, "r+") as f:
            fcntl.lockf(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        sys.exit(0)
    except OSError:
        pass
sys.exit(1)
PY
}
if [ "$MOD" = "guc" ]; then
  if yonetilen_mi; then echo "[BİLGİ] Kilit kurulu: kapatma kilit panelinden yapılır."; exit 0; fi
  [ -n "$KOK" ] || [ "$(id -u)" -eq 0 ] || { echo "[HATA] --guc root ister."; exit 1; }
  GUC_SURE="${TAHTA_TEST_GUC_SURE:-60}"
  mkdir -p "$(dirname "$KOK$KAYIT_DOSYA")"
  if [ -z "$KOK" ]; then
    G_ISLEM="$GUC_ISLEM" G_SURE="$GUC_SURE" python3 - <<'PY' &
import os, pwd, subprocess, sys
PENCERE = r"""
import sys, time, gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, GLib, Gdk
is_, son = sys.argv[1], time.time() + int(sys.argv[2])
p = Gtk.CssProvider()
p.load_from_data(b".kart { background: #9a3412; border-radius: 18px; padding: 30px 44px; } .baslik { color: #fff; font-size: 30px; font-weight: 600; } .alt { color: #ffe4d6; font-size: 20px; } window { background: transparent; }")
Gtk.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), p, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
w = Gtk.Window(type=Gtk.WindowType.POPUP); w.set_keep_above(True); w.set_position(Gtk.WindowPosition.CENTER)
g = w.get_screen().get_rgba_visual()
if g: w.set_visual(g); w.set_app_paintable(True)
k = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10); k.get_style_context().add_class("kart")
b = Gtk.Label(); b.get_style_context().add_class("baslik")
a = Gtk.Label(label="Lütfen çalışmanızı kaydedin."); a.get_style_context().add_class("alt")
k.pack_start(b, False, False, 0); k.pack_start(a, False, False, 0); w.add(k)
def yaz():
    b.set_text("Tahta %d saniye sonra %s" % (max(0, round(son - time.time())), {"kapat": "kapanacak", "kilit-kur": "kilitlenecek"}.get(is_, "yeniden başlatılacak")))
    return True
yaz(); w.show_all(); GLib.timeout_add(500, yaz); Gtk.main()
"""
# Açık grafik oturum yoksa (giriş ekranı) uyarı gösterilmez
for pid in filter(str.isdigit, os.listdir("/proc")):
    try:
        uid = os.stat("/proc/" + pid).st_uid
        if uid < 1000:
            continue
        ort = dict(x.split("=", 1) for x in open("/proc/%s/environ" % pid, "rb").read().decode("utf-8", "replace").split("\0") if "=" in x)
        kul = pwd.getpwuid(uid)
    except (OSError, ValueError, KeyError):
        continue
    if ort.get("DISPLAY"):
        xa = ort.get("XAUTHORITY") or os.path.join(kul.pw_dir, ".Xauthority")
        sys.exit(subprocess.run(["runuser", "-u", kul.pw_name, "--", "env", "DISPLAY=" + ort["DISPLAY"], "XAUTHORITY=" + xa, "python3", "-c", PENCERE,
                                 os.environ["G_ISLEM"], os.environ["G_SURE"]]).returncode)
PY
  fi
  sleep "$GUC_SURE"
  # Geri sayım sırasında güncelleme başladıysa vazgeçilir: Pardus yarıda kalmasın
  if is_suruyor; then
    echo "$(date '+%d.%m.%Y %H:%M:%S') [UYARI] Panelden $GUC_ISLEM yapılmadı: güncelleme sürüyor." | tee -a "$KOK$KAYIT_DOSYA"
    exit 1
  fi
  echo "$(date '+%d.%m.%Y %H:%M:%S') [OK] Panelden $GUC_ISLEM isteği uygulanıyor." | tee -a "$KOK$KAYIT_DOSYA"
  if [ "$GUC_ISLEM" = "kilit-kur" ]; then
    # Depodaki kur.sh kilidi kurar; tahta paneldeki kimliğini korur. Kimlik okulla başlamalı (t-... -> <okul>-t-...).
    IFS=$'\t' read -r G_OKUL G_ANAHTAR G_TAHTA < <(python3 -c 'import json,sys
u = json.load(open(sys.argv[1], encoding="utf-8")); print("\t".join(str(u.get(k) or "") for k in ("okul", "anahtar", "tahta")))' "$KOK$UZAK_AYAR")
    if [ -z "$G_OKUL" ] || [ -z "$G_ANAHTAR" ] || [ -z "$G_TAHTA" ]; then echo "[HATA] uzak.json eksik, kilit kurulmadı." | tee -a "$KOK$KAYIT_DOSYA"; exit 1; fi
    case "$G_TAHTA" in "$G_OKUL"-*) ;; *) G_TAHTA="$G_OKUL-$G_TAHTA" ;; esac
    if [ -n "$KOK" ]; then export TAHTA_KILIT_KOK="$KOK" KURU_SISTEM=1; fi
    export KURULUM_BILGI_KLASOR="$KOK$DURUM_DIZIN"
    if bash "$KOK$KILIT_DEPO/kur.sh" --evet --okul "$G_OKUL" --panel-acik "$G_ANAHTAR" --tahta-id "$G_TAHTA" >> "$KOK$KAYIT_DOSYA" 2>&1; then
      # Betik yönetilen moda geçer: kendi dinleyicisi ve açılış servisi kapanır
      bash "$KOK$KURULU_YOL" --esitle=panel >/dev/null 2>&1
      echo "$(date '+%d.%m.%Y %H:%M:%S') [OK] Kilit-Pano kuruldu." | tee -a "$KOK$KAYIT_DOSYA"
      exit 0
    fi
    # Yarım kurulum bırakılmaz: geri alınır, tahta betikli hâliyle ve aynı kimlikle sürer
    G_YEDEK="$(cat "$KOK$UZAK_AYAR")"
    [ -f "$KOK$KILIT_DEPO/kaldir.sh" ] && bash "$KOK$KILIT_DEPO/kaldir.sh" --evet >> "$KOK$KAYIT_DOSYA" 2>&1
    printf '%s\n' "$G_YEDEK" > "$KOK$UZAK_AYAR"
    bash "$KOK$KURULU_YOL" --esitle=panel >/dev/null 2>&1
    echo "$(date '+%d.%m.%Y %H:%M:%S') [HATA] Kilit-Pano kurulamadı, geri alındı. Ayrıntı bu dosyada." | tee -a "$KOK$KAYIT_DOSYA"
    exit 1
  fi
  [ "$GUC_ISLEM" = "kapat" ] && GUC_KOMUT=poweroff || GUC_KOMUT=reboot
  if [ -n "$KOK" ]; then echo "$GUC_KOMUT" >> "$KOK/guc-komut"; exit 0; fi
  systemctl "$GUC_KOMUT"
  exit $?
fi

# ---------- Uzaktan başlatma: Wake-on-LAN (2.9.0) ----------
# Dinleyici açılışta kablolu kartı, tahta kapalıyken uyandırma paketini dinleyecek biçimde ayarlar (NetworkManager kaydıyla).
# Panelin imzalı "wol" zilinde bu tahtanın MAC/ağ bilgisini tek kullanımlık yanıt kutusuna yazar; listede MAC varsa aynı
# ağdaki kapalı tahtalara uyandırma paketi yollar. Firestore kullanılmaz. BIOS'taki "PME ile uyan" buradan görülmez.
# $1: zil gövdesindeki imzalı zarf (boşsa yalnız kart ayarlanır). Çıkış 0: ayar kalıcı yazıldı ya da kart desteklemiyor.
# Aynı yol 2.10.0'da imzalı "guc" zilini de işler (t: betik-guc, islem: kapat | yeniden-baslat): bir dakika geri sayan
# --guc çalışması başlatılır, sonuç yanıt kutusuna yazılır. Güncelleme ya da ayar işi sürerken yapılmaz ("mesgul").
uzak_wol() {
  local mesgul=0
  is_suruyor && mesgul=1
  W_SON="$KOK$SON_CEK" W_YUZDE="$KOK$SISTEM_YUZDE" W_DEPO="$KOK$KILIT_DEPO" W_MESGUL="$mesgul" W_KURULU="$KURULU_YOL" W_ZARF="${1:-}" W_KOK="$KOK" W_AYAR="$KOK$UZAK_AYAR" W_GORULEN="$KOK$DURUM_DIZIN/wol-gorulen.json" W_ZIL="${ZIL_ADRES%%tahta-ayar/*}" python3 - <<'PY'
import array, base64, fcntl, ipaddress, json, os, re, socket, struct, subprocess, sys, tempfile, time
e = os.environ
KOK = e["W_KOK"]
MAC = re.compile(r"[0-9a-f][02468ace](:[0-9a-f]{2}){5}")
def oku(y):
    try:
        with open(y, encoding="utf-8") as f:
            return f.read().strip()
    except OSError:
        return ""
def calistir(*k):
    try:
        r = subprocess.run(k, capture_output=True, text=True, timeout=15, env={**e, "LC_ALL": "C"})
        return r.stdout.strip() if r.returncode == 0 else ""
    except (OSError, subprocess.SubprocessError):
        return ""

# Gerçek kablolu kart (sanal ve Wi-Fi değil); kablosu takılı olan öne geçer.
def kart_bul():
    d, l = KOK + "/sys/class/net", []
    try:
        adlar = sorted(os.listdir(d))
    except OSError:
        return None
    for a in adlar:
        p = os.path.join(d, a)
        mac = oku(p + "/address").lower()
        if os.path.exists(p + "/device") and not os.path.exists(p + "/wireless") and oku(p + "/type") == "1" \
                and MAC.fullmatch(mac) and mac != "00:00:00:00:00:00":
            l.append((oku(p + "/carrier") != "1", a, mac))
    return min(l)[1:] if l else None

# ethtool paketi gerekmez: aynı çekirdek çağrısı (SIOCETHTOOL; GWOL=5, SWOL=6, WAKE_MAGIC=32)
def karti_ac(ad):
    if KOK:
        return "acik"
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        def cagir(komut, ayar=0):
            b = array.array("B", struct.pack("III6s2x", komut, 0, ayar, b""))
            fcntl.ioctl(s, 0x8946, struct.pack("16sP16x", ad.encode(), b.buffer_info()[0]))
            return struct.unpack("III6s2x", b.tobytes())
        destek, acik = cagir(5)[1:3]
        if not destek & 32:
            return "destek-yok"
        if not acik & 32:
            cagir(6, acik | 32)
        return "acik" if cagir(5)[2] & 32 else "hata"
    except OSError as x:
        return "destek-yok" if x.errno == 95 else "hata"

kart = kart_bul()
wol, kalici, ag = None, False, None
if kart:
    wol = karti_ac(kart[0])
    kalici = wol == "destek-yok"
    if not kalici:
        u = calistir("nmcli", "-g", "GENERAL.CON-UUID", "device", "show", kart[0])
        if re.fullmatch(r"[0-9a-f-]{36}", u):
            alan = "802-3-ethernet.wake-on-lan"
            if calistir("nmcli", "-g", alan, "connection", "show", u) != "magic":
                calistir("nmcli", "connection", "modify", u, alan, "magic")
            kalici = calistir("nmcli", "-g", alan, "connection", "show", u) == "magic"
    m = re.search(r"\binet (\d+\.\d+\.\d+\.\d+/\d+)", calistir("ip", "-4", "-o", "addr", "show", "dev", kart[0], "scope", "global"))
    if m:
        ag = ipaddress.ip_interface(m.group(1))
if not e["W_ZARF"]:
    sys.exit(0 if kalici else 1)

# ---- Panelin imzalı isteği ----
def kanonik(v):
    if isinstance(v, list):
        return "[" + ",".join(kanonik(x) for x in v) + "]"
    if isinstance(v, dict):
        return "{" + ",".join(json.dumps(k, ensure_ascii=False) + ":" + kanonik(v[k]) for k in sorted(v)) + "}"
    return json.dumps(v, ensure_ascii=False)
def imza_dogru(govde, imza_b64, acik_b64):
    try:
        acik, imza = base64.b64decode(acik_b64), base64.b64decode(imza_b64)
    except (ValueError, TypeError):
        return False
    if len(acik) != 32 or len(imza) != 64:
        return False
    with tempfile.TemporaryDirectory() as d:
        pem, m, s = (os.path.join(d, x) for x in "ams")
        with open(pem, "w") as f:
            f.write("-----BEGIN PUBLIC KEY-----\n" + base64.b64encode(bytes.fromhex("302a300506032b6570032100") + acik).decode() + "\n-----END PUBLIC KEY-----\n")
        with open(m, "wb") as f:
            f.write(kanonik(govde).encode("utf-8"))
        with open(s, "wb") as f:
            f.write(imza)
        return subprocess.run(["openssl", "pkeyutl", "-verify", "-pubin", "-inkey", pem, "-rawin", "-in", m, "-sigfile", s], capture_output=True).returncode == 0
def red(s):
    print("[UYARI] Uzaktan başlatma isteği reddedildi: " + s)
    sys.exit(1)
try:
    ayar = json.loads(oku(e["W_AYAR"]))
    zarf = json.loads(e["W_ZARF"])
    g = zarf["govde"]
    if not isinstance(g, dict) or not imza_dogru(g, zarf["imza"], ayar["anahtar"]):
        red("imza tutmadı")
    if g.get("t") not in ("betik-wol", "betik-guc", "betik-mesaj", "betik-istek") or g.get("okul") != ayar.get("okul") or g.get("tahta") != ayar.get("tahta"):
        red("bu tahta için değil")
    guc = g.get("islem") if g["t"] == "betik-guc" else None
    if g["t"] == "betik-guc" and guc not in ("kapat", "yeniden-baslat", "kilit-kur"):
        red("bozuk istek")
    mesaj = None
    if g["t"] == "betik-mesaj":
        mesaj = g.get("metin")
        if not isinstance(mesaj, str) or not mesaj.strip() or len(mesaj) > 1000:
            red("bozuk istek")
    istek = g.get("is") if g["t"] == "betik-istek" else None
    if g["t"] == "betik-istek" and istek not in ("karart", "uyandir", "durum", "saglik", "sogutma"):
        red("bozuk istek")
    macler, yanit, zaman = [] if guc or mesaj or istek else g.get("macler"), g.get("yanit"), g.get("zaman")
    if not isinstance(yanit, str) or not re.fullmatch(r"[0-9a-f]{32}", yanit) or type(zaman) is not int \
            or not isinstance(macler, list) or len(macler) > 40 or not all(isinstance(m, str) and MAC.fullmatch(m) and m != "00:00:00:00:00:00" for m in macler):
        red("bozuk istek")
except (ValueError, KeyError, TypeError):
    red("bozuk istek")
# Tekrar oynatma: aynı istek bir kez; en son istekten 10 dakikadan eski olan alınmaz (panel cihazlarının saati az kayabilir).
try:
    gorulen = [x for x in json.loads(oku(e["W_GORULEN"]) or "[]") if isinstance(x, list) and len(x) == 2]
except ValueError:
    gorulen = []
if any(x[0] == yanit for x in gorulen) or (gorulen and zaman < max(x[1] for x in gorulen) - 600000):
    red("eski istek")
os.makedirs(os.path.dirname(e["W_GORULEN"]), exist_ok=True)
with open(e["W_GORULEN"] + ".yeni", "w", encoding="utf-8") as f:
    json.dump((gorulen + [[yanit, zaman]])[-100:], f)
os.replace(e["W_GORULEN"] + ".yeni", e["W_GORULEN"])

def depo_surum():
    # Yarım depo sayılmaz: kur.sh ve Electron da yerinde olmalı
    d = e["W_DEPO"]
    try:
        v = json.loads(oku(d + "/kaynak/package.json")).get("version")
    except ValueError:
        return None
    return v if isinstance(v, str) and re.fullmatch(r"\d+\.\d+\.\d+", v) and os.path.isfile(d + "/kur.sh") and os.path.isfile(d + "/electron/electron") else None
def yanitla(d):
    subprocess.run(["curl", "-sS", "-f", "--max-time", "10", "--data-binary", json.dumps(d), e["W_ZIL"] + "tahta-ayar-yanit/" + yanit], capture_output=True)
# Panelden mesaj (2.18.0): açık oturumun ekranında 15 sn görünür. Pencere ayrı birimde çalışır (dinleyicinin bellek sınırına girmez).
MESAJ_PENCERE = r"""
import json, sys, textwrap, gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, GLib, Gdk
d = json.load(open(sys.argv[1], encoding="utf-8"))
p = Gtk.CssProvider()
p.load_from_data(b"window { background: transparent; } .kart { background: #1e3a5f; border-radius: 18px; padding: 34px 48px; } .ust { color: #c8d6e8; font-size: 20px; } .metin { color: #ffffff; font-size: 34px; font-weight: 600; } .uzun { font-size: 24px; }")
Gtk.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), p, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
w = Gtk.Window(type=Gtk.WindowType.POPUP); w.set_keep_above(True); w.set_position(Gtk.WindowPosition.CENTER)
g = w.get_screen().get_rgba_visual()
if g: w.set_visual(g); w.set_app_paintable(True)
k = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12); k.get_style_context().add_class("kart")
u = Gtk.Label(label="Mesaj"); u.get_style_context().add_class("ust")
# Satırlar burada bölünür: GTK'nın kendi sarması kartı ekran boyunca uzatıyor
def bol(n):
    return [y for x in d["metin"].split("\n") for y in (textwrap.wrap(x, n) or [""])]
uzun = len(bol(42)) > 8
m = Gtk.Label(label="\n".join(bol(60 if uzun else 42)[:20])); m.get_style_context().add_class("metin"); m.set_justify(Gtk.Justification.CENTER)
if uzun: m.get_style_context().add_class("uzun")
k.pack_start(u, False, False, 0); k.pack_start(m, False, False, 0); w.add(k); w.show_all()
GLib.timeout_add_seconds(int(d["sn"]), Gtk.main_quit); Gtk.main()
"""
def oturum():
    import pwd
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            uid = os.stat("/proc/" + pid).st_uid
            if uid < 1000 or uid == 65534:
                continue
            ort = dict(x.split("=", 1) for x in open("/proc/%s/environ" % pid, "rb").read().decode("utf-8", "replace").split("\0") if "=" in x)
            kul = pwd.getpwuid(uid)
        except (OSError, ValueError, KeyError):
            continue
        if ort.get("DISPLAY"):
            return kul.pw_name, ort["DISPLAY"], ort.get("XAUTHORITY") or os.path.join(kul.pw_dir, ".Xauthority")
    return None
def mesaj_goster(metin):
    d = KOK + "/run/tahta-ayar"
    os.makedirs(d, exist_ok=True)
    for ad, ic in (("mesaj.json", json.dumps({"metin": metin, "sn": 15}, ensure_ascii=False)), ("mesaj.py", MESAJ_PENCERE)):
        with open(d + "/" + ad, "w", encoding="utf-8") as f:
            f.write(ic)
        os.chmod(d + "/" + ad, 0o644)
    if KOK:
        return "tamam"
    o = oturum()
    if not o:
        return "oturum-yok"
    subprocess.run(["systemctl", "stop", "tahta-ayar-mesaj.service"], capture_output=True)   # öncekinin yerine geçer
    r = subprocess.run(["systemd-run", "--quiet", "--collect", "--unit=tahta-ayar-mesaj", "runuser", "-u", o[0], "--", "env",
                        "DISPLAY=" + o[1], "XAUTHORITY=" + o[2], "python3", d + "/mesaj.py", d + "/mesaj.json"], capture_output=True)
    time.sleep(1.5)
    acik = subprocess.run(["systemctl", "is-active", "--quiet", "tahta-ayar-mesaj.service"]).returncode == 0
    return "tamam" if r.returncode == 0 and acik else "hata"
# Panelden ekran karartma/uyandırma ve durum (2.19.0)
if istek:
    if istek == "durum":
        try:
            r = subprocess.run(["bash", KOK + e["W_KURULU"], "--durum"], capture_output=True, text=True, timeout=40)
            d = json.loads(r.stdout.strip().splitlines()[-1])
            d = {k: d.get(k) for k in ("surum", "kurulu_surum", "mod", "kurulum_yolu", "son_uygulama", "ayarlar", "ana_sayfa", "yer_imleri", "masaustu", "masaustu_simdi", "masaustu_modu")}
        except (OSError, subprocess.SubprocessError, ValueError, IndexError, AttributeError):
            d = None
        yanitla({"istek": "tamam" if d else "hata", "durum": d})
        sys.exit(0)
    if istek in ("saglik", "sogutma"):
        try:
            r = subprocess.run(["bash", KOK + e["W_KURULU"], "--saglik-rapor" if istek == "saglik" else "--sogutma-testi"], capture_output=True, text=True, timeout=60)
            d = json.loads(r.stdout.strip().splitlines()[-1])
        except (OSError, subprocess.SubprocessError, ValueError, IndexError):
            d = None
        yanitla({"istek": "tamam" if d else "hata", "durum": d})
        sys.exit(0)
    if abs(time.time() * 1000 - zaman) > 600000:
        sonuc = "saat"
    elif KOK:
        with open(KOK + "/ekran-giden", "a") as f:
            f.write(istek + "\n")
        sonuc = "tamam"
    else:
        o = oturum()
        try:
            sonuc = "oturum-yok" if not o else "tamam" if subprocess.run(["runuser", "-u", o[0], "--", "env", "DISPLAY=" + o[1], "XAUTHORITY=" + o[2],
                        "xset", "dpms", "force", "off" if istek == "karart" else "on"], capture_output=True, timeout=15).returncode == 0 else "hata"
        except (OSError, subprocess.SubprocessError):
            sonuc = "hata"
    print("[BİLGİ] Panelden ekran isteği (%s): %s." % (istek, sonuc))
    yanitla({"istek": sonuc})
    sys.exit(0)
if mesaj:
    sonuc = "saat" if abs(time.time() * 1000 - zaman) > 600000 else mesaj_goster(mesaj.strip())
    print("[BİLGİ] Panelden mesaj: %s." % sonuc)
    yanitla({"mesaj": sonuc})
    sys.exit(0)
if guc:
    # Yakalanıp saklanmış eski istek tahtayı sonradan kapatmasın: istek tahtanın saatine göre en çok 10 dakikalık olmalı.
    if abs(time.time() * 1000 - zaman) > 600000:
        sonuc = "saat"
    elif e["W_MESGUL"] == "1":
        sonuc = "mesgul"
    elif guc == "kilit-kur" and not depo_surum():
        sonuc = "depo-yok"
    elif KOK:
        with open(KOK + "/guc-giden", "a") as f:
            f.write(guc + "\n")
        sonuc = "tamam"
    else:
        # Birim adı tektir: geri sayım sürerken gelen ikinci istek başlatılamaz.
        r = subprocess.run(["systemd-run", "--quiet", "--collect", "--unit=tahta-ayar-guc", "/bin/bash", e["W_KURULU"], "--guc=" + guc], capture_output=True)
        suruyor = r.returncode != 0 and subprocess.run(["systemctl", "is-active", "--quiet", "tahta-ayar-guc.service"]).returncode == 0
        sonuc = "tamam" if r.returncode == 0 else "suruyor" if suruyor else "hata"
    print("[BİLGİ] Panelden %s isteği: %s." % (guc, sonuc))
    yanitla({"guc": sonuc})
    sys.exit(0)

sayi = 0
if macler and ag:
    yayin = str(ag.network.broadcast_address)
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
        if not KOK:
            s.bind((str(ag.ip), 0))
        for tur in range(3):
            if tur:
                time.sleep(0.3)
            for m in macler:
                p = b"\xff" * 6 + bytes.fromhex(m.replace(":", "")) * 16
                if KOK:
                    with open(KOK + "/wol-giden", "a") as f:
                        f.write(yayin + " " + p.hex() + "\n")
                else:
                    for port in (9, 7):
                        s.sendto(p, (yayin, port))
        sayi = len(macler)
        print("[OK] %d tahtaya uyandırma paketi gönderildi." % sayi)
    except OSError as x:
        print("[UYARI] Uyandırma paketi gönderilemedi: %s" % x)
# 2.18.0: panelde "uygulanıyor %45 / bitti" için işin durumu da döner (Firestore okuması gerekmez)
def ekran_karanlik():
    # Ekran güç tasarrufunda mı (panelden karartılmış ya da kendiliğinden)? Oturum yoksa None. (2.23.0)
    if KOK:
        return os.path.exists(KOK + "/ekran-karanlik")
    o = oturum()
    try:
        m = re.search(r"Monitor is (?:in )?(\w+)", subprocess.run(["runuser", "-u", o[0], "--", "env", "DISPLAY=" + o[1], "XAUTHORITY=" + o[2], "LC_ALL=C", "xset", "q"], capture_output=True, text=True, timeout=5).stdout) if o else None
    except (OSError, subprocess.SubprocessError):
        m = None
    return m.group(1) != "On" if m else None
def pardus_bekleyen():
    # Günlük sayım (2.25.0). 8 günden eski sayım bildirilmez.
    try:
        p = json.loads(oku(KOK + "/var/log/tahta-saglik/pardus.json") or "{}")
        return p["bekleyen"] if type(p["bekleyen"]) is int and time.time() - p["z"] < 8 * 86400 else None
    except (ValueError, KeyError, TypeError):
        return None
def son_bildirim():
    # "Tahta takıldı" düğmesine son dokunuş (2.26.0). 3 günden eskisi bildirilmez.
    try:
        p = json.loads(oku(KOK + "/var/log/tahta-saglik/bildirim.json") or "{}")
        return {a: p[a] for a in ("z", "cpu", "bellek")} if all(type(p[a]) is int for a in ("z", "cpu", "bellek")) and time.time() - p["z"] < 3 * 86400 else None
    except (ValueError, KeyError, TypeError):
        return None
def ani_zamanlar():
    # Son 7 günde düzgün kapanmadığı zamanlar (2.27.0)
    try:
        return [x for x in json.loads(oku(KOK + "/var/log/tahta-saglik/ani.json") or "{}")["l"] if type(x) is int and time.time() - x < 7 * 86400][-10:]
    except (ValueError, KeyError, TypeError):
        return []
def is_durumu():
    try:
        s = json.loads(oku(e["W_SON"]) or "{}")
    except ValueError:
        s = {}
    y = oku(e["W_YUZDE"])
    def sayi_mi(v):
        return v if type(v) is int else None
    return {"suruyor": e["W_MESGUL"] == "1", "karanlik": ekran_karanlik(), "pardus": pardus_bekleyen(), "takildi": son_bildirim(), "ani": ani_zamanlar(), "yuzde": int(y) if e["W_MESGUL"] == "1" and re.fullmatch(r"\d{1,3}", y) else None,
            "paket": sayi_mi(s.get("paket")), "tahtaPaket": sayi_mi(s.get("tahtaPaket"))}
yanitla({"is": is_durumu(), "mac": kart[1] if kart else None, "ip": str(ag) if ag else None, "wol": wol, "sayi": sayi, "depo": depo_surum()})
PY
}

# ---------- Zil dinleyici (2.7.0) ----------
# tahta-ayar-dinle.service çalıştırır. Yedek hatta (Piping Server) bu tahtanın kutusunu bekler:
# <zil kökü>tahta-ayar/<okul>--<tahta>. Panel paketi Firestore'a yazınca bu kutuya "cek" gönderir.
# Zil gelince /run işareti konur ve tahta-ayar-cek.service başlatılır. Zil yalnız tetikler: içerik
# yine imzalı Firestore paketinden okunur, sahte zil en çok fazladan bir okuma yaptırır.
# Bekleyen tek bir HTTPS isteğidir; işlemci ve kota yükü yoktur. Ağ yoksa artan aralıkla yeniden dener.
# ---------- Uzaktan ekran, kilitsiz tahtada (2.30.0) ----------
# Panel iki imzalı istek yollar: ilki tahtayı hazırlar ve kutu anahtarını alır, ikincisi oturum anahtarını bu kutuya kapatıp gönderir.
# Dinleyici isteği ayrı birimde işler (kendi 64 MB sınırına girmesin). Electron tahtada bekleyen kilit paketindendir; uzaktan ekran
# kodu o paketten, eskiyse siteden iner (sürüm ve özet imzalı istektedir). Üstteki başka kilit uygulamasına dokunulmaz.
if [ "$MOD" = "uzak-iste" ]; then
  if yonetilen_mi; then echo "[BİLGİ] Kilit kurulu: uzaktan ekran kilit uygulamasındadır."; exit 0; fi
  [ -f "$KOK$UZAK_AYAR" ] || exit 0
  U_AYAR="$KOK$UZAK_AYAR" U_DIZIN="$KOK$UZAK_EKRAN" U_DEPO="$KOK$KILIT_DEPO" U_KUTU="$KOK$UZAK_KUTU" U_RUN="$KOK/run/tahta-ayar" U_KOK="$KOK" U_KURULU="$KURULU_YOL" U_BEN="$0" U_KULLANICI="$KULLANICI" \
  U_GORULEN="$KOK$DURUM_DIZIN/uzak-gorulen.json" U_KAYIT="$KOK$KAYIT_DOSYA" U_ZIL="${TAHTA_TEST_ZIL:-$ZIL_KOK_VARSAYILAN}" U_ZARF="$(head -c 8192)" python3 - <<'PY'
import base64, json, os, re, subprocess, sys, tempfile, time
e = os.environ
KOK, D = e["U_KOK"], e["U_DIZIN"]
SURUM = re.compile(r"\d+\.\d+\.\d+")
def oku(y):
    try:
        with open(y, encoding="utf-8") as f:
            return f.read().strip()
    except OSError:
        return ""
def yaz(y, m, izin=0o600):
    os.makedirs(os.path.dirname(y), exist_ok=True)
    with open(os.open(y + ".yeni", os.O_WRONLY | os.O_CREAT | os.O_TRUNC, izin), "w", encoding="utf-8") as f:
        f.write(m)
    os.replace(y + ".yeni", y)
def surum_t(s):
    return tuple(int(x) for x in s.split("."))
def kanonik(v):
    if isinstance(v, list):
        return "[" + ",".join(kanonik(x) for x in v) + "]"
    if isinstance(v, dict):
        return "{" + ",".join(json.dumps(k, ensure_ascii=False) + ":" + kanonik(v[k]) for k in sorted(v)) + "}"
    return json.dumps(v, ensure_ascii=False)
def imza_dogru(govde, imza_b64, acik_b64):
    acik, imza = base64.b64decode(acik_b64), base64.b64decode(imza_b64)
    if len(acik) != 32 or len(imza) != 64:
        return False
    with tempfile.TemporaryDirectory() as d:
        pem, m, s = (os.path.join(d, x) for x in "ams")
        with open(pem, "w") as f:
            f.write("-----BEGIN PUBLIC KEY-----\n" + base64.b64encode(bytes.fromhex("302a300506032b6570032100") + acik).decode() + "\n-----END PUBLIC KEY-----\n")
        with open(m, "wb") as f:
            f.write(kanonik(govde).encode("utf-8"))
        with open(s, "wb") as f:
            f.write(imza)
        return subprocess.run(["openssl", "pkeyutl", "-verify", "-pubin", "-inkey", pem, "-rawin", "-in", m, "-sigfile", s], capture_output=True).returncode == 0
def red(s):
    print("[UYARI] Uzaktan ekran isteği reddedildi: " + s)
    sys.exit(1)
try:
    ayar = json.loads(oku(e["U_AYAR"]))
    zarf = json.loads(e["U_ZARF"])
    g = zarf["govde"]
    if not isinstance(g, dict) or not imza_dogru(g, zarf["imza"], ayar["anahtar"]):
        red("imza tutmadı")
    if g.get("t") != "betik-uzak" or g.get("okul") != ayar.get("okul") or g.get("tahta") != ayar.get("tahta"):
        red("bu tahta için değil")
    kip, p, kutu, yanit, zaman = g["kip"], g["paket"], g.get("kutu"), g["yanit"], g["zaman"]
    if kip not in ("ekran", "arka") or not isinstance(yanit, str) or not re.fullmatch(r"[0-9a-f]{32}", yanit) or type(zaman) is not int \
            or not (kutu is None or isinstance(kutu, dict)) or not SURUM.fullmatch(p["enAz"]) or not SURUM.fullmatch(p["surum"]) \
            or not re.fullmatch(r"[0-9a-f]{64}", p["sha256"]) or type(p["boyut"]) is not int or not 0 < p["boyut"] < 20000000 \
            or not re.fullmatch(r"https://[A-Za-z0-9.-]+/[A-Za-z0-9._/-]+" if not KOK else r"\S+", p["adres"]):
        red("bozuk istek")
except (ValueError, KeyError, TypeError, AttributeError):
    red("bozuk istek")
ZIL = ayar["zil"] if isinstance(ayar.get("zil"), str) and re.fullmatch(r"https://[A-Za-z0-9.-]+(:\d+)?/", ayar["zil"]) else e["U_ZIL"]
def yanitla(d):
    subprocess.run(["curl", "-sS", "-f", "--max-time", "10", "--data-binary", json.dumps(d), ZIL + "tahta-ayar-yanit/" + yanit], capture_output=True)
    print("[BİLGİ] Uzaktan ekran (%s): %s." % (kip, d["uzak"]))
    sys.exit(0)
# Tekrar oynatma: aynı istek bir kez, tahtanın saatine göre en çok 10 dakikalık
try:
    gorulen = [x for x in json.loads(oku(e["U_GORULEN"]) or "[]") if isinstance(x, list) and len(x) == 2]
except ValueError:
    gorulen = []
if any(x[0] == yanit for x in gorulen):
    red("eski istek")
if abs(time.time() * 1000 - zaman) > 600000:
    yanitla({"uzak": "saat"})
yaz(e["U_GORULEN"], json.dumps((gorulen + [[yanit, zaman]])[-200:]))

electron = e["U_DEPO"] + "/electron/electron"
if not os.path.isfile(electron):
    yanitla({"uzak": "depo-yok"})
def uygun(k):
    try:
        v = json.loads(oku(k + "/package.json"))["version"]
        return bool(SURUM.fullmatch(v)) and surum_t(v) >= surum_t(p["enAz"]) and os.path.isfile(k + "/uzak/betikli.mjs")
    except (ValueError, KeyError, TypeError):
        return False
kod = next((k for k in (D + "/kod", e["U_DEPO"] + "/kaynak") if uygun(k)), None)
arka = D + "/arka"
if not kod or (kip == "arka" and not os.path.exists(arka + "/tamam")):
    h = oku(D + "/hata") or ("arka-" + oku(arka + ".hata") if os.path.exists(arka + ".hata") else "")
    if h:   # hata bir kez bildirilir, sonraki istek baştan dener
        for y in (D + "/hata", arka + ".hata"):
            if os.path.exists(y):
                os.remove(y)
        yanitla({"uzak": h if re.fullmatch(r"[a-z-]{3,20}", h) else "hata"})
    os.makedirs(D, exist_ok=True)
    os.chmod(D, 0o755)
    if KOK:
        yaz(D + "/istek.json", json.dumps({**p, "kip": kip, "indir": not kod}))
        subprocess.run(["bash", e["U_BEN"], "--uzak-hazirla"], capture_output=True)
    elif subprocess.run(["systemctl", "is-active", "--quiet", "tahta-ayar-uzak-hazirla.service"]).returncode:
        yaz(D + "/istek.json", json.dumps({**p, "kip": kip, "indir": not kod}))
        subprocess.run(["systemd-run", "--quiet", "--collect", "--unit=tahta-ayar-uzak-hazirla", "--property=Nice=10", "--property=RuntimeMaxSec=600", "/bin/bash", e["U_KURULU"], "--uzak-hazirla"], capture_output=True)
    yanitla({"uzak": "hazirlaniyor"})

def node(*k, girdi=""):
    r = subprocess.run([electron, kod + "/uzak/betikli.mjs", *k], input=girdi, capture_output=True, text=True, timeout=30, env={"ELECTRON_RUN_AS_NODE": "1", "PATH": "/usr/bin:/bin"})
    return r.stdout.strip() if r.returncode == 0 else ""
os.makedirs(os.path.dirname(e["U_KUTU"]), exist_ok=True)
if kutu is None:
    acik = node("acik", e["U_KUTU"])
    yanitla({"uzak": "hazir", "acik": acik} if re.fullmatch(r"[A-Za-z0-9+/]{43}=", acik) else {"uzak": "hata"})
basla = node("coz", e["U_KUTU"], electron, *([arka + "/kok"] if kip == "arka" else []), girdi=json.dumps({"kip": kip, "kutu": kutu}))
if not basla:
    yanitla({"uzak": "anahtar"})   # tahtanın anahtarı değişmiş ya da kutu bozuk

# Açık oturumun sahibi ve ortamı. Birden çok oturum varsa ekranda olan (loginctl) öncedir.
ORTAM = ("DISPLAY", "XAUTHORITY", "DBUS_SESSION_BUS_ADDRESS", "XDG_RUNTIME_DIR", "XDG_DATA_DIRS", "XDG_CONFIG_DIRS", "XDG_CURRENT_DESKTOP", "XDG_SESSION_DESKTOP", "DESKTOP_SESSION", "LANG", "LC_ALL", "PATH")
def oturum():
    import pwd
    onde = ""
    try:
        s = subprocess.run(["loginctl", "show-seat", "seat0", "-p", "ActiveSession", "--value"], capture_output=True, text=True, timeout=5).stdout.strip()
        onde = subprocess.run(["loginctl", "show-session", s, "-p", "Name", "--value"], capture_output=True, text=True, timeout=5).stdout.strip() if s else ""
    except (OSError, subprocess.SubprocessError):
        pass
    l = []
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            uid = os.stat("/proc/" + pid).st_uid
            if uid < 1000 or uid == 65534:
                continue
            ort = dict(x.split("=", 1) for x in open("/proc/%s/environ" % pid, "rb").read().decode("utf-8", "replace").split("\0") if "=" in x)
            kul = pwd.getpwuid(uid)
        except (OSError, ValueError, KeyError):
            continue
        # Uzaktan ekranın kendi arka masaüstü oturum sayılmaz
        if re.fullmatch(r":\d+(\.\d+)?", ort.get("DISPLAY", "")) and "KILITPANO_UZAK" not in ort:
            l.append((kul.pw_name != onde, "DBUS_SESSION_BUS_ADDRESS" not in ort, int(pid), kul, ort))
    if not l:
        return None
    kul, ort = min(l, key=lambda x: x[:3])[3:]
    r = {a: ort[a] for a in ORTAM if ort.get(a) and "\n" not in ort[a]}
    r.setdefault("XAUTHORITY", os.path.join(kul.pw_dir, ".Xauthority")); r.setdefault("PATH", "/usr/local/bin:/usr/bin:/bin")
    return {"kullanici": kul.pw_name, "ortam": {**r, "HOME": kul.pw_dir, "USER": kul.pw_name, "LOGNAME": kul.pw_name, "SHELL": kul.pw_shell or "/bin/bash"}}
# Arka masaüstü açık oturum istemez (2.30.1): tahta giriş ekranındayken öğretmen hesabıyla açılır, giriş ekranı değişmez.
def oturumsuz():
    import pwd
    try:
        kul = pwd.getpwnam(e["U_KULLANICI"])
    except KeyError:
        return None
    dil = re.search(r'^LANG="?([A-Za-z0-9_.@-]+)', oku("/etc/default/locale"), re.M)
    return {"kullanici": kul.pw_name, "ortam": {"PATH": "/usr/local/bin:/usr/bin:/bin", "LANG": dil.group(1) if dil else "C.UTF-8", "XDG_CURRENT_DESKTOP": "X-Cinnamon",
            "HOME": kul.pw_dir, "USER": kul.pw_name, "LOGNAME": kul.pw_name, "SHELL": kul.pw_shell or "/bin/bash"}}
o = oturum() or (oturumsuz() if kip == "arka" else None)
if not o:
    yanitla({"uzak": "oturum-yok"})
yaz(e["U_RUN"] + "/uzak-oturum.json", json.dumps({**o, "betik": kod + "/uzak/uzak.py", "basla": basla}))
if KOK:
    yanitla({"uzak": "tamam"})
try:   # Electron'un kum havuzu (kilit kurulumundaki ayar)
    os.chown(e["U_DEPO"] + "/electron/chrome-sandbox", 0, 0); os.chmod(e["U_DEPO"] + "/electron/chrome-sandbox", 0o4755)
except OSError:
    pass
subprocess.run(["systemctl", "stop", "tahta-ayar-uzak.service"], capture_output=True)   # aynı anda tek oturum: yenisi eskisini kapatır
r = subprocess.run(["systemd-run", "--quiet", "--collect", "--unit=tahta-ayar-uzak", "--property=KillMode=mixed", "--property=TimeoutStopSec=8", "--property=RuntimeMaxSec=3700",
                    "/bin/bash", e["U_KURULU"], "--uzak-oturum"], capture_output=True)
if r.returncode == 0:
    try:
        with open(e["U_KAYIT"], "a", encoding="utf-8") as f:
            f.write(time.strftime("%d.%m.%Y %H:%M:%S ") + "[BİLGİ] Panelden uzaktan ekran: " + ("arka masaüstü" if kip == "arka" else "gerçek ekran") + "\n")
    except OSError:
        pass
yanitla({"uzak": "tamam" if r.returncode == 0 else "hata"})
PY
  exit $?
fi
# Oturumu yürüten birim: uzak.py'yi oturumun kullanıcısıyla çalıştırır, anahtarı yalnız stdin'den verir. Durdurulunca uzak.py temizlenip çıkar.
if [ "$MOD" = "uzak-oturum" ]; then
  exec python3 - "$KOK/run/tahta-ayar/uzak-oturum.json" <<'PY'
import json, os, signal, subprocess, sys
with open(sys.argv[1], encoding="utf-8") as f:
    o = json.load(f)
os.remove(sys.argv[1])
p = subprocess.Popen(["runuser", "-u", o["kullanici"], "--", "/usr/bin/env", "-i", *(a + "=" + d for a, d in o["ortam"].items()), "/usr/bin/python3", o["betik"]],
                     stdin=subprocess.PIPE, text=True, cwd="/", start_new_session=True)
def dur(*_):
    try:
        p.stdin.write('{"t":"kapan","neden":"yeni"}\n')
        p.stdin.close()
    except (OSError, ValueError):
        pass
signal.signal(signal.SIGTERM, dur)
p.stdin.write(o["basla"] + "\n")
p.stdin.flush()
sys.exit(p.wait())
PY
fi
if [ "$MOD" = "uzak-hazirla" ]; then
  H="$KOK$UZAK_EKRAN"; IFS=$'\t' read -r h_indir h_kip h_adres h_sha h_boyut < <(python3 -c 'import json,sys
p=json.load(open(sys.argv[1])); print("\t".join(str(p[k]) for k in ("indir","kip","adres","sha256","boyut")))' "$H/istek.json" 2>/dev/null)
  rm -f "$H/hata"
  if [ "$h_indir" = "True" ]; then
    rm -rf "$H/kod.yeni" "$H/paket"; mkdir -p "$H/kod.yeni"
    curl -fsSL --max-time 180 --max-filesize "$h_boyut" -o "$H/paket" "$h_adres" || { rm -rf "$H/paket" "$H/kod.yeni"; echo internet > "$H/hata"; exit 1; }
    [ "$(sha256sum "$H/paket" | cut -d' ' -f1)" = "$h_sha" ] && tar -xzf "$H/paket" --no-same-owner -C "$H/kod.yeni" \
      || { rm -rf "$H/paket" "$H/kod.yeni"; echo paket > "$H/hata"; exit 1; }
    chmod -R go-w,a+rX "$H/kod.yeni"; rm -rf "$H/kod" "$H/paket"; mv "$H/kod.yeni" "$H/kod"
  fi
  if [ "$h_kip" = "arka" ]; then
    A="$H/kod"; [ -f "$A/uzak/betikli.mjs" ] || A="$KOK$KILIT_DEPO/kaynak"
    bash "$A/uzak/arka-hazirla.sh" "$H/arka"
  fi
  exit 0
fi

if [ "$MOD" = "dinle" ]; then
  if yonetilen_mi; then echo "[BİLGİ] Kilit kurulu: zil dinlenmez."; exit 0; fi
  [ -f "$KOK$UZAK_AYAR" ] || { echo "[BİLGİ] Uzaktan yönetim kurulu değil."; exit 0; }
  ZIL_ADRES="$(Z_VARSAYILAN="${TAHTA_TEST_ZIL:-$ZIL_KOK_VARSAYILAN}" python3 - "$KOK$UZAK_AYAR" <<'PY'
import json, os, re, sys
try:
    u = json.load(open(sys.argv[1], encoding="utf-8"))
except (OSError, ValueError):
    sys.exit(1)
okul, tahta = u.get("okul"), u.get("tahta")
if not (isinstance(okul, str) and re.fullmatch(r"[a-z0-9-]{1,45}", okul) and isinstance(tahta, str) and re.fullmatch(r"[a-z0-9-]{3,60}", tahta)):
    sys.exit(1)
kok = u.get("zil") if isinstance(u.get("zil"), str) and re.fullmatch(r"https://[A-Za-z0-9.-]+(:\d+)?/", u.get("zil") or "") else os.environ["Z_VARSAYILAN"]
print(kok + "tahta-ayar/" + okul + "--" + tahta)
PY
)" || { echo "[HATA] uzak.json bozuk."; exit 1; }
  echo "[BİLGİ] Zil dinleniyor: $ZIL_ADRES"
  bekle=5; tur=0; wol_kalan=10
  while :; do
    if yonetilen_mi || [ ! -f "$KOK$UZAK_AYAR" ]; then exit 0; fi
    # Açılışta ağ henüz gelmemiş olabilir: uzaktan başlatma ayarı yazılana dek ilk 10 turda denenir (2.9.0).
    if [ "$wol_kalan" -gt 0 ]; then uzak_wol >/dev/null 2>&1 && wol_kalan=0 || wol_kalan=$((wol_kalan - 1)); fi
    cevap="$(curl -sS -f --max-time "${TAHTA_TEST_ZIL_SURE:-50}" "$ZIL_ADRES" 2>/dev/null)"; k=$?
    if [ $k -eq 0 ]; then
      bekle=5
      case "$cevap" in
        cek*)
          mkdir -p "$(dirname "$KOK$ZIL_ISARET")"; : > "$KOK$ZIL_ISARET"
          if [ -n "$KOK" ]; then bash "$0" --cek
          else systemctl start --no-block tahta-ayar-cek.service >/dev/null 2>&1; fi
          echo "[BİLGİ] Zil geldi, paket okunuyor." ;;
        "wol "*) uzak_wol "${cevap#wol }" ;;
        "guc "*) uzak_wol "${cevap#guc }" ;;
        "mesaj "*) uzak_wol "${cevap#mesaj }" ;;
        "uzak "*)
          if [ -n "$KOK" ]; then printf '%s' "${cevap#uzak }" | bash "$0" --uzak-iste
          else printf '%s' "${cevap#uzak }" | systemd-run --quiet --collect --pipe /bin/bash "$KURULU_YOL" --uzak-iste & fi ;;
        "istek "*)
          # Uzun ölçümler arkada yürür: o sırada gelen zil ve yoklama kaçmasın (2.24.1)
          case "$KOK$cevap" in "istek "*'"is":"saglik"'*|"istek "*'"is":"sogutma"'*) uzak_wol "${cevap#istek }" & ;; *) uzak_wol "${cevap#istek }" ;; esac ;;
      esac
      sleep 1
    elif [ $k -eq 28 ]; then
      bekle=5   # 50 sn sessizlik olağandır: bağlantı sağlam (2.9.2; önce sıfırlanmıyordu, tahta 2 dk'ya kadar sağır kalıyordu)
    else
      sleep "$bekle"; bekle=$((bekle * 2)); [ $bekle -gt 30 ] && bekle=30
    fi
    if [ -n "${TAHTA_TEST_DINLE_TUR:-}" ]; then tur=$((tur + 1)); [ $tur -ge "$TAHTA_TEST_DINLE_TUR" ] && exit 0; fi
  done
fi

# Servisleri bu sürüme göre düzelt (2.7.0; --cek betiği yenileyince çağırır)
if [ "$MOD" = "servis-esitle" ]; then
  duzen_tazele
  cek_servis_esitle
  parola_politikasi_ekle
  exit 0
fi

# ---------- Çıktı yakalama ----------
# Kur/sıfırla çıktısı geçici dosyada toplanır: sonunda özet (son-uygulama.json) çıkarılır.
# Panel yolunda (JSON) ekrana yalnız tek satır JSON yazılır, ayrıntı kayıt dosyasına gider.
KAYIT_ISTENDI=0
if { [ "$MOD" != "kur" ]; } || adim kayit; then KAYIT_ISTENDI=1; fi
CIKTI_GUNLUK=""
TEE_PID=""
case "$MOD" in kur|sifirla|fabrika|yer-imleri|esitle|duzen-al|oto-giris|gecersiz) CIKTI_GUNLUK="$(mktemp /tmp/tahta-ayar-cikti.XXXXXX)" ;; esac
if [ "$KAYIT_ISTENDI" -eq 1 ]; then
  { echo; echo "===== $(date '+%d.%m.%Y %H:%M:%S') | sürüm $SURUM | $MOD | adımlar: $ADIMLAR | tahta: $(hostname) ====="; } >> "$KAYIT_DOSYA" 2>/dev/null
fi
BASLANGIC="$(date +%s)"

# Özeti çıkarır: son-uygulama.json yazılır, panel yolunda JSON stdout'a basılır
cikti_bitir() {
  local kod="$1"
  trap - EXIT
  exec 1>&4 2>&5
  [ -n "$TEE_PID" ] && wait "$TEE_PID" 2>/dev/null
  if [ "$JSON" -eq 1 ] && [ "$KAYIT_ISTENDI" -eq 1 ]; then
    cat "$CIKTI_GUNLUK" >> "$KAYIT_DOSYA" 2>/dev/null
  fi
  local ozet
  [ "$SISTEM_GUNCELLE" -eq 1 ] && rm -f "$KOK$SAGLIK_KAYIT/pardus.json"   # sayım bir saat içinde yenilenir
  ozet="$(O_KOD="$kod" O_MOD="$MOD" O_SISTEM="$SISTEM_GUNCELLE" O_PAKET="$GUNCELLENEN" O_SURUM="$SURUM" O_ADIMLAR="$ADIMLAR" O_BAS="$BASLANGIC" \
    O_UYARI="$PANEL_UYARI" python3 - "$CIKTI_GUNLUK" <<'PY'
import json, os, re, sys, time
e = os.environ
try:
    with open(sys.argv[1], encoding="utf-8", errors="replace") as f:
        satirlar = [s.rstrip("\r\n") for s in f]
except OSError:
    satirlar = []
def al(on):
    return [s[len(on):].strip() for s in satirlar if s.startswith(on)]
hatalar, uyarilar, tamam = al("[HATA]"), al("[UYARI]"), al("[OK]")
# Kabuk hataları da (ör. "satır 12: komut bulunamadı") hata sayılır
hatalar += [s.strip() for s in satirlar if re.search(r": (line|satır) [0-9]+: ", s)]
if e.get("O_UYARI"):
    uyarilar.insert(0, e["O_UYARI"])
kod = int(e["O_KOD"])
sonuc = "hata" if kod != 0 or hatalar else ("uyari" if uyarilar else "tamam")
islem = {"kur": "uygula", "sifirla": "sifirla-betik", "fabrika": "sifirla-fabrika", "duzen-al": "masaustu"}.get(e["O_MOD"], e["O_MOD"])
ek = {}
if e.get("O_SISTEM") == "1":
    islem = "sistem-guncelle"
    ek = {"paket_sayisi": int(e.get("O_PAKET") or 0), "yeniden_baslat": os.path.exists("/var/run/reboot-required")}
print(json.dumps({
    "islem": islem,
    "sonuc": sonuc,
    "kod": kod if kod != 0 else (1 if hatalar else 0),
    "surum": e["O_SURUM"],
    "adimlar": [a for a in e["O_ADIMLAR"].split() if a not in ("kayit",)] if e["O_MOD"] in ("kur", "yer-imleri") else [],
    "yapilan": tamam[-40:],
    "uyarilar": uyarilar[-20:],
    "hatalar": hatalar[-20:],
    "zaman": time.strftime("%Y-%m-%dT%H:%M:%S%z"),
    "sure_sn": int(time.time()) - int(e["O_BAS"]),
    **ek,
}, ensure_ascii=False))
PY
)"
  rm -f "$CIKTI_GUNLUK"
  if [ -n "$ozet" ] && [ "$MOD" != "gecersiz" ]; then
    mkdir -p "$KOK$DURUM_DIZIN" 2>/dev/null
    printf '%s\n' "$ozet" > "$KOK$SON_UYGULAMA.yeni" 2>/dev/null && mv -f "$KOK$SON_UYGULAMA.yeni" "$KOK$SON_UYGULAMA"
  fi
  if [ "$JSON" -eq 1 ]; then
    if [ -n "$ozet" ]; then printf '%s\n' "$ozet"; else printf '{"sonuc":"hata","hatalar":["Özet çıkarılamadı."]}\n'; fi
    case "$ozet" in *'"sonuc": "hata"'*|"") exit 1 ;; esac
    exit 0
  fi
  exit "$kod"
}

if [ -n "$CIKTI_GUNLUK" ]; then
  exec 4>&1 5>&2
  if [ "$JSON" -eq 1 ]; then
    exec >"$CIKTI_GUNLUK" 2>&1
  elif [ "$KAYIT_ISTENDI" -eq 1 ]; then
    exec > >(tee -a "$KAYIT_DOSYA" "$CIKTI_GUNLUK") 2>&1
    TEE_PID=$!
  else
    exec > >(tee -a "$CIKTI_GUNLUK") 2>&1
    TEE_PID=$!
  fi
  trap 'cikti_bitir $?' EXIT
elif [ "$KAYIT_ISTENDI" -eq 1 ]; then
  exec > >(tee -a "$KAYIT_DOSYA") 2>&1
fi

# Tek başına modda otomatik oturum açma. ETAP 23 LightDM kullanıyor, GDM yalnız yedek.
oto_giris_yaz() {
  if ! getent passwd "$KULLANICI" >/dev/null; then
    # Var olmayan kullanıcıya otomatik giriş açılırsa giriş ekranı bozulabilir
    echo "[UYARI] $KULLANICI kullanıcısı yok, otomatik giriş ayarlanmadı."
  elif [ -d "$KOK/etc/lightdm" ] || command -v lightdm >/dev/null 2>&1; then
    mkdir -p "$(dirname "$KOK$LIGHTDM_CONF")"
    cat > "$KOK$LIGHTDM_CONF" <<EOF
[Seat:*]
autologin-user=${KULLANICI}
autologin-user-timeout=0
EOF
    # Ana lightdm.conf, conf.d dosyalarından sonra okunur ve onları ezer.
    # İçinde etkin bir autologin-user satırı varsa yorum satırına çevrilir (yedekli).
    if [ -f "$KOK$LIGHTDM_ANA" ] && grep -qE '^\s*autologin-user(-timeout)?\s*=' "$KOK$LIGHTDM_ANA"; then
      yedekle "$KOK$LIGHTDM_ANA"
      sed -i -E 's/^(\s*autologin-user(-timeout)?\s*=)/#\1/' "$KOK$LIGHTDM_ANA"
      echo "[OK] $LIGHTDM_ANA içindeki eski autologin satırları kapatıldı."
    fi
    # Bazı dağıtımlarda otomatik giriş için kullanıcı 'autologin' grubunda olmalı
    if [ -z "$KOK" ] && getent group autologin >/dev/null; then
      usermod -aG autologin "$KULLANICI" 2>/dev/null
    fi
    mkdir -p "$KOK$DURUM_DIZIN" && : > "$KOK$OTO_GIRIS_ISARET"
    echo "[OK] LightDM otomatik giriş: $KULLANICI"
  elif [ -f "$KOK$GDM_CONF" ] || command -v gdm3 >/dev/null 2>&1; then
    yedekle "$KOK$GDM_CONF"
    [ -f "$KOK$GDM_CONF" ] || printf '[daemon]\n' > "$KOK$GDM_CONF"
    sed -i '/^#\?\s*AutomaticLoginEnable\s*=/d;/^#\?\s*AutomaticLogin\s*=/d' "$KOK$GDM_CONF"
    grep -q '^\[daemon\]' "$KOK$GDM_CONF" || printf '[daemon]\n' >> "$KOK$GDM_CONF"
    sed -i "/^\[daemon\]/a AutomaticLoginEnable=true\nAutomaticLogin=${KULLANICI}" "$KOK$GDM_CONF"
    mkdir -p "$KOK$DURUM_DIZIN" && : > "$KOK$OTO_GIRIS_ISARET"
    echo "[OK] GDM otomatik giriş: $KULLANICI"
  else
    echo "[UYARI] GDM3 ya da LightDM bulunamadı, otomatik giriş ayarlanmadı."
  fi
}

# 2.15.0: yalnız otomatik oturum açmayı kapatır. İşaret de silinir, yoksa --esitle geri açar.
oto_giris_kapat() {
  rm -f "$KOK$LIGHTDM_CONF" "$KOK$OTO_GIRIS_ISARET"
  if [ -f "$KOK$LIGHTDM_ANA" ] && grep -qE '^\s*autologin-user(-timeout)?\s*=' "$KOK$LIGHTDM_ANA"; then
    yedekle "$KOK$LIGHTDM_ANA"
    sed -i -E 's/^(\s*autologin-user(-timeout)?\s*=)/#\1/' "$KOK$LIGHTDM_ANA"
  fi
  if [ -f "$KOK$GDM_CONF" ] && grep -qE '^\s*AutomaticLogin(Enable)?\s*=' "$KOK$GDM_CONF"; then
    yedekle "$KOK$GDM_CONF"
    sed -i -E '/^\s*AutomaticLogin(Enable)?\s*=/d' "$KOK$GDM_CONF"
  fi
  local kalan
  kalan="$(grep -lsE '^\s*autologin-user\s*=\s*[^[:space:]]' "$KOK"/usr/share/lightdm/lightdm.conf.d/*.conf "$KOK"/etc/lightdm/lightdm.conf.d/*.conf | tr '\n' ' ')"
  [ -n "$kalan" ] && echo "[UYARI] Otomatik girişi başka bir dosya da açıyor, ona dokunulmadı: $kalan"
  echo "[OK] Otomatik giriş kapatıldı. Tahta yeniden başlayınca giriş ekranı gelir."
}

if [ "$MOD" = "gecersiz" ]; then
  echo "[HATA] Geçersiz seçenek. --sifirla=betik|fabrika|secili:chrome,firefox,varsayilan,duzen, --esitle=panel|usb, --duzen=kaydet|kaydet-cubuk|sil ya da --oto-giris=ac|kapat olmalı."
  exit 1
fi
if [ -n "$YER_IMI_HATA" ]; then
  echo "[HATA] Yer imleri: $YER_IMI_HATA"
  exit 1
fi

# ---------- Eski kurulum kalıntıları (2.2.0) ----------
# Yönetilen modda otomatik giriş kilidin 99-tahta-kilit.conf dosyasında: betiğin 50-... silinir.
# Güncelleme zamanlayıcısı ve açılış servisi iki modda da kaldırıldı (panel ya da USB).
eski_kurulum_tasi() {
  local degisti=0
  if yonetilen_mi && [ -f "$KOK$LIGHTDM_CONF" ]; then
    rm -f "$KOK$LIGHTDM_CONF" && echo "[OK] Kilit kurulu: betiğin otomatik giriş dosyası silindi ($LIGHTDM_CONF)."
  fi
  if [ -f "$KOK$GUNCELLE_ZAMAN" ] || [ -f "$KOK$GUNCELLE_SERVIS" ] || [ -f "$KOK$UYGULA_SERVIS" ]; then
    if [ -z "$KOK" ]; then
      systemctl disable --now tahta-ayar-guncelle.timer >/dev/null 2>&1
      systemctl disable tahta-ayar-uygula.service >/dev/null 2>&1
    fi
    rm -f "$KOK$GUNCELLE_ZAMAN" "$KOK$GUNCELLE_SERVIS" "$KOK$UYGULA_SERVIS" "$KOK$BEKLEYEN_AYAR"
    degisti=1
    echo "[OK] Güncelleme zamanlayıcısı ve açılış servisi kaldırıldı (güncelleme panelden gelir)."
  fi
  [ "$degisti" -eq 1 ] && [ -z "$KOK" ] && systemctl daemon-reload >/dev/null 2>&1
  return 0
}


# Değiştirmeden önce dosyayı yedekle. Dosya yoksa "biz oluşturduk" işareti bırak.
yedekle() {
  local f="$1"
  [ -e "$f.tahta-yedek" ] || [ -e "$f.tahta-yok" ] && return 0
  if [ -f "$f" ]; then
    cp -p "$f" "$f.tahta-yedek"
  else
    mkdir -p "$(dirname "$f")"
    touch "$f.tahta-yok"
  fi
}

# Yedeği geri koy. Dosyayı biz oluşturduysak sil. Betik hiç dokunmadıysa ellemez.
geri_yukle() {
  local f="$1"
  if [ -f "$f.tahta-yedek" ]; then
    mv -f "$f.tahta-yedek" "$f"
    echo "[OK] Geri yüklendi: $f"
  elif [ -e "$f.tahta-yok" ]; then
    rm -f "$f" "$f.tahta-yok"
    echo "[OK] Silindi: $f"
  fi
}

# ================= KENDİNİ GÜNCELLEME =================
# $1 sürümü $2'den yeni mi (1.10 > 1.9)
surum_yeni_mi() {
  python3 - "$1" "$2" <<'PY' 2>/dev/null
import sys
t = lambda v: tuple(int(x) for x in v.strip().split("."))
sys.exit(0 if t(sys.argv[1]) > t(sys.argv[2]) else 1)
PY
}

# $1 göreli yol (ör. surum.json), $2 hedef dosya. Adresler sırayla denenir.
indir() {
  local a
  for a in $GUNCELLEME_ADRESLERI; do
    if command -v curl >/dev/null 2>&1; then
      curl -fsSL --max-time 30 -o "$2" "$a/$1" 2>/dev/null && return 0
    elif command -v wget >/dev/null 2>&1; then
      wget -q -T 30 -O "$2" "$a/$1" 2>/dev/null && return 0
    else
      python3 - "$a/$1" "$2" <<'PY' 2>/dev/null && return 0
import sys, urllib.request
with urllib.request.urlopen(sys.argv[1], timeout=30) as r, open(sys.argv[2], "wb") as f:
    f.write(r.read())
PY
    fi
  done
  return 1
}

# $1 dosyası $2 imzasıyla doğrulanıyor mu (ed25519, açık anahtar bu betikte)
imza_dogrula() {
  if [ -z "$ACIK_ANAHTAR" ]; then
    echo "[HATA] Bu betikte imza anahtarı yok, güncelleme kurulamaz."
    return 1
  fi
  command -v openssl >/dev/null 2>&1 || { echo "[HATA] openssl bulunamadı."; return 1; }
  local pem sonuc
  pem="$(mktemp)"
  printf '%s\n' "$ACIK_ANAHTAR" > "$pem"
  openssl pkeyutl -verify -pubin -inkey "$pem" -rawin -in "$1" -sigfile "$2" >/dev/null 2>&1
  sonuc=$?
  rm -f "$pem"
  return $sonuc
}

# JSON dosyasından bir alan okur. Liste boşlukla birleşir, true "evet" olur.
json_al() {
  python3 - "$1" "$2" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as f:
    v = json.load(f).get(sys.argv[2], "")
if isinstance(v, bool):
    v = "evet" if v else ""
elif isinstance(v, list):
    v = " ".join(str(x) for x in v)
print(v)
PY
}

# Kabuk için tek tırnaklı metin
tirnak() {
  printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"
}

# Geçerli listelerden LISTELER bölümünün içeriği
liste_blogu() {
  printf '%s\n%s\n%s\n\n%s\n%s' \
    "ANASAYFA_VARSAYILAN=$(tirnak "$ANASAYFA")" \
    "# Yer imi çubuğuna eklenecek siteler (Ad|Adres)" \
    "YER_IMLERI=$(tirnak "$YER_IMLERI")" \
    "# Masaüstü \"$KLASOR_ADI\" içindeki branş klasörleri" \
    "BRANSLAR=$(tirnak "$BRANSLAR")"
}

if [ "$MOD" = "duzen" ] || [ "$MOD" = "duzen-al" ]; then
  echo "== Tahta Ayar $SURUM · masaüstü düzeni =="
  if [ "$DUZEN_ISLEM" = "sil" ]; then duzen_kaldir; exit 0; fi
  D_UID="$(id -u "$KULLANICI" 2>/dev/null)" || { echo "[HATA] $KULLANICI kullanıcısı yok."; exit 1; }
  D_EV="$(getent passwd "$KULLANICI" | cut -d: -f6)"
  duzen_arac_yaz
  # Düzeni ogretmen okur, root yalnız sonucu yazar. Simge yerleri D-Bus oturumu olmadan okunamaz.
  D_ORTAM=(env -i "HOME=$D_EV" "USER=$KULLANICI" "LOGNAME=$KULLANICI" "PATH=/usr/local/bin:/usr/bin:/bin" "LANG=${LANG:-C.UTF-8}")
  if [ -S "/run/user/$D_UID/bus" ]; then
    D_ORTAM+=("XDG_RUNTIME_DIR=/run/user/$D_UID" "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$D_UID/bus")
  else
    # gvfsd-fuse geride kalıp çıktıyı açık tutar, pencere bitişi göremezdi
    D_ORTAM+=("GVFS_DISABLE_FUSE=1" dbus-run-session --)
  fi
  D_EK=""; [ "$DUZEN_ISLEM" = "kaydet-cubuk" ] && D_EK="--cubuk"
  mkdir -p "$KOK$DURUM_DIZIN"
  # Panelden gelen düzen (2.13.0) yalnız ad ve yer taşır; kısayolun kendisi bu tahtadan alınır, dışarıdan dosya gelmez.
  D_GIRDI=/dev/null; D_IS=(oku $D_EK)
  if [ "$MOD" = "duzen-al" ]; then
    D_GIRDI="$DUZEN_GELEN"; D_IS=(kur "$KOK$DUZEN_DOSYA")
    [ -f "$D_GIRDI" ] || { [ -f "$KOK$DUZEN_DOSYA" ] || duzen_kaldir >/dev/null; echo "[HATA] Gelen düzen dosyası okunamadı."; exit 1; }
  fi
  if ! (cd / && timeout 30 runuser -u "$KULLANICI" -- "${D_ORTAM[@]}" "$KOK$DUZEN_ARAC" "${D_IS[@]}") < "$D_GIRDI" > "$KOK$DUZEN_DOSYA.yeni" 2> "$KOK$DUZEN_DOSYA.hata"; then
    D_NEDEN="$(grep -vE 'dbus-daemon|^$|connection to the bus' "$KOK$DUZEN_DOSYA.hata" | tail -1 | cut -c1-200)"
    rm -f "$KOK$DUZEN_DOSYA.yeni" "$KOK$DUZEN_DOSYA.hata"
    [ -f "$KOK$DUZEN_DOSYA" ] || duzen_kaldir >/dev/null
    echo "[HATA] Masaüstü düzeni alınamadı${D_NEDEN:+: $D_NEDEN}"; exit 1
  fi
  rm -f "$KOK$DUZEN_DOSYA.hata"
  D_SAYI="$(python3 -c 'import json,sys
d=json.load(open(sys.argv[1],encoding="utf-8"))
print(sum(1 for s in list(d["simgeler"].values())+list(d["sabit"].values()) if s.get("yer")))' "$KOK$DUZEN_DOSYA.yeni" 2>/dev/null)"
  if [ "${D_SAYI:-0}" -eq 0 ]; then
    rm -f "$KOK$DUZEN_DOSYA.yeni"
    [ -f "$KOK$DUZEN_DOSYA" ] || duzen_kaldir >/dev/null
    echo "[HATA] Kayıtlı simge yeri bulunamadı. $KULLANICI masaüstünde bir simgeyi taşıyıp yeniden dene."; exit 1
  fi
  python3 -c 'import json,sys
for u in json.load(open(sys.argv[1],encoding="utf-8")).get("uyari") or []: print("[UYARI] " + u)' "$KOK$DUZEN_DOSYA.yeni"
  chmod 644 "$KOK$DUZEN_DOSYA.yeni" && mv -f "$KOK$DUZEN_DOSYA.yeni" "$KOK$DUZEN_DOSYA"
  echo "[OK] Masaüstü düzeni kaydedildi: $D_SAYI simge$([ -n "$D_EK" ] && echo " ve görev çubuğu"). Her oturum açılışında geri yüklenir."
  exit 0
fi

# Otomatik oturum açmayı aç / kapat (2.15.0)
if [ "$MOD" = "oto-giris" ]; then
  echo "== Tahta Ayar $SURUM · otomatik giriş =="
  if yonetilen_mi; then echo "[HATA] Kilit kurulu: otomatik girişi kilit yönetir, değiştirilmedi."; exit 1; fi
  if [ "$OTO_GIRIS_ISLEM" = "kapat" ]; then
    oto_giris_kapat
  else
    oto_giris_yaz
    [ -f "$KOK$OTO_GIRIS_ISARET" ] || { echo "[HATA] Otomatik giriş açılamadı."; exit 1; }
  fi
  exit 0
fi

# Mod eşitleme: kilit kurulunca/kaldırılınca kilit çağırır, kurulum yolunu da kaydeder
if [ "$MOD" = "esitle" ]; then
  duzen_tazele
  eski_kurulum_tasi
  cek_servis_esitle
  parola_politikasi_ekle
  if [ -n "$KURULUM_YOLU" ]; then
    mkdir -p "$KOK$DURUM_DIZIN" && printf '%s\n' "$KURULUM_YOLU" > "$KOK$KURULUM_YOLU_DOSYA"
    echo "[OK] Kurulum yolu: $KURULUM_YOLU"
  fi
  if yonetilen_mi; then
    echo "[BİLGİ] Mod: yönetilen. Otomatik giriş kilitte."
  elif [ -f "$KOK$OTO_GIRIS_ISARET" ] && [ ! -f "$KOK$LIGHTDM_CONF" ] && [ ! -f "$KOK$KILIT_LIGHTDM" ]; then
    echo "[BİLGİ] Mod: tek başına. Betiğin otomatik girişi geri açılıyor."
    [ -z "$KOK" ] && oto_giris_yaz
  else
    echo "[BİLGİ] Mod: tek başına."
  fi
  exit 0
fi

if [ "$MOD" = "guncelle" ]; then
  echo "== Tahta Ayar $SURUM · güncelleme denetimi =="
  # Tahtaya kurulu araç varsa o güncellenir, yoksa çalışan dosyanın kendisi
  HEDEF="$KURULU_YOL"
  [ -f "$HEDEF" ] || HEDEF="${ASIL_YOL:-$(readlink -f "$0")}"
  MEVCUT="$(bash "$HEDEF" --saglik 2>/dev/null | tail -1)"
  [ -n "$MEVCUT" ] || MEVCUT="0"
  KANAL="$(cat "$AYAR_DIZIN/kanal" 2>/dev/null || true)"
  [ "$KANAL" = "deneme" ] || KANAL="kararli"
  JSON="surum.json"
  [ "$KANAL" = "deneme" ] && JSON="deneme.json"

  T="$(mktemp -d)"
  trap 'rm -rf "$T"' EXIT
  if ! indir "$JSON" "$T/s.json" || ! indir "$JSON.sig" "$T/s.json.sig"; then
    echo "[UYARI] Sürüm bilgisi alınamadı (internet yok ya da adres engelli)."
    exit 3
  fi
  if ! imza_dogrula "$T/s.json" "$T/s.json.sig"; then
    echo "[HATA] Sürüm dosyasının imzası geçersiz. Güncelleme yapılmadı."
    exit 1
  fi
  YENI="$(json_al "$T/s.json" surum)"
  DOSYA="$(json_al "$T/s.json" dosya)"
  OTOMATIK="$(json_al "$T/s.json" otomatik)"
  DURDUR="$(json_al "$T/s.json" durdur)"
  NOTU="$(json_al "$T/s.json" not)"
  echo "[BİLGİ] Kanal: $KANAL | kurulu: $MEVCUT | yayında: $YENI"

  if [ -n "$DURDUR" ]; then
    echo "[BİLGİ] Güncellemeler yayıncı tarafından durduruldu."
    exit 0
  fi
  if ! surum_yeni_mi "$YENI" "$MEVCUT"; then
    echo "[OK] Araç güncel."
    exit 0
  fi
  # Elle geri alınan sürüm otomatik olarak yeniden kurulmaz
  if [ "$OTO" -eq 1 ] && [ "$(cat "$ATLANAN_SURUM" 2>/dev/null)" = "$YENI" ]; then
    echo "[BİLGİ] $YENI daha önce geri alındı, otomatik kurulmuyor."
    exit 0
  fi
  case "$DOSYA" in
    surumler/tahta-kurulum-[0-9]*.sh) ;;
    *) echo "[HATA] Geçersiz dosya adı: $DOSYA"; exit 1 ;;
  esac
  if ! indir "$DOSYA" "$T/yeni.sh" || ! indir "$DOSYA.sig" "$T/yeni.sh.sig"; then
    echo "[UYARI] Yeni sürüm indirilemedi."
    exit 3
  fi
  if ! imza_dogrula "$T/yeni.sh" "$T/yeni.sh.sig"; then
    echo "[HATA] Yeni sürümün imzası geçersiz. Kurulmadı."
    exit 1
  fi
  if ! bash -n "$T/yeni.sh" || [ "$(bash "$T/yeni.sh" --saglik 2>/dev/null | tail -1)" != "$YENI" ]; then
    echo "[HATA] Yeni sürüm sağlık denetiminden geçemedi. Kurulmadı."
    exit 1
  fi

  # Bu tahtaya ait listeler (yayıncı istemediyse) yeni sürüme taşınır. Parola taşınmaz.
  case " $OTOMATIK " in
    *" listeler "*) echo "[BİLGİ] Listeler (ana sayfa, yer imleri, branşlar) yeni sürümden alındı." ;;
    *)
      L="$(blok_oku "$HEDEF" LISTELER 2>/dev/null || true)"
      [ -n "$L" ] && blok_yaz "$T/yeni.sh" LISTELER "$L" ;;
  esac
  if ! bash -n "$T/yeni.sh" || [ "$(bash "$T/yeni.sh" --saglik 2>/dev/null | tail -1)" != "$YENI" ]; then
    echo "[HATA] Yerel bilgiler taşınırken betik bozuldu. Kurulmadı."
    exit 1
  fi

  # Eski sürüm .yedek olarak kalır, yeni dosya tek adımda yerine geçer
  if [ -f "$HEDEF" ]; then
    cp -p "$HEDEF" "$HEDEF.yedek"
    cp "$T/yeni.sh" "$HEDEF.yeni"
    chown --reference="$HEDEF" "$HEDEF.yeni" 2>/dev/null
    chmod --reference="$HEDEF" "$HEDEF.yeni" 2>/dev/null
  else
    cp "$T/yeni.sh" "$HEDEF.yeni"
    chmod 755 "$HEDEF.yeni"
  fi
  mv -f "$HEDEF.yeni" "$HEDEF"
  mkdir -p "$DURUM_DIZIN"
  echo "$YENI · $(date '+%d.%m.%Y %H:%M')" > "$SON_GUNCELLEME"
  rm -f "$ATLANAN_SURUM"
  echo "[OK] $MEVCUT -> $YENI kuruldu: $HEDEF"
  [ -n "$NOTU" ] && echo "[BİLGİ] Bu sürümde: $NOTU"
  # Eski sürümden kalan parola izleri (ör. .yedek) ve zamanlayıcı temizlenir.
  # Ayarlar kendiliğinden uygulanmaz: panelden "Ayarları uygula" ile gelir (2.2.0).
  bash "$HEDEF" --temizle >/dev/null 2>&1 || true
  exit 0
fi

if [ "$MOD" = "geri-al" ]; then
  if [ ! -f "$KURULU_YOL.yedek" ]; then
    echo "[HATA] Önceki sürüm yok ($KURULU_YOL.yedek bulunamadı)."
    exit 1
  fi
  SIMDIKI="$(bash "$KURULU_YOL" --saglik 2>/dev/null | tail -1)"
  mv -f "$KURULU_YOL" "$KURULU_YOL.iptal"
  mv -f "$KURULU_YOL.yedek" "$KURULU_YOL"
  mv -f "$KURULU_YOL.iptal" "$KURULU_YOL.yedek"
  mkdir -p "$DURUM_DIZIN"
  [ -n "$SIMDIKI" ] && echo "$SIMDIKI" > "$ATLANAN_SURUM"
  echo "[OK] Önceki sürüme dönüldü: $(bash "$KURULU_YOL" --saglik 2>/dev/null | tail -1)"
  [ -n "$SIMDIKI" ] && echo "[BİLGİ] $SIMDIKI otomatik olarak yeniden kurulmayacak. Daha yeni bir sürüm çıkınca güncelleme sürer."
  exit 0
fi

if [ "$MOD" = "kanal" ]; then
  case "$KANAL" in
    deneme|kararli)
      mkdir -p "$AYAR_DIZIN"
      echo "$KANAL" > "$AYAR_DIZIN/kanal"
      echo "[OK] Güncelleme kanalı: $KANAL" ;;
    *) echo "[HATA] Kanal 'deneme' ya da 'kararli' olmalı."; exit 1 ;;
  esac
  exit 0
fi

if [ "$MOD" = "temizle" ]; then
  echo "== Tahta Ayar $SURUM · parola izi temizliği =="
  eski_kurulum_tasi
  parola_temizle
  exit $?
fi

# Denetim: çıkış 0 = iz yok, 2 = iz var. Parola stdin'den verilirse (--parola-stdin)
# açık ve base64 hali de aranır; dosyalara dokunulmaz.
if [ "$MOD" = "parola-izi" ]; then
  echo "== Tahta Ayar $SURUM · parola izi denetimi =="
  IZ=0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    echo "[İZ] Kayıtlı parola satırı: ${f#"$KOK"}"
    IZ=1
  done < <(parola_izli_dosyalar)
  for f in "$KOK"/tmp/tahta-p-* "$KOK"/var/tmp/tahta-p-*; do
    [ -e "$f" ] && { echo "[İZ] Arayüzün geçici parola dosyası: ${f#"$KOK"}"; IZ=1; }
  done
  if [ -n "$ETAP_PAROLA" ]; then
    for d in $PAROLA_IZ_DIZINLER /etc /var/log /usr/local; do
      [ -d "$KOK$d" ] || continue
      # Desenler süreç ikamesiyle verilir: parola komut satırına ve diske yazılmaz
      grep -rlsIF --exclude-dir=.cache -f <(printf '%s\n%s\n' "$ETAP_PAROLA" "$(printf '%s' "$ETAP_PAROLA" | base64 -w0)") "$KOK$d" 2>/dev/null
    done | sort -u | while IFS= read -r f; do
      echo "[İZ] Parolanın kendisi geçiyor: ${f#"$KOK"}"
    done | grep . && IZ=1
  fi
  ETAP_PAROLA=""
  if [ "$IZ" -eq 0 ]; then
    echo "[OK] Parola izi yok."
    exit 0
  fi
  echo "[UYARI] Parola izi bulundu. Temizlemek için: sudo tahta-ayar --temizle"
  exit 2
fi

# ================= SIFIRLA / FABRİKA =================
if [ "$MOD" = "sifirla" ] || [ "$MOD" = "fabrika" ]; then
  echo "== Tahta Ayar $SURUM · © 2026-2027 Mehmet Karadeniz =="
  echo "== Bu betiğin ayarları geri alınıyor =="
  isaret betik-sil
  # Seçmeli geri alma (2.20.0): SIFIR_SECIM boşsa hepsi
  geri_mi() { [ -z "$SIFIR_SECIM" ] || case "$SIFIR_SECIM" in *" $1 "*) true ;; *) false ;; esac; }
  if geri_mi chrome; then
  for d in $CHROME_DIZINLERI; do
    if [ -f "$d/$CHROME_DOSYA" ]; then
      rm -f "$d/$CHROME_DOSYA"
      echo "[OK] Silindi: $d/$CHROME_DOSYA"
    fi
  done
  # Chrome'da çubuğa eklenen yer imleri (kullanıcının kendi yer imlerine dokunulmaz)
  getent passwd | while IFS=: read -r ad _ uid _ _ ev _; do
    [ "$uid" -ge 1000 ] && [ "$uid" -lt 60000 ] && [ -n "$ev" ] && [ "$ev" != "/" ] || continue
    for k in .config/google-chrome .config/chromium; do
      [ -d "$ev/$k" ] && chrome_imleri "$ad" "$k" sil
    done
  done
  fi
  if geri_mi firefox; then
  for f in $FIREFOX_DOSYALARI; do
    geri_yukle "$f"
  done
  fi
  if [ -z "$SIFIR_SECIM" ]; then
  # 2.19.0: panelden sıfırlamada otomatik girişe dokunulmaz (panelde ayrı satırı var; tahta giriş ekranında kalmasın)
  oto_kalsin=0; [ "$PANEL" -eq 1 ] && ! yonetilen_mi && oto_kalsin=1
  [ "$oto_kalsin" -eq 1 ] || geri_yukle "$GDM_CONF"
  # Kilit kuruluysa ana lightdm.conf'un eski hali geri konmaz: içindeki autologin
  # satırı kilidin 99-tahta-kilit.conf dosyasını ezer, tahta açılmaz.
  if [ -f "$KILIT_LIGHTDM" ] && [ -f "$LIGHTDM_ANA.tahta-yedek" ]; then
    rm -f "$LIGHTDM_ANA.tahta-yedek"
    echo "[BİLGİ] $LIGHTDM_ANA olduğu gibi bırakıldı (otomatik giriş kilit uygulamasında)."
  elif [ "$oto_kalsin" -eq 0 ]; then
    geri_yukle "$LIGHTDM_ANA"
  fi
  for f in "$LIGHTDM_CONF" "$EKRAN_BETIK" "$EKRAN_AUTOSTART" "$KAPANIS_CRON"; do
    [ "$oto_kalsin" -eq 1 ] && [ "$f" = "$LIGHTDM_CONF" ] && continue
    if [ -f "$f" ]; then
      rm -f "$f"
      echo "[OK] Silindi: $f"
    fi
  done
  fi
  geri_mi duzen && duzen_kaldir
  # Varsayılan tarayıcı
  if geri_mi varsayilan; then
  geri_yukle "$MIMEAPPS_SISTEM"
  getent passwd | while IFS=: read -r ad _ uid _ _ ev _; do
    [ "$uid" -ge 1000 ] && [ "$uid" -lt 60000 ] && [ -n "$ev" ] && [ "$ev" != "/" ] || continue
    if [ -f "$ev/.config/mimeapps.list.tahta-yedek" ]; then
      geri_yukle "$ev/.config/mimeapps.list"
      chown "$ad": "$ev/.config/mimeapps.list" 2>/dev/null
    fi
  done
  for alt in x-www-browser gnome-www-browser; do
    if [ -f "$DURUM_DIZIN/$alt" ]; then
      eski="$(cat "$DURUM_DIZIN/$alt")"
      update-alternatives --set "$alt" "$eski" >/dev/null 2>&1 || update-alternatives --auto "$alt" >/dev/null 2>&1
      rm -f "$DURUM_DIZIN/$alt"
      echo "[OK] $alt eski haline döndü."
    fi
  done
  fi
  if [ -n "$SIFIR_SECIM" ]; then
    A=""
    for a in $SIFIR_SECIM; do case "$a" in chrome) A="$A, Chrome" ;; firefox) A="$A, Firefox" ;; varsayilan) A="$A, varsayılan tarayıcı" ;; duzen) A="$A, masaüstü düzeni" ;; esac; done
    echo "[OK] Geri alındı: ${A#, }. Öteki ayarlar değişmedi."
    exit 0
  fi
  # Tahta adı
  if [ -f "$DURUM_DIZIN/eski-ad" ]; then
    eski="$(cat "$DURUM_DIZIN/eski-ad")"
    if command -v hostnamectl >/dev/null 2>&1; then hostnamectl set-hostname "$eski"; else echo "$eski" > /etc/hostname; hostname "$eski"; fi
    geri_yukle /etc/hosts
    rm -f "$DURUM_DIZIN/eski-ad"
    echo "[OK] Tahta adı eski haline döndü: $eski"
  fi
  # Tahtaya kurulu araç ve otomatik güncelleme.
  # Panel yolunda ya da kilit kuruluyken araç silinmez: kilit yardımcısı onu çağırır.
  eski_kurulum_tasi
  if [ "$PANEL" -eq 1 ] || { yonetilen_mi && [ "$TAM_KALDIR" != "1" ]; }; then
    rm -f "$SON_GUNCELLEME" "$ATLANAN_SURUM"
    echo "[BİLGİ] Tahtaya kurulu araç ve panel bağlantısı yerinde bırakıldı."
  elif [ -f "$KURULU_YOL" ]; then
    systemctl disable --now tahta-ayar-guncelle.timer >/dev/null 2>&1
    systemctl disable tahta-ayar-uygula.service >/dev/null 2>&1
    rm -f "$GUNCELLE_SERVIS" "$GUNCELLE_ZAMAN" "$UYGULA_SERVIS" "$KURULU_YOL" "$KURULU_YOL.yedek" \
          "$BEKLEYEN_AYAR" "$SON_GUNCELLEME" "$ATLANAN_SURUM" "$AYAR_DIZIN/kanal"
    EV_ADMIN="$(getent passwd "$ETAP_ADMIN" | cut -d: -f6)"
    [ -n "$EV_ADMIN" ] && rm -f "$EV_ADMIN/.local/share/applications/tahta-ayar.desktop"
    # 2.7.0: uzaktan yönetim (açılış servisi, zil dinleyici, okul bilgisi ve sürüm işaretleri)
    systemctl disable --now tahta-ayar-dinle.service >/dev/null 2>&1
    systemctl disable tahta-ayar-cek.service >/dev/null 2>&1
    systemctl disable --now tahta-ayar-saglik.service >/dev/null 2>&1
    klasor_simge_kaldir
    systemctl stop tahta-ayar-uzak.service tahta-ayar-uzak-hazirla.service >/dev/null 2>&1
    rm -rf "$UZAK_EKRAN"; rm -f "$UZAK_KUTU" "$DURUM_DIZIN/uzak-gorulen.json"
    rm -f "$SAGLIK_SERVIS" "$SAGLIK_ARAC" "$TAKILDI_ARAC" "$TAKILDI_UYGULAMA"
    for d in "$(getent passwd "$KULLANICI" | cut -d: -f6)"; do [ -n "$d" ] && rm -f "$d/Masaüstü/tahta-takildi.desktop" "$d/Desktop/tahta-takildi.desktop"; done
    rm -rf "$SAGLIK_KAYIT"; rmdir "$(dirname "$SAGLIK_ARAC")" 2>/dev/null
    rm -f "$CEK_SERVIS" "$DINLE_SERVIS" "$UZAK_AYAR" "$UZAK_SURUM" "$UZAK_TAHTA_SURUM" "$SON_CEK" "$PANEL_AD" "$DUZEN_MODU" "$DUZEN_SECIM" "$SISTEM_BEKLEYEN" "$UZAK_YENI" "$UZAK_YARIM" "$KURULUM_YOLU_DOSYA"
    rm -rf "$KOK$KILIT_DEPO"
    rm -rf /run/tahta-ayar
    systemctl daemon-reload
    echo "[OK] Tahtaya kurulu araç, otomatik güncelleme ve uzaktan yönetim kaldırıldı."
  fi
  if yonetilen_mi; then
    echo "[OK] Tarayıcı ayarları ve tahta adı geri alındı. Otomatik giriş kilitte, dokunulmadı."
  elif [ "$oto_kalsin" -eq 1 ]; then
    echo "[OK] Tarayıcı ayarları ve tahta adı geri alındı. Otomatik girişe dokunulmadı."
  else
    rm -f "$OTO_GIRIS_ISARET"
    echo "[OK] Otomatik giriş, tarayıcı ayarları ve tahta adı geri alındı."
  fi
  parola_temizle

  if [ "$MOD" = "fabrika" ]; then
    echo
    echo "== Masaüstü ayarlarının ilk haline dönüşü hazırlanıyor =="
    # Oturum açıkken ayar dosyaları tekrar yazılabildiği için işlem
    # bir sonraki açılışta, giriş ekranından önce yapılır.
    cat > "$FABRIKA_BETIK" <<EOF
#!/bin/bash
# Tahta kurulum betiği: kullanıcı masaüstü ayarlarını ilk haline döndürür (tek seferlik)
[ -f "$FABRIKA_ISARET" ] || exit 0
TARIH="\$(date +%Y%m%d-%H%M)"
getent passwd | while IFS=: read -r ad _ uid _ _ ev _; do
  [ "\$uid" -ge 1000 ] && [ "\$uid" -lt 60000 ] || continue
  [ "\$ad" = "$ETAP_ADMIN" ] && continue
  [ -d "\$ev" ] || continue
  Y="\$ev/.tahta-yedek-\$TARIH"
  # Görev çubuğu, masaüstü ve görünüm ayarları (GNOME/Cinnamon/MATE dconf, XFCE, Plank)
  for p in .config/dconf .config/xfce4 .config/cinnamon .cinnamon .config/plank .config/mate; do
    if [ -e "\$ev/\$p" ]; then
      mkdir -p "\$Y/\$(dirname "\$p")"
      mv "\$ev/\$p" "\$Y/\$p"
    fi
  done
  [ -d "\$Y" ] && chown -R "\$ad": "\$Y"
done
rm -f "$FABRIKA_ISARET"
systemctl disable tahta-fabrika.service >/dev/null 2>&1
rm -f "$FABRIKA_SERVIS" "$FABRIKA_BETIK"
exit 0
EOF
    chmod 755 "$FABRIKA_BETIK"
    cat > "$FABRIKA_SERVIS" <<EOF
[Unit]
Description=Tahta masaustu ayarlarini ilk haline dondur
Before=display-manager.service
ConditionPathExists=$FABRIKA_ISARET

[Service]
Type=oneshot
ExecStart=$FABRIKA_BETIK

[Install]
WantedBy=multi-user.target
EOF
    mkdir -p "$(dirname "$FABRIKA_ISARET")"
    touch "$FABRIKA_ISARET"
    systemctl daemon-reload
    if systemctl enable tahta-fabrika.service >/dev/null 2>&1; then
      echo "[OK] Tahta yeniden başlayınca $ETAP_ADMIN dışındaki kullanıcıların"
      echo "     görev çubuğu, masaüstü ve görünüm ayarları ilk haline dönecek."
      echo "     Eski ayarlar her kullanıcının ev klasöründe .tahta-yedek-TARİH içine taşınır."
    else
      echo "[HATA] Açılış servisi etkinleştirilemedi."
      exit 1
    fi
  fi

  echo
  echo "Sistem güncellemeleri geri alınmaz."
  echo "\"$KLASOR_ADI\" klasörüne dokunulmadı (içinde öğretmen dosyaları olabilir)."
  echo "Tahtayı yeniden başlat."
  exit 0
fi

# ================= KUR =================
echo "== Tahta Ayar $SURUM · © 2026-2027 Mehmet Karadeniz =="
eski_kurulum_tasi
duzen_tazele
# 2.29.0: kurulum penceresinde seçilen masaüstü düzeni modu (yalnız bu tahta için)
case "${TAHTA_DUZEN_SECIM:-}" in
  kilitli|sabit|pasif)
    mkdir -p "$KOK$DURUM_DIZIN"
    printf '%s\n' "$TAHTA_DUZEN_SECIM" > "$KOK$DUZEN_MODU"
    printf '%s %s\n' "$TAHTA_DUZEN_SECIM" "$(date +%s%3N)" > "$KOK$DUZEN_SECIM"
    chmod 644 "$KOK$DUZEN_MODU" "$KOK$DUZEN_SECIM"
    echo "[OK] Masaüstü düzeni bu tahtada: $TAHTA_DUZEN_SECIM" ;;
esac
# Panelden gelen yer imleri kurulu araca kaydedilir: sonraki "Ayarları uygula" da bunları kullanır
if [ "$MOD" = "yer-imleri" ] && [ -f "$KURULU_YOL" ]; then
  if blok_yaz "$KURULU_YOL" LISTELER "$(liste_blogu)" && bash -n "$KURULU_YOL"; then
    echo "[OK] Yer imi listesi kaydedildi ($(printf '%s\n' "$YER_IMLERI" | grep -c .) yer imi)."
  else
    echo "[HATA] Yer imi listesi kurulu araca yazılamadı."
  fi
fi
echo "== Kurulum | Kullanıcı: $KULLANICI | Ana sayfa: $ANASAYFA =="

command -v python3 >/dev/null 2>&1 || { echo "[HATA] python3 bulunamadı."; exit 1; }

if [ -r /etc/os-release ]; then
  . /etc/os-release
  echo "[BİLGİ] Sistem: ${PRETTY_NAME:-bilinmiyor}"
fi

# ---------- 0) Sistem güncellemesi (Pardus / ETAP, 2.3.0) ----------
# Pardus'un önerdiği gibi full-upgrade: yeni paket isteyen güncellemeler (çekirdek,
# ETAP bileşenleri) de kurulur. Önce deneme yapılır; önemli bir paket kaldırılacaksa
# full-upgrade yapılmaz, yalnız güvenli kısım (upgrade) kurulur.
KORUNAN_PAKETLER='^(lightdm|lightdm-.*|eta-.*|pardus-.*|xserver-xorg|xserver-xorg-core|xorg|python3|python3-gi|nodejs|network-manager|systemd|sudo|google-chrome-stable|firefox|firefox-esr)$'
# Yüzde (2.18.0): apt durumunu düz dosyaya yazar, arkadaki okuyucu yüzdeyi $SISTEM_YUZDE'ye çevirir (karttan okunur).
# Boru kullanılmaz: okuyucu ölse de apt kurulumun ortasında kesilmez. İndirme 0-40, kurulum 40-99.
apt_yuzdeli() {
  local d kod okuyucu
  if ! d="$(mktemp)"; then apt-get "$@"; return; fi
  mkdir -p "$(dirname "$KOK$SISTEM_YUZDE")"
  ( son=-1
    while :; do
      y="$(tail -c 8192 "$d" 2>/dev/null | LC_ALL=C awk -F: '
        /^(dlstatus|pmstatus):/ { for (i = 3; i <= NF; i++) if ($i ~ /^[0-9]+([.,][0-9]+)?$/) { v = int($i); y = ($1 == "dlstatus") ? int(v * 0.4) : 40 + int(v * 0.6); if (y > 99) y = 99; break } }
        END { if (y != "") print y }')"
      if [ -n "$y" ] && [ "$y" -gt "$son" ]; then son="$y"; printf '%s\n' "$y" > "$KOK$SISTEM_YUZDE.yeni" && chmod 644 "$KOK$SISTEM_YUZDE.yeni" && mv -f "$KOK$SISTEM_YUZDE.yeni" "$KOK$SISTEM_YUZDE"; fi
      sleep "${TAHTA_TEST_YUZDE_ARA:-2}"
    done ) >/dev/null 2>&1 &
  okuyucu=$!
  apt-get -o APT::Status-Fd=9 "$@" 9>>"$d"; kod=$?
  kill "$okuyucu" 2>/dev/null; wait "$okuyucu" 2>/dev/null
  rm -f "$d" "$KOK$SISTEM_YUZDE.yeni"
  return $kod
}
sistem_guncelle() {
  rm -f "$KOK$SISTEM_YUZDE"
  sistem_guncelle_yap; local kod=$?
  [ -f "$KOK$SISTEM_YUZDE" ] && echo 100 > "$KOK$SISTEM_YUZDE"   # yeni iş başlarken silinir
  return $kod
}
sistem_guncelle_yap() {
  export DEBIAN_FRONTEND=noninteractive
  local APT_SEC=(-y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold -o DPkg::Lock::Timeout=300)
  local yarim kaldirilacak sayi fp t0=$SECONDS t1
  # Yarıda kalmış eski bir kurulum varsa önce onu bitir
  dpkg --configure -a >/dev/null 2>&1 || true
  # 2.8.6: Flatpak denetimi Pardus paket listesiyle aynı anda yapılır, süreler toplanmaz
  local fp_dosya fp_is=""
  fp_dosya="$(mktemp)"
  if command -v flatpak >/dev/null 2>&1; then
    ( [ -n "$(timeout -k 5 30 flatpak list --system --app 2>/dev/null)" ] || exit 3
      timeout -k 5 "${TAHTA_TEST_AG_SURE:-60}" flatpak remote-ls --system --updates >"$fp_dosya" 2>/dev/null || exit 4 ) &
    fp_is=$!
  fi
  # 2.8.4: yanıt vermeyen depo ya da takılan flatpak sunucusu işi süresiz bekletmez (yalnız denetim kesilir, kurulum değil)
  if ! timeout -k 10 "${TAHTA_TEST_AG_SURE:-300}" apt-get -o DPkg::Lock::Timeout=120 -o Acquire::http::Timeout=20 -o Acquire::https::Timeout=20 -o Acquire::Retries=1 update -qq; then
    echo "[UYARI] Paket listesi alınamadı (internet yok ya da depo yanıt vermiyor, $((SECONDS - t0)) sn). Güncelleme atlandı."
    [ -n "$fp_is" ] && { kill "$fp_is" 2>/dev/null; wait "$fp_is" 2>/dev/null; }
    rm -f "$fp_dosya"
    return 0
  fi
  t1=$SECONDS; echo "[BİLGİ] Paket listesi $((t1 - t0)) sn'de alındı."
  yarim="$(apt-get -s -o Debug::NoLocking=1 full-upgrade 2>/dev/null)"
  sayi="$(printf '%s\n' "$yarim" | grep -c '^Inst ' || true)"
  kaldirilacak="$(printf '%s\n' "$yarim" | awk '/^Remv /{print $2}' | grep -E "$KORUNAN_PAKETLER" || true)"
  GUNCELLENEN="${sayi:-0}"
  if [ "${sayi:-0}" -eq 0 ]; then
    echo "[OK] Pardus/ETAP güncel, kurulacak güncelleme yok."
  elif [ -n "$kaldirilacak" ]; then
    echo "[UYARI] Tam güncelleme şu önemli paketleri kaldıracaktı, yapılmadı: $(echo $kaldirilacak)"
    echo "[...] Yalnız güvenli güncellemeler kuruluyor..."
    apt_yuzdeli "${APT_SEC[@]}" upgrade || echo "[UYARI] Güncelleme başarısız, diğer ayarlara devam ediliyor."
  else
    echo "[...] $sayi Pardus/ETAP güncellemesi kuruluyor, birkaç dakika sürebilir..."
    if ! apt_yuzdeli "${APT_SEC[@]}" full-upgrade; then
      echo "[UYARI] Güncelleme hata verdi, onarılıyor (apt install -f, dpkg --configure -a)..."
      apt-get "${APT_SEC[@]}" install -f
      dpkg --configure -a
      apt-get "${APT_SEC[@]}" full-upgrade || echo "[UYARI] Güncelleme yine başarısız, diğer ayarlara devam ediliyor."
    fi
    echo "[OK] Pardus/ETAP güncellemesi bitti."
  fi
  # Mağazadan kurulan flatpak uygulamaları (varsa)
  t1=$SECONDS
  local fp_kod=3
  if [ -n "$fp_is" ]; then wait "$fp_is"; fp_kod=$?; fi
  fp="$(cat "$fp_dosya" 2>/dev/null)"; rm -f "$fp_dosya"
  if [ "$fp_kod" -ne 3 ]; then   # 3: mağazadan kurulu uygulama yok
    # Önce yalnız denetlenir: güncelleme yoksa "flatpak update" hiç çalışmaz
    if [ "$fp_kod" -ne 0 ]; then
      echo "[UYARI] Flatpak sunucusu yanıt vermedi, uygulama güncellemesi atlandı."
    elif [ -z "$fp" ]; then
      echo "[OK] Flatpak güncel."
    else
      echo "[...] Flatpak uygulamaları güncelleniyor..."
      timeout -k 30 1800 flatpak update --system -y --noninteractive >/dev/null 2>&1 \
        && echo "[OK] Flatpak güncellendi." || echo "[UYARI] Flatpak güncellemesi başarısız."
    fi
    echo "[BİLGİ] Flatpak $((SECONDS - t1)) sn sürdü."
  fi
  if [ -f /var/run/reboot-required ]; then
    echo "[BİLGİ] Güncellemenin tamamlanması için tahta yeniden başlatılmalı."
  fi
}
adim guncelle && isaret guncelle
if adim guncelle; then
  sistem_guncelle
else
  echo "[ATLANDI] Sistem güncellemesi"
fi

# ---------- 1) Chrome / Chromium politikası ----------
chrome_politika_yaz() {
  local dizin="$1"
  mkdir -p "$dizin"
  python3 - "$dizin/$CHROME_DOSYA" "$ANASAYFA" "$UBLOCK_ID;$GUNCELLEME_URL" <<'PY'
import json, sys
yol, anasayfa, eklenti = sys.argv[1:]
# Yer imleri politikayla değil (o hep klasör açar), chrome_imleri ile doğrudan çubuğa yazılır
politika = {
    "ExtensionInstallForcelist": [eklenti],
    "ShowHomeButton": True,
    "HomepageIsNewTabPage": False,
    "HomepageLocation": anasayfa,
    "RestoreOnStartup": 4,
    "RestoreOnStartupURLs": [anasayfa],
    "BookmarkBarEnabled": True,
    # 2.21.0: ortak oturumda bir öğretmenin parolası ve hesabı ötekine kalmasın
    "PasswordManagerEnabled": False,
    "BrowserSignin": 0,
    "SyncDisabled": True,
    "AutofillCreditCardEnabled": False,
}
with open(yol, "w", encoding="utf-8") as f:
    json.dump(politika, f, ensure_ascii=False, indent=2)
PY
  chmod 644 "$dizin/$CHROME_DOSYA"
  echo "[OK] Chrome politikası: $dizin/$CHROME_DOSYA"
}

adim chrome && isaret chrome
if adim chrome; then
BULUNDU=0
if [ -d /opt/google/chrome ] || command -v google-chrome >/dev/null 2>&1 || command -v google-chrome-stable >/dev/null 2>&1; then
  chrome_politika_yaz /etc/opt/chrome/policies/managed
  chrome_imleri_herkes .config/google-chrome
  BULUNDU=1
fi
if command -v chromium >/dev/null 2>&1 || command -v chromium-browser >/dev/null 2>&1; then
  chrome_politika_yaz /etc/chromium/policies/managed
  chrome_imleri_herkes .config/chromium
  BULUNDU=1
fi
if [ "$BULUNDU" -eq 0 ]; then
  echo "[BİLGİ] Chrome/Chromium bulunamadı, atlandı."
fi
else
  echo "[ATLANDI] Chrome ayarları"
fi

# ---------- 2) Firefox politikası ----------
# Var olan policies.json silinmez: yedeklenir, bizim ayarlar içine eklenir.
firefox_politika_yaz() {
  local yol="$1"
  # Klasör yoksa yazma sessizce başarısız oluyordu: önce oluşturulur
  mkdir -p "$(dirname "$yol")" || { echo "[HATA] Klasör oluşturulamadı: $(dirname "$yol")"; return 1; }
  yedekle "$yol"
  python3 - "$yol" "$ANASAYFA" "$YER_IMLERI" <<'PY'
import json, os, sys
yol, anasayfa, yer_imleri = sys.argv[1:]
veri = {}
if os.path.isfile(yol):
    try:
        with open(yol, encoding="utf-8") as f:
            veri = json.load(f)
    except Exception:
        veri = {}
p = veri.setdefault("policies", {})
p.setdefault("ExtensionSettings", {})["uBlock0@raymondhill.net"] = {
    "installation_mode": "force_installed",
    "install_url": "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi",
}
p["Homepage"] = {"URL": anasayfa, "Locked": False, "StartPage": "homepage"}
p["ShowHomeButton"] = True
p["DisplayBookmarksToolbar"] = "always"
p["PasswordManagerEnabled"] = False
p["OfferToSaveLogins"] = False
p["DisableFirefoxAccounts"] = True
# Önceki kurulumların eklediği çubuk yer imleri (eski sürümlerde "MEB" klasöründe) çıkarılır
mevcut = [b for b in p.get("Bookmarks", [])
          if not (b.get("Placement") == "toolbar" and b.get("Folder") in (None, "", "MEB"))]
for satir in yer_imleri.strip().splitlines():
    ad, url = satir.split("|", 1)
    # Klasör verilmeyince doğrudan çubuğa eklenir
    mevcut.append({"Title": ad, "URL": url, "Placement": "toolbar"})
p["Bookmarks"] = mevcut
# Okul ağı (MEB) HTTPS trafiğini kendi kök sertifikasıyla yeniden imzalıyor (SSL denetimi).
# Firefox sistemin sertifika deposunu okumaz, kendi profil deposunu kullanır; profil yeniden
# oluşursa o depo boş kalır ve MEB dışı her site MITM/HSTS hatası verir. Sistemdeki yerel kök
# sertifikalar politikayla verilir: Firefox her açılışta profile kendisi ekler.
import glob
kokler = sorted(glob.glob("/usr/local/share/ca-certificates/**/*.crt", recursive=True))
if kokler:
    s = p.setdefault("Certificates", {})
    s["ImportEnterpriseRoots"] = True
    s["Install"] = sorted(set(s.get("Install", [])) | set(kokler))
with open(yol, "w", encoding="utf-8") as f:
    json.dump(veri, f, ensure_ascii=False, indent=2)
PY
  if [ -s "$yol" ]; then
    chmod 644 "$yol"
    echo "[OK] Firefox politikası: $yol"
  else
    echo "[HATA] Firefox politikası yazılamadı: $yol"
  fi
}

adim firefox && isaret firefox
if ! adim firefox; then
  echo "[ATLANDI] Firefox ayarları"
elif command -v firefox >/dev/null 2>&1 || command -v firefox-esr >/dev/null 2>&1; then
  # Hangi yolu okuduğu Firefox paketine göre değişiyor: hepsine aynı politika yazılır
  firefox_politika_yaz /etc/firefox/policies/policies.json
  [ -d /etc/firefox-esr ] && firefox_politika_yaz /etc/firefox-esr/policies/policies.json
  for d in /usr/lib/firefox-esr/distribution /usr/lib/firefox/distribution; do
    [ -d "$(dirname "$d")" ] || continue
    # distribution bir bağlantıysa gösterdiği klasöre yazılır
    hedef="$(readlink -f "$d")"
    firefox_politika_yaz "${hedef:-$d}/policies.json"
  done
else
  echo "[BİLGİ] Firefox bulunamadı, atlandı."
fi

# ---------- 3) Otomatik oturum açma ----------
# Yönetilen modda kilit yapar (99-tahta-kilit.conf), tek başına modda betik.
adim giris && isaret giris
if ! adim giris; then
  echo "[ATLANDI] Otomatik giriş"
elif yonetilen_mi; then
  echo "[BİLGİ] Kilit kurulu: otomatik giriş kilitte (99-tahta-kilit.conf), betik yazmıyor."
else
  oto_giris_yaz
fi

# ---------- 4) Masaüstü "Öğretmen Dosyaları" ----------
adim klasor && isaret klasor
if ! adim klasor; then
  echo "[ATLANDI] $KLASOR_ADI klasörü"
elif getent passwd "$KULLANICI" >/dev/null; then
  EV="$(getent passwd "$KULLANICI" | cut -d: -f6)"
  MASAUSTU="$(su - "$KULLANICI" -c 'xdg-user-dir DESKTOP' 2>/dev/null)"
  if [ -z "$MASAUSTU" ] || [ "$MASAUSTU" = "$EV" ]; then
    if [ -d "$EV/Desktop" ] && [ ! -d "$EV/Masaüstü" ]; then
      MASAUSTU="$EV/Desktop"
    else
      MASAUSTU="$EV/Masaüstü"
    fi
  fi
  HEDEF="$MASAUSTU/$KLASOR_ADI"
  mkdir -p "$HEDEF"
  while IFS= read -r brans; do
    brans="$(printf '%s' "${brans//\//-}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
    [ -n "$brans" ] && [ "$brans" != "." ] && [ "$brans" != ".." ] && mkdir -p "$HEDEF/$brans"
  done <<< "$BRANSLAR"
  chown -R "$KULLANICI": "$MASAUSTU"
  klasor_simge_ver
  echo "[OK] Klasörler oluşturuldu: $HEDEF"
else
  echo "[UYARI] $KULLANICI kullanıcısı yok, masaüstü klasörü oluşturulmadı."
fi

# ---------- 5) Varsayılan tarayıcı: Chrome ----------
mimeapps_chrome_yap() {
  # $1: mimeapps.list yolu, $2: .desktop adı. Diğer satırlara dokunmaz.
  python3 - "$1" "$2" <<'PY'
import configparser, sys
yol, masaustu = sys.argv[1:]
cp = configparser.ConfigParser(interpolation=None, strict=False)
cp.optionxform = str
try:
    cp.read(yol, encoding="utf-8")
except Exception:
    pass
if not cp.has_section("Default Applications"):
    cp.add_section("Default Applications")
for tur in ("x-scheme-handler/http", "x-scheme-handler/https", "text/html", "application/xhtml+xml"):
    cp.set("Default Applications", tur, masaustu)
with open(yol, "w", encoding="utf-8") as f:
    cp.write(f, space_around_delimiters=False)
PY
}

adim varsayilan && isaret varsayilan
if adim varsayilan; then
  CHROME_DESKTOP=""
  for d in google-chrome.desktop chromium.desktop chromium-browser.desktop; do
    if [ -f "/usr/share/applications/$d" ]; then CHROME_DESKTOP="$d"; break; fi
  done
  CHROME_BIN="$(command -v google-chrome-stable || command -v google-chrome || command -v chromium || command -v chromium-browser || true)"
  if [ -z "$CHROME_DESKTOP" ] || [ -z "$CHROME_BIN" ]; then
    echo "[UYARI] Chrome bulunamadı, varsayılan tarayıcı ayarlanmadı."
  else
    # Sistem geneli
    yedekle "$MIMEAPPS_SISTEM"
    mimeapps_chrome_yap "$MIMEAPPS_SISTEM" "$CHROME_DESKTOP"
    chmod 644 "$MIMEAPPS_SISTEM"
    # Kendi seçimini kaydetmiş kullanıcıların dosyası sistem ayarını ezer, onlar da güncellenir
    getent passwd | while IFS=: read -r ad _ uid _ _ ev _; do
      [ "$uid" -ge 1000 ] && [ "$uid" -lt 60000 ] && [ -n "$ev" ] && [ "$ev" != "/" ] || continue
      f="$ev/.config/mimeapps.list"
      [ -f "$f" ] || continue
      yedekle "$f"
      mimeapps_chrome_yap "$f" "$CHROME_DESKTOP"
      chown "$ad": "$f" "$f.tahta-yedek" 2>/dev/null
    done
    # x-www-browser / gnome-www-browser
    mkdir -p "$DURUM_DIZIN"
    for alt in x-www-browser gnome-www-browser; do
      if update-alternatives --query "$alt" >/dev/null 2>&1; then
        [ -f "$DURUM_DIZIN/$alt" ] || update-alternatives --query "$alt" | awk '/^Value:/{print $2}' > "$DURUM_DIZIN/$alt"
        update-alternatives --set "$alt" "$CHROME_BIN" >/dev/null 2>&1 || true
      fi
    done
    echo "[OK] Varsayılan tarayıcı: Chrome ($CHROME_DESKTOP)"
  fi
else
  echo "[ATLANDI] Varsayılan tarayıcı"
fi

# ---------- 6) Disk temizliği ----------
adim temizlik && isaret temizlik
if adim temizlik; then
  ONCE="$(df --output=avail -B1M / | tail -1 | tr -d ' ')"
  apt-get clean
  if command -v journalctl >/dev/null 2>&1; then
    journalctl --vacuum-time=14d -q 2>/dev/null
  fi
  # Kullanıcıların çöp kutusu ve küçük resim önbelleği
  getent passwd | while IFS=: read -r ad _ uid _ _ ev _; do
    [ "$uid" -ge 1000 ] && [ "$uid" -lt 60000 ] && [ -n "$ev" ] && [ "$ev" != "/" ] && [ -d "$ev" ] || continue
    for d in "$ev/.local/share/Trash/files" "$ev/.local/share/Trash/info" "$ev/.cache/thumbnails"; do
      [ -d "$d" ] && find "$d" -mindepth 1 -delete 2>/dev/null
    done
  done
  SONRA="$(df --output=avail -B1M / | tail -1 | tr -d ' ')"
  echo "[OK] Disk temizlendi: $((SONRA - ONCE)) MB boşaldı (şu an $SONRA MB boş)."
else
  echo "[ATLANDI] Disk temizliği"
fi

# ---------- 7) Saat eşitleme ----------
adim saat && isaret saat
if adim saat; then
  timedatectl set-timezone Europe/Istanbul 2>/dev/null
  timedatectl set-ntp true 2>/dev/null
  # Okul ağı NTP'yi engelleyebilir. Saat çok yanlışsa HTTPS de çalışmaz,
  # bu yüzden saat EBA'nın düz HTTP yanıtındaki Date başlığından okunur.
  UZAK_TARIH=""
  if command -v curl >/dev/null 2>&1; then
    UZAK_TARIH="$(curl -sI --max-time 8 http://www.eba.gov.tr | awk -F': ' 'tolower($1)=="date"{print $2}' | tr -d '\r' | head -1)"
  fi
  if [ -n "$UZAK_TARIH" ] && UZAK="$(date -d "$UZAK_TARIH" +%s 2>/dev/null)"; then
    FARK=$((UZAK - $(date +%s)))
    if [ "${FARK#-}" -gt 120 ]; then
      date -s "@$UZAK" >/dev/null
      command -v hwclock >/dev/null 2>&1 && hwclock --systohc 2>/dev/null
      echo "[OK] Saat düzeltildi (${FARK} sn fark vardı): $(date '+%d.%m.%Y %H:%M')"
    else
      echo "[OK] Saat doğru: $(date '+%d.%m.%Y %H:%M')"
    fi
  else
    echo "[UYARI] Saat internetten kontrol edilemedi. Otomatik eşitleme (NTP) açıldı."
  fi
else
  echo "[ATLANDI] Saat eşitleme"
fi

# ---------- 8) Tahta adı ----------
if [ -n "$TAHTA_ADI" ]; then
  if [[ "$TAHTA_ADI" =~ ^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$ ]]; then
    mkdir -p "$DURUM_DIZIN"
    [ -f "$DURUM_DIZIN/eski-ad" ] || hostname > "$DURUM_DIZIN/eski-ad"
    yedekle /etc/hosts
    if command -v hostnamectl >/dev/null 2>&1; then
      hostnamectl set-hostname "$TAHTA_ADI"
    else
      echo "$TAHTA_ADI" > /etc/hostname
      hostname "$TAHTA_ADI"
    fi
    if grep -q '^127\.0\.1\.1' /etc/hosts; then
      sed -i "s/^127\.0\.1\.1.*/127.0.1.1\t$TAHTA_ADI/" /etc/hosts
    else
      printf '127.0.1.1\t%s\n' "$TAHTA_ADI" >> /etc/hosts
    fi
    echo "[OK] Tahta adı: $TAHTA_ADI"
  else
    echo "[UYARI] Tahta adı geçersiz ($TAHTA_ADI). Yalnızca küçük harf, rakam ve '-' kullan."
  fi
fi

# ---------- 9) Aracı tahtaya kur (zamanlayıcı yok) ----------
adim oto && isaret oto
if adim oto; then
  KAYNAK="$(readlink -f "$0")"
  KURULU_SURUM="$(bash "$KURULU_YOL" --saglik 2>/dev/null | tail -1)"
  if [ "$KAYNAK" != "$KURULU_YOL" ] && { [ -z "$KURULU_SURUM" ] || ! surum_yeni_mi "$KURULU_SURUM" "$SURUM"; }; then
    # Kurulu sürüm bundan yeni değilse bu dosya kurulur
    [ -f "$KURULU_YOL" ] && cp -p "$KURULU_YOL" "$KURULU_YOL.yedek"
    cp "$KAYNAK" "$KURULU_YOL.yeni"
  else
    cp "$KURULU_YOL" "$KURULU_YOL.yeni"
    [ "$KAYNAK" != "$KURULU_YOL" ] && echo "[BİLGİ] Tahtada daha yeni bir sürüm ($KURULU_SURUM) kurulu, o korundu."
  fi
  # Bu kurulumda kullanılan listeler kurulu kopyaya yazılır (parola yazılmaz)
  blok_yaz "$KURULU_YOL.yeni" LISTELER "$(liste_blogu)"
  if bash -n "$KURULU_YOL.yeni" && bash "$KURULU_YOL.yeni" --saglik >/dev/null 2>&1; then
    chown root:root "$KURULU_YOL.yeni"
    chmod 755 "$KURULU_YOL.yeni"
    mv -f "$KURULU_YOL.yeni" "$KURULU_YOL"
    mkdir -p "$AYAR_DIZIN" "$DURUM_DIZIN"
    [ -f "$AYAR_DIZIN/kanal" ] || echo "kararli" > "$AYAR_DIZIN/kanal"

    # 2.2.0: güncelleme zamanlayıcısı ve açılış servisi kurulmaz
    printf 'usb\n' > "$KURULUM_YOLU_DOSYA"
    if yonetilen_mi; then OTO_DURUM="güncelleme panelden"; else OTO_DURUM="güncelleme USB'den"; fi

    # Menü kısayolu yalnızca yönetici hesabında
    EV_ADMIN="$(getent passwd "$ETAP_ADMIN" | cut -d: -f6)"
    if [ -n "$EV_ADMIN" ] && [ -d "$EV_ADMIN" ]; then
      GRUP_ADMIN="$(id -gn "$ETAP_ADMIN")"
      for d in .local .local/share .local/share/applications; do
        [ -d "$EV_ADMIN/$d" ] || install -d -o "$ETAP_ADMIN" -g "$GRUP_ADMIN" "$EV_ADMIN/$d"
      done
      cat > "$EV_ADMIN/.local/share/applications/tahta-ayar.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Tahta Ayar
Comment=Akıllı tahta kurulum ve güncelleme aracı
Exec=bash $KURULU_YOL
Icon=preferences-system
Terminal=false
Categories=Settings;System;
EOF
      chown "$ETAP_ADMIN":"$GRUP_ADMIN" "$EV_ADMIN/.local/share/applications/tahta-ayar.desktop"
    fi
    echo "[OK] Araç kuruldu: $KURULU_YOL ($(bash "$KURULU_YOL" --saglik 2>/dev/null | tail -1)), $OTO_DURUM."
    # 2.5.0: panelden indirilen betikte okul bilgisi varsa uzaktan yönetim kurulur (tahta kimliği bir kez üretilir)
    if [ -n "$UZAK_OKUL" ] && [ -n "$UZAK_ANAHTAR" ]; then
      U_OKUL="$UZAK_OKUL" U_ANAHTAR="$UZAK_ANAHTAR" U_KOK="$KOK" U_SURUM="$KOK$UZAK_SURUM" U_TAHTA_SURUM="$KOK$UZAK_TAHTA_SURUM" U_BEKLEYEN="$KOK$SISTEM_BEKLEYEN" python3 - "$KOK$UZAK_AYAR" <<'PY2'
import json, os, re, secrets, socket, sys
yol, e = sys.argv[1], os.environ
try:
    eski = json.load(open(yol, encoding="utf-8"))
except (OSError, ValueError):
    eski = {}
tahta = eski.get("tahta") if eski.get("okul") == e["U_OKUL"] else None
if not tahta:
    # 2.7.0: kimlik donanımdan (okul + anakart UUID ya da kablolu ağ kartı MAC'i). Kaldırıp kurunca ve Pardus sıfırdan
    # kurulunca aynı kalır: paneldeki ad ve kayıt korunur. Donanım okunamazsa eski yol (bilgisayar adı + rastgele).
    import hashlib
    kok = e.get("U_KOK", "")
    def oku(y):
        try:
            return open(kok + y, encoding="ascii", errors="ignore").read().strip().lower()
        except OSError:
            return ""
    hw = oku("/sys/class/dmi/id/product_uuid")
    if not re.fullmatch(r"[0-9a-f-]{32,36}", hw) or len(set(hw.replace("-", ""))) <= 1 or hw.replace("-", "") == "03000200040005000006000700080009":
        hw = ""
    if not hw:
        try:
            adlar = sorted(os.listdir(kok + "/sys/class/net"))
        except OSError:
            adlar = []
        for n in sorted(adlar, key=lambda n: (not n.startswith(("en", "eth")), n)):
            d = kok + "/sys/class/net/" + n
            m = oku("/sys/class/net/" + n + "/address")
            if os.path.exists(d + "/device") and not os.path.exists(d + "/wireless") and re.fullmatch(r"([0-9a-f]{2}:){5}[0-9a-f]{2}", m) and m != "00:00:00:00:00:00":
                hw = "mac:" + m
                break
    if hw:
        tahta = "t-" + hashlib.sha256((e["U_OKUL"] + "|" + hw).encode()).hexdigest()[:10]
    else:
        ad = re.sub(r"[^a-z0-9-]+", "-", socket.gethostname().lower()).strip("-")[:40] or "tahta"
        tahta = ad + "-" + secrets.token_hex(3)
os.makedirs(os.path.dirname(yol), exist_ok=True)
with open(yol + ".yeni", "w", encoding="utf-8") as f:
    json.dump({"okul": e["U_OKUL"], "anahtar": e["U_ANAHTAR"], "tahta": tahta}, f)
os.chmod(yol + ".yeni", 0o644)
os.replace(yol + ".yeni", yol)
# 2.7.2: okul değiştiyse önceki okulun paket sürümleri geçersizdir (yoksa yeni okulun paketi "zaten uygulandı" sayılır).
if eski.get("okul") and eski.get("okul") != e["U_OKUL"]:
    for y in (e.get("U_SURUM", ""), e.get("U_TAHTA_SURUM", ""), e.get("U_BEKLEYEN", "")):
        try:
            os.remove(y)
        except OSError:
            pass
print("[OK] Uzaktan yönetim: okul " + e["U_OKUL"] + ", tahta " + tahta)
PY2
      UZAK_KURULDU=1
    fi
    cek_servis_esitle
    # 2.7.2: kurulum biter bitmez okulun paketi alınır; tahta yeniden başlatılmadan panelin listesinde görünür.
    # Zil işaretiyle başlar: "açılışta" seçilmiş sistem güncellemesi şimdi değil, bir sonraki açılışta yapılır.
    # Dinleyici yeniden başlar: okul değiştiyse yeni adresi dinlesin.
    if [ "${UZAK_KURULDU:-0}" = "1" ] && ! yonetilen_mi; then
      mkdir -p "$(dirname "$KOK$ZIL_ISARET")"; : > "$KOK$ZIL_ISARET"
      if [ -z "$KOK" ]; then
        systemctl restart tahta-ayar-dinle.service >/dev/null 2>&1
        systemctl start --no-block tahta-ayar-cek.service >/dev/null 2>&1
      fi
    fi
  else
    rm -f "$KURULU_YOL.yeni"
    echo "[HATA] Kurulacak kopya sağlık denetiminden geçemedi, araç kurulmadı."
  fi
else
  echo "[ATLANDI] Aracı tahtaya kurma"
fi

# ---------- Eski sürümlerden kalan parola izleri ----------
if [ "$PANEL" -eq 1 ]; then parola_temizle panel; else parola_temizle kur; fi

# ---------- Bitti ----------
echo
[ -f "$KAYIT_DOSYA" ] && adim kayit && echo "Kayıt dosyası: $KAYIT_DOSYA"
echo "Bitti. Tarayıcıları kapatıp aç. Kontrol: chrome://policy ve about:policies"
if yonetilen_mi; then echo "Otomatik giriş kilitte."; else echo "Otomatik giriş için tahtayı yeniden başlat."; fi
echo "Geri almak için: bash $0 --sifirla"
