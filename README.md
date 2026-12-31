# Tahta Ayar

Pardus / ETAP akıllı tahtalar için kurulum sonrası ayar aracı (`tahta-kurulum.sh`). Tarayıcı ayarları, yer imleri, otomatik giriş, Öğretmen Dosyaları klasörü, sıfırlama ve kendini güncelleme.

## Tahtaya elle kurulum

1. `tahta-kurulum.sh` dosyasını bu depodan indir (ya da USB'den kopyala). Kilit-Pano USB paketinde de hazır gelir (panel > Tahtalar > Son sürümü indir).
2. `bash tahta-kurulum.sh` ile arayüzü aç.
3. Yetki gereken ilk işlemde `etapadmin` parolası sorulur. Parola hiçbir dosyaya yazılmaz, pencere kapanınca unutulur.
4. "Aracı tahtaya kur" seçiliyken **Kur**'a bas. Araç `/usr/local/bin/tahta-ayar` olarak kurulur, menüde yalnızca `etapadmin` hesabında görünür.

## Yeni pencere ve paneldeki tahta adı (2.8.0)

Pencere Kilit-Pano Kurulum ile aynı görünümde: solda menü (Kurulum, Listeler, Durum, Güncelleme, Sıfırla), işlem başlayınca adım listeli tam pencere ilerleme ekranı. İlerleme `--adim-isaret` ile betiğin yazdığı `@@ADIM` satırlarından izlenir. İşlevler ve betik parametreleri aynı.

Pencerede tahtanın **paneldeki adı** görünür. Kilitli tahtada `/etc/tahta-kilit/ayar.json`, kilitsizde `/var/lib/tahta-kurulum/panel-ad.json` okunur. Kilitsiz tahtaya adı panel (v2.30) ayrı imzalı belgeyle gönderir: `betikPaket/<okul>--<tahta>--ad`, gövde türü `betik-ad`. `--cek` imzayı, okulu, tahtayı ve zamanı denetler. Bilgisayar adı (hostname) ayrı bir ayardır, panel onu değiştirmez.

## Kilitsiz tahtada uzaktan ekran (2.30.0)

- Panelden "Yardım et" (gerçek ekran) ve "Arkada bağlan" (ayrı, görünmeyen masaüstü). Dinleyici imzalı `uzak` zilini `--uzak-iste` ile ayrı birimde işler, oturum `tahta-ayar-uzak.service` biriminde açık oturumun kullanıcısıyla çalışır.
- Electron tahtada bekleyen kilit paketinden (`/var/lib/tahta-kilit-depo`) gelir; paket yoksa bir kez USB kurulumu gerekir. Kod o pakette eskiyse siteden iner (`/var/lib/tahta-ayar-uzak/kod`), sürümü ve özeti imzalı istektedir. Arka masaüstü programları ilk kullanımda iner, sisteme kurulmaz.
- Tahtanın kutu anahtarı `/etc/tahta-ayar/uzak-kutu.json` (yalnız root). Oturum anahtarı bu kutuya kapatılarak gelir.
- Başka kilit uygulamasına dokunulmaz. Test: `sudo bash testler/uzak-ekran.sh <tahta-kilit paketi>`.

## Klasör simgeleri ve kurulumda düzen seçimi (2.29.0)

- Masaüstündeki "Gelen" ve "Öğretmen Dosyaları" klasörleri kendi simgeleriyle görünür. Simge masaüstü bilgisine yazılır, klasörün içi değişmez; öğretmenin seçtiği başka simgeye dokunulmaz. Test: `testler/klasor-simgesi.sh`.
- `TAHTA_DUZEN_SECIM=kilitli|sabit|pasif` ile kurulunca masaüstü düzeni modu yalnız bu tahta için ayarlanır (`/var/lib/tahta-kurulum/duzen-secim`). Panel bunu tahtanın özel ayarı olarak alır; panelden sonra gelen ayar geçerlidir.

## Yer imleri iki kutuda (2.28.0)

Listeler sayfasında her site bir satırdır: adı ve adresi ayrı kutuda, araya `|` yazılmaz. Adres `https://` olmadan yazılabilir, kaydederken eklenir. Adı ya da adresi eksik kutu kırmızı olur ve o site kaydedilmez. Betikteki `YER_IMLERI` biçimi (`Ad|Adres`) değişmedi.

## Pardus / ETAP güncellemesi (2.3.0, panelden 2.4.0)

"Pardus/ETAP güncellemelerini kur" adımı (`guncelle`) Pardus'un önerdiği gibi `apt full-upgrade` yapar: yeni paket isteyen güncellemeler (çekirdek, ETAP bileşenleri) de kurulur. Önce `apt-get -s full-upgrade` ile denenir. `lightdm`, `eta-*`, `pardus-*`, `xorg`, `python3`, `nodejs` gibi önemli bir paket kaldırılacaksa tam güncelleme yapılmaz, yalnız `upgrade` kurulur. Ayar dosyaları korunur (`--force-confold`). Yarım kalmış kurulum önce `dpkg --configure -a` ile bitirilir; Pardus Güncelleyici çalışıyorsa 5 dk beklenir. Flatpak uygulaması varsa onlar da güncellenir. Yeniden başlatma gerekirse yazılır.

Panelden (2.4.0): kilit yardımcısı `tahta-ayar --sistem-guncelle` çağırır. Yalnız bu adım çalışır, başka ayar karışmaz. JSON'da `islem: sistem-guncelle`, `paket_sayisi`, `yeniden_baslat` (`/var/run/reboot-required` var mı) bulunur. `--uygula` sistem güncellemesi yapmaz.

## Firefox ve okul ağının SSL denetimi (2.5.1)

MEB ağı HTTPS trafiğini kendi kök sertifikasıyla (`CN=fatihca`, ara sertifika `MEB-CERT-IZM`) yeniden imzalar. Firefox sistemin sertifika deposunu okumaz; profili yeniden oluşursa MEB dışı her sitede "MITM / HSTS" hatası verir. Firefox adımı artık `/usr/local/share/ca-certificates/` altındaki bütün `.crt` dosyalarını `policies.json` içine `Certificates.Install` olarak yazar (`ImportEnterpriseRoots: true` da açılır). Firefox her açılışta bunları profile kendisi ekler. Durum sekmesinde kök sertifika sayısı görünür.

## Kilitsiz okul: panelden uzaktan yönetim (2.5.0)

Kilit kurulmayan okulda betik ayarları panelden alır.

1. Panel → Tahtalar → **Betikli okul** → okulu seç → **Kurulum dosyası indir**. İnen `tahta-kurulum.sh` içinde `UZAK` bölümüne okul kimliği ve panelin açık anahtarı yazılmıştır (gizli değil).
2. Tahtada USB'den bu dosyayla **Kur** ("Aracı tahtaya kur" seçili). `/etc/tahta-ayar/uzak.json` yazılır (okul, anahtar, tahta kimliği) ve `tahta-ayar-cek.service` kurulur. Tahta adı verilirse panelde o ad görünür.
3. Panelde adımları, yer imlerini, "Sistemi güncelle"yi ve isteğe bağlı yeni betik dosyasını seçip **Gönder**: imzalı paket Firestore `betikPaket/<okul>` belgesine yazılır, paket sürümü bir artar.
4. Tahta her açılışta `tahta-ayar --cek` ile paketi bir kez okur. İmza (Ed25519, `openssl pkeyutl`) ve okul tutmazsa hiçbir şey yapılmaz. Sürüm yeniyse önce işaretlenir (`/var/lib/tahta-kurulum/uzak-surum`), sonra sırayla: betik sürümü (sha256, `bash -n`, `--saglik`; LISTELER ve UZAK korunur), yer imleri, ayar adımları, sistem güncellemesi. Sonuç `betikDurum/<okul>--<tahta>` belgesine yazılır; paket yeni değilse hiçbir şey yazılmaz. 2.17.0: yeni katılan tahta, katılmadan önce gönderilmiş paketin ayarlarını (adımlar, yer imleri, sistem güncellemesi, düzen, otomatik giriş) uygulamaz; yalnız içindeki yeni betiği alır. Kurulumda "Masaüstü düzeni" seçilmezse (`TAHTA_DUZENSIZ=1`) okulun düzeni de alınmaz.
5. Yeniden başlatma yapılmaz; gerekirse durumda `yenidenBaslat` görünür. Servis `Type=exec`: açılışı ve giriş ekranını bekletmez.

Kilit kurulunca (`--esitle`) servis kaldırılır, `--cek` çalışmaz; kilit kaldırılınca geri gelir. Test: `sudo bash testler/uzak-cek.sh` (digitalpano deposu yanında olmalı).

### Tek tahtaya paket (2.6.0)

Panelde Betikli → Tahtalar listesinde bir tahtanın **Bu tahtaya gönder…** düğmesi, aynı seçimlerle yalnız o tahtaya paket gönderir: `betikPaket/<okul>--<tahta>`, gövde türü `betik-tahta` (okul ve tahta kimliği imzalı gövdededir). Tahta açılışta önce okul paketini, sonra kendi paketini okur; ikisinin sürümü ayrı tutulur (`uzak-surum`, `uzak-tahta-surum`). İkisi aynı açılışta yeniyse önce okulunki uygulanır, çakışan ayarda tahtanınki kalır. Sonuçta `paket` okul paketi, `tahtaPaket` tahta paketi sürümüdür; Firestore kuralı `tahtaPaket` alanını tanımıyorsa (403) sonuç bu alan olmadan yeniden yazılır. Başka tahtanın ya da okul türündeki paket tahta yerine konursa uygulanmaz. Liste yalnız en az bir paketi uygulamış tahtaları gösterir: yeni tahtaya önce okul paketi gider.

## İki mod (2.2.0)

Mod kendiliğinden algılanır, sorulmaz.

| | Yönetilen | Tek başına |
|---|---|---|
| Ne zaman | `/opt/tahta-kilit` var (kilit kurulu) | Kilit yok |
| Kurulum | Panel (kilit yardımcısı) | USB'den arayüzle |
| Otomatik giriş | Kilidin `99-tahta-kilit.conf` dosyası. Betik `50-...` yazmaz, eskisini siler | Betiğin `50-tahta-otomatik-giris.conf` dosyası |
| Güncelleme | Yalnız panelden | USB'den yeni sürümle **Kur** |

Güncelleme zamanlayıcısı (`tahta-ayar-guncelle.timer`) ve açılış servisi iki modda da yok. Eski kurulumlarda ilk çalıştırmada silinir.

Kilit kurulunca ve kaldırılınca kilit `tahta-ayar --esitle` çağırır: kilit varken betiğin otomatik girişi silinir, kilit kalkınca (USB kurulumunda otomatik giriş seçildiyse) geri açılır. `--esitle=panel` ya da `=usb` kurulum yolunu da kaydeder. Durum ekranı modu ve kurulum yolunu gösterir.

## Panel yolu (makine okunur)

Kilidin root yardımcısı çağırır. Her komut tek satır JSON yazar: `sonuc` (`tamam` / `uyari` / `hata`), `yapilan`, `uyarilar`, `hatalar`. Sonuç `/var/lib/tahta-kurulum/son-uygulama.json` dosyasına da yazılır.

```bash
tahta-ayar --uygula [--adimlar=chrome,firefox,varsayilan,klasor,temizlik,saat]
tahta-ayar --yer-imleri='[{"ad":"EBA","url":"https://www.eba.gov.tr"}]'   # ya da =@dosya.json
tahta-ayar --durum            # salt okunur, root gerekmez
tahta-ayar --sifirla=betik    # tarayıcı ayarları; otomatik girişe ve araca dokunmaz
tahta-ayar --sifirla=fabrika  # yalnız panelin tek tahta, adı yazarak onaylı yolundan
tahta-ayar --esitle[=panel|usb]
```

Panel yolunda sistem güncellemesi (apt), otomatik giriş, araç kurulumu ve tahta adı (hostname) yapılmaz. Görünen ad kilitte değişir. Yer imleri: en çok 30, ad 1-60 karakter, adres yalnız `https://`, en çok 500 karakter. Liste kurulu araca kaydedilir, sonraki **Ayarları uygula** da onu kullanır.

Testler: `sudo bash testler/panel-modu.sh` (sahte kök), `sudo EVET=1 bash testler/sistem-mod-gecisi.sh` (yalnız atılabilir makinede, sistem dosyalarını değiştirir).
Kilitle birlikte: `bash testler/kapsayici/calistir.sh <tahta-kilit-kurulum-X.tar.gz>` (Docker, Debian 12: USB kurulumu, gerçek kilit kurulumu, panelden güncelleme, kilidi kaldırma).
VirtualBox ETAP 23.5: her adımdan sonra `sudo bash testler/vm-denetim.sh usb|kilit|olc|panel|kaldirildi`, sonunda `bash testler/vm-denetim.sh tablo`.

## Masaüstü düzeni (2.12.0)

Tahta Ayar > Masaüstü > "Bu düzeni kaydet": `ogretmen` masaüstündeki simge yerleri ve kısayollar (seçilirse görev çubuğu) `/var/lib/tahta-kurulum/masaustu-duzeni.json` dosyasına yazılır. `/etc/X11/Xsession.d/80tahta-duzen` her oturum açılışında, masaüstü başlamadan önce düzeni geri yükler. Öğretmen dosyaları silinmez. 2.13.0: panel kayıtlı düzeni alıp öteki tahtalara gönderir (`--duzen-al=@dosya`); yalnız simge adları ve yerleri gider, tahtada kurulu olmayan kısayol atlanır. Komutla: `--duzen=kaydet`, `--duzen=kaydet-cubuk`, `--duzen=sil`. Test (yalnız atılabilir makinede, gerçek Nemo ile): `sudo EVET=1 bash testler/masaustu-duzeni.sh`.

## Yayınlama (yayıncının bilgisayarında)

Gerekenler: `git`, `bash`, `openssl` 3 (Linux ya da Windows'ta Git Bash).

```bash
bash yayinla.sh --anahtar-uret   # yalnızca bir kez
bash yayinla.sh                  # tahta-kurulum.sh'i yeni sürüm olarak yayınla
bash yayinla.sh --kararliya-al   # deneme sürümünü tüm tahtalara aç
bash yayinla.sh --durdur         # acil durum: bütün güncellemeleri durdur
bash yayinla.sh --devam          # durdurulan güncellemeleri sürdür
```

Gizli anahtar `~/.tahta-ayar-anahtar/gizli.pem` dosyasında durur ve repoya asla girmez. Yedeğini al: kaybolursa tahtalar yeni sürüm kabul etmez.

## Parola

2.1.0'dan beri betik yönetici parolasını hiçbir yere kaydetmez. Arayüz parolayı yalnız bellekte tutar, betiğe standart girdiden verir (`--parola-stdin`).

2.0.x ve öncesi parolayı base64 olarak betik dosyasına yazıyordu. Bu izler `--kur` ve `--sifirla` sonunda kendiliğinden silinir. Elle:

```bash
sudo tahta-ayar --parola-izi   # denetim: çıkış 0 iz yok, 2 iz var
sudo tahta-ayar --temizle      # izleri sil, eski kurulu aracı 2.1.0 ile değiştir
```

Aracı kurmadan, yalnız komutla denetim (çıkış 1 = iz yok):

```bash
sudo grep -rlsIE "^ETAP_PAROLA_KAYIT='[^']+'" /usr/local/bin /usr/local/sbin /home /root /tmp /var/tmp /opt /srv /media /run/media; echo "çıkış: $?"
ls /tmp/tahta-p-* /tmp/tahta-kurulum.*.sh 2>/dev/null
```

`yayinla.sh` parola satırı dolu bir dosyayı yayınlamaz.

© 2026-2027 Mehmet Karadeniz

## Otomatik girişi aç / kapat (2.15.0)

Tahta Ayar > Sıfırla > Otomatik giriş, ya da panelde kilitsiz tahtanın ayrıntısı. Öteki ayarlar ve panel yönetimi değişmez, yeniden başlatınca geçerli olur. Kilitli tahtada kapalıdır (otomatik girişi kilit yönetir). Komutla: `--oto-giris=ac|kapat`; panel paketinde `otoGiris` alanı `--oto-giris-panel=ac|kapat` çağırır.
