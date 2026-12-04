# Tahta Ayar

Pardus / ETAP akıllı tahtalar için kurulum sonrası ayar aracı (`tahta-kurulum.sh`). Tarayıcı ayarları, yer imleri, otomatik giriş, Öğretmen Dosyaları klasörü, sıfırlama ve kendini güncelleme.

## Tahtaya elle kurulum

1. `https://karadenizmehmet-debug.github.io/tahta-ayar-betik/indir/tahta-kurulum.sh` dosyasını indir (ya da USB'den kopyala).
2. `bash tahta-kurulum.sh` ile arayüzü aç.
3. İlk işlemde `etapadmin` parolası bir kez sorulur ve betiğe kaydedilir.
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

Repodaki `tahta-kurulum.sh` dosyasında parola satırı her zaman `ETAP_PAROLA_KAYIT=''` olmalıdır. `yayinla.sh` parolalı bir dosyayı yayınlamaz.

© 2026-2027 Mehmet Karadeniz
