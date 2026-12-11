#!/bin/bash
# Tahta Ayar + Kilit-Pano · Debian 12 kapsayıcısında mod geçişi (Aşama 6)
# © 2026-2027 Mehmet Karadeniz
# Kullanım: bash testler/kapsayici/calistir.sh <tahta-kilit-kurulum-X.tar.gz>
# Kilit paketi: tahta-kilit deposunda tools/kurulum-paketle.js ile üretilir (deneme panel anahtarı yeter).
# Akış: 2.0.x zamanlayıcı kalıntısı -> ogretmen hesabından USB kurulumu (parola stdin'den, su + sudo)
#       -> gerçek kilit kur.sh -> kilidin kodu ile imzalı betik paketi (panel yolu) -> kaldir.sh.
# Sınırlar: systemd yok (systemctl taklidi .wants bağlantılarıyla), sudo taklidi (yalnız -S/-v/-k),
#           Electron kitaplıkları yok (kur.sh'deki yardımcı Node 22 ile çalışır), ekran ve otomatik oturum yok.
#           Bunlar VirtualBox'ta testler/vm-denetim.sh ile denenir.
set -eu
PAKET="$(readlink -f "${1:?kilit kurulum paketi (.tar.gz) gerekli}")"
D="$(cd "$(dirname "$0")" && pwd)"; BETIK="$(cd "$D/../.." && pwd)"
USB="$(mktemp -d)"; trap 'rm -rf "$USB"; docker rm -f tahta-a6 >/dev/null 2>&1 || true' EXIT
tar -xzf "$PAKET" -C "$USB"
docker build -q -t etap-taklit "$D" >/dev/null
docker rm -f tahta-a6 >/dev/null 2>&1 || true
docker run --name tahta-a6 -v "$BETIK":/betik:ro -v "$USB":/usb:ro -v "$D":/testkod:ro etap-taklit bash /testkod/mod-gecisi.sh
