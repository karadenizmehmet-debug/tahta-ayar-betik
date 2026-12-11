# Tahta Ayar

Pardus / ETAP akıllı tahtalar için kurulum sonrası ayar aracı (`tahta-kurulum.sh`). Tarayıcı ayarları, yer imleri, otomatik giriş, Öğretmen Dosyaları klasörü, sıfırlama ve kendini güncelleme.

## Tahtaya elle kurulum

1. `https://karadenizmehmet-debug.github.io/tahta-ayar-betik/indir/tahta-kurulum.sh` dosyasını indir (ya da USB'den kopyala).
2. `bash tahta-kurulum.sh` ile arayüzü aç.
3. Yetki gereken ilk işlemde `etapadmin` parolası sorulur. Parola hiçbir dosyaya yazılmaz, pencere kapanınca unutulur.
4. "Aracı tahtaya kur, otomatik güncellemeyi aç" seçiliyken **Kur**'a bas. Araç `/usr/local/bin/tahta-ayar` olarak kurulur, menüde yalnızca `etapadmin` hesabında görünür.

## Kendini güncelleme

- Kurulu araç açılıştan 10 dakika sonra ve günde bir kez `surum.json` dosyasına bakar. Her tahta 6 saate kadar rastgele bekler, böylece yeni sürüm bütün tahtalara aynı anda gitmez.
- Yeni sürüm yalnızca imzası doğrulanırsa, sözdizimi ve sağlık denetiminden geçerse kurulur. Eski sürüm `.yedek` olarak kalır.
- Yayınlarken seçilen ayar grupları tahta yeniden açılırken, giriş ekranından önce uygulanır. Sistem güncellemesi ve sıfırlama hiçbir zaman otomatik değildir.
- Kanal arayüzün Güncelleme sekmesinden seçilir: **Kararlı** (tüm tahtalar) ya da **Deneme**.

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
