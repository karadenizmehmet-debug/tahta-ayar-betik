#!/bin/bash
# Sağlık ölçümü ve takılma günlüğü sınaması (2.21.0): sahte /proc ile. Mehmet Karadeniz, 2026-2027
#   bash testler/saglik.sh
B="$(cd "$(dirname "$0")/.." && pwd)/tahta-kurulum.sh" exec python3 - <<'PY'
import json, os, re, shutil, signal, subprocess, sys, tempfile, time
B = os.environ["B"]; metin = open(B, encoding="utf-8").read()
D = tempfile.mkdtemp(); ARAC = D + "/tahta-saglik"
open(ARAC, "w").write(re.search(r"saglik_kod\(\) \{\n  cat <<'PY'\n(.*?)\nPY\n", metin, re.S).group(1))
gecen = kalan = 0
def dogrula(ad, kosul):
    global gecen, kalan
    gecen, kalan = gecen + bool(kosul), kalan + (not kosul); print("  [%s] %s" % ("OK" if kosul else "HATA", ad))
class Tahta:
    def __init__(s, acilis="a1", uptime=9000):
        s.kok = tempfile.mkdtemp(dir=D); s.proc = s.kok + "/proc"; s.c = [0] * 8; s.oom = 0; s.boot(acilis, uptime); s.mem(40); s.yaz("vmstat", "oom_kill 0\n"); s.yuk(0, 0)
        s.surec(10, "chrome", 900); s.surec(11, "Xorg", 80)
    def yaz(s, ad, m):
        y = s.proc + "/" + ad; os.makedirs(os.path.dirname(y), exist_ok=True); open(y + ".y", "w").write(m); os.replace(y + ".y", y)
    def boot(s, a, u=9000): s.yaz("sys/kernel/random/boot_id", a + "\n"); s.yaz("uptime", "%d.0 1.0\n" % u)
    def mem(s, yuzde): s.yaz("meminfo", "MemTotal: 4000000 kB\nMemAvailable: %d kB\nSwapTotal: 0 kB\nSwapFree: 0 kB\n" % (40000 * (100 - yuzde)))
    def yuk(s, cpu, disk, tik=100):
        s.c[0] += cpu * tik // 100; s.c[4] += disk * tik // 100; s.c[3] += (100 - cpu - disk) * tik // 100; s.yaz("stat", "cpu  " + " ".join(map(str, s.c)) + " 0 0\n")
    def surec(s, pid, ad, mb):
        s.yaz("%d/stat" % pid, "%d (%s) S " % (pid, ad) + " ".join(["0"] * 40)); s.yaz("%d/statm" % pid, "0 %d 0 0 0 0 0\n" % (mb * 256))
    def cevre(s, **k): return {**os.environ, "TAHTA_TEST_KOK": s.kok, "TAHTA_TEST_PROC": s.proc, "TAHTA_TEST_ARALIK": "0.1", "TAHTA_TEST_OZET": "10", "TAHTA_TEST_OLCUM": "0.2", **k}
    def ac(s): s.p = subprocess.Popen([sys.executable, ARAC, "izle"], env=s.cevre()); time.sleep(0.4)
    def kapat(s, sinyal=signal.SIGTERM): s.p.send_signal(sinyal); s.p.wait()
    def sur(s, sn, cpu=5, disk=0):
        son = time.time() + sn
        while time.time() < son: s.yuk(cpu, disk); time.sleep(0.02)
    def rapor(s): return json.loads(subprocess.run([sys.executable, ARAC, "olc"], env=s.cevre(), capture_output=True, text=True, check=True).stdout)
    def turler(s): return sorted(o["tur"] for o in s.rapor()["olaylar"])
print("== Olaylar ==")
t = Tahta(); t.ac(); t.sur(1.5); t.kapat()
dogrula("sakin tahtada olay yazılmaz, günlük özeti çıkar", t.turler() == [] and t.rapor()["gunler"][0]["bellek"] == 40)
t.ac(); t.mem(96); t.sur(0.6); t.mem(40); t.sur(1); t.kapat(); r = t.rapor()
dogrula("bellek dolması bir kez, programıyla yazılır", [o["tur"] for o in r["olaylar"]] == ["bellek"] and r["olaylar"][0]["en"] == 96 and r["olaylar"][0]["prog"][0]["ad"] == "Chrome" and "acik" not in r["olaylar"][0])
t = Tahta(); t.ac(); t.sur(0.8, 99); t.sur(1); t.kapat(); dogrula("işlemci yükü yazılır", t.turler() == ["islemci"])
t = Tahta(); t.ac(); t.sur(0.8, 5, 80); t.sur(1); t.kapat(); dogrula("disk beklemesi yazılır", t.turler() == ["disk"])
t = Tahta(uptime=60); t.ac(); t.sur(0.8, 99); t.kapat(); dogrula("açılıştaki yük sayılmaz", t.turler() == [])
t = Tahta(); t.ac(); t.yaz("vmstat", "oom_kill 2\n"); t.sur(0.5); t.kapat(); dogrula("bellek bitince kapanan program yazılır", t.turler() == ["kapatildi"])
t = Tahta(); t.ac(); t.p.send_signal(signal.SIGSTOP); time.sleep(11); t.p.send_signal(signal.SIGCONT); t.sur(0.5); t.kapat(); r = t.rapor()
dogrula("donma süresiyle yazılır", [o["tur"] for o in r["olaylar"]] == ["donma"] and 10 <= r["olaylar"][0]["en"] <= 12)
print("== Kapanma ==")
t = Tahta(); t.ac(); t.sur(0.5); t.kapat(signal.SIGKILL); t.ac(); t.kapat(); dogrula("servis çökmesi düzgün kapanmama sayılmaz", t.turler() == [])
t = Tahta(); t.ac(); t.mem(97); t.sur(0.5); t.kapat(signal.SIGKILL); t.mem(40); t.boot("a2"); t.ac(); t.kapat(); r = t.rapor()
dogrula("fişten çekilme ve o andaki bellek dolması kalır", t.turler() == ["ani", "bellek"] and [o for o in r["olaylar"] if o["tur"] == "bellek"][0].get("acik") == 1)
t = Tahta(); t.ac(); t.kapat(); t.boot("a2"); t.ac(); t.kapat(); dogrula("düzgün kapanış olay değildir", t.turler() == [])
t = Tahta(uptime=300); t.ac(); t.kapat(); t.ac(); t.kapat(); t.boot("a2"); t.ac(); t.sur(0.5); t.kapat(signal.SIGKILL); t.boot("a3"); t.ac(); a = t.rapor()["acilislar"]; t.kapat()
dogrula("açılış ve kapanışlar: servis yenilenmesi ayrı açılış değil, sonuncu açık", len(a) == 3 and a[0]["kap"] is None and a[1]["duzgun"] is False and a[2]["duzgun"] is True and abs(a[2]["kap"] - a[2]["ac"] - 300) < 5)
print("== Donma nedeni (2.27.0) ==")
def dondur(gunluk=None, mem=97, bekle=0.8):
    t = Tahta(); t.ac(); t.mem(mem); t.sur(bekle); t.kapat(signal.SIGKILL); t.mem(40); t.boot("a2")
    if gunluk is not None: os.makedirs(t.kok + "/komut", exist_ok=True); open(t.kok + "/komut/journalctl", "w").write(gunluk)
    t.ac(); t.sur(0.3); t.kapat(); return t, t.rapor()
S0 = "1798700000.1 t kernel: %s\n"
t, r = dondur("1798690000.0 t kernel: i915 GPU HANG: ecode 9\n" + S0 % "watchdog: BUG: soft lockup - CPU#1 stuck for 22s!" + "1798700005.2 t systemd-logind[700]: Power key pressed short.\n")
o = [x for x in r["olaylar"] if x["tur"] == "ani"]
dogrula("tek kayıtta son ölçüm, program ve neden; 10 dakikadan eski hata sayılmaz", len(o) == 1 and o[0]["olcu"]["bellek"] == 97 and o[0]["prog"][0]["ad"] == "Chrome" and o[0]["neden"] == ["kilitlenme", "guc"])
dogrula("kapanış saati son ölçümden, sonraki açılış bozulmaz", len(r["acilislar"]) == 2 and r["acilislar"][1]["duzgun"] is False and r["acilislar"][1]["kap"] >= o[0]["bas"] and r["acilislar"][0]["kap"] is None)
a = json.load(open(t.kok + "/var/log/tahta-saglik/ani.json"))["l"]; dogrula("düzgün kapanmama zamanları panel için yazılır", a == [o[0]["bas"]])
t, r = dondur(None, 40, 1.0); o = [x for x in r["olaylar"] if x["tur"] == "ani"]; dogrula("neden bulunmazsa alan yok, son ölçüm yine var", "neden" not in o[0] and o[0]["olcu"]["bellek"] == 40)
t = Tahta(); t.ac(); t.sur(1); t.kapat(signal.SIGKILL); open(t.kok + "/var/log/tahta-saglik/son.json", "w").write('{"b":"a1"'); t.boot("a2"); t.ac(); t.kapat(); dogrula("yarım kalan son ölçüm dosyası bozmaz", t.turler() == ["ani"])
print("== Python adları ==")
t = Tahta()
for i, c in enumerate(["/usr/local/lib/tahta-ayar/tahta-saglik\0izle", "/usr/share/pardus/pardus-ornek/src/Main.py", "-c\0gizli", "/home/ogretmen/odev-ali.py"]):
    t.surec(50 + i, "python3", 100); t.yaz("%d/cmdline" % (50 + i), "python3\0" + c + "\0")
adlar = {p["ad"]: p["adet"] for p in t.rapor()["prog"]}
dogrula("python3 gerçek adıyla; kişisel dosya adı ve komut yazılmaz", adlar.get("Sağlık günlüğü") == 1 and adlar.get("pardus-ornek") == 1 and adlar.get("Python programı") == 2 and "odev" not in str(adlar))
print("== Kayıt ==")
t = Tahta(); t.ac(); t.kapat()
g = t.kok + "/var/log/tahta-saglik"
for i in range(1, 13): open(g + "/2020-01-%02d.jsonl" % i, "w").write('{"z":1577900000,"k":"ozet"}\nyarım{"\n')
t.ac(); t.kapat(); dogrula("7 günden eskisi silinir, bozuk satır raporu bozmaz", len(os.listdir(g)) <= 8 and t.rapor()["izleniyor"])
r = Tahta().rapor(); dogrula("günlük yokken de ölçer", r["izleniyor"] is False and r["bellek"]["yuzde"] == 40 and r["ilk"] is None)
print("== Ek ölçümler (2.23.0) ==")
t = Tahta(); K0 = t.kok
def koy(y, m):
    os.makedirs(os.path.dirname(K0 + y), exist_ok=True); open(K0 + y, "w").write(m)
bos = t.rapor(); dogrula("hiçbir şey okunamayınca rapor yine gelir", bos["bellek"]["yuzde"] == 40 and bos["agKalite"] is None and bos["diskSaglik"] is None and bos["pardus"]["bekleyen"] is None)
koy("/komut/systemctl", "FinishTimestampMonotonic=95400000\n")
koy("/komut/systemd-analyze", "graphical.target @1min 32s\n└─lightdm.service @40s +51.2s\n  └─NetworkManager-wait-online.service @8s +31.050s\n    └─kisa.service @7s +900ms\n      └─uzun.service @1s +1min 2.5s\n")
koy("/proc/net/route", "Iface\tDestination\tGateway\tFlags\tRefCnt\tUse\tMetric\tMask\nenp3s0\t00000000\tC12E2A0A\t0003\t0\t0\t100\t00000000\n")
koy("/sys/class/net/enp3s0/speed", "100\n"); koy("/sys/class/net/enp3s0/statistics/rx_crc_errors", "7\n")
koy("/komut/ip", "2: enp3s0    inet 10.42.46.244/26 brd 10.42.46.255 scope global enp3s0\n")
koy("/komut/ping", "20 packets transmitted, 18 received, 10% packet loss, time 3800ms\nrtt min/avg/max/mdev = 0.4/1.25/9.0/1.1 ms\n")
koy("/komut/apt-get", "Inst a [1] (2)\nInst b (1)\nConf a\n"); koy("/komut/dpkg", "paket yarım\n"); koy("/etc/os-release", 'NAME=x\nPRETTY_NAME="Pardus 23.4"\n')
koy("/komut/journalctl", "chrome[812]: segfault at 0 ip 0\ntraps: cinnamon[90] trap int3 ip:1\nchrome[9]: segfault at 8\ni915 0000:00:02.0: [drm] GPU HANG: ecode 9\nusb 1-4: USB disconnect, device number 5\nusb 1-9: USB disconnect, device number 6\nusb 1-4: new full-speed USB device\n")
koy("/sys/devices/usb1/1-4/1-4:1.0/input/input7/event3/x", ""); koy("/sys/devices/usb1/1-4/1-4:1.0/input/input7/properties", "2\n"); koy("/sys/devices/usb1/1-4/1-4:1.0/input/input7/name", "Dokunmatik\n")
os.symlink("..", K0 + "/sys/devices/usb1/1-4/1-4:1.0/input/input7/event3/device"); os.makedirs(K0 + "/sys/class/input"); os.symlink(K0 + "/sys/devices/usb1/1-4/1-4:1.0/input/input7/event3", K0 + "/sys/class/input/event3")
koy("/sys/devices/system/cpu/cpu0/thermal_throttle/core_throttle_count", "3\n"); koy("/sys/devices/system/cpu/cpu1/thermal_throttle/core_throttle_count", "41\n")
for pid, ad, c, dri in ((60, "cinnamon", "cinnamon", 1), (61, "chrome", "chrome --type=gpu-process", 0), (62, "chrome", "chrome --type=renderer", 0), (63, "chrome", "chrome --type=renderer --extension-process", 0)):
    t.surec(pid, ad, 10); t.yaz("%d/comm" % pid, ad + "\n"); t.yaz("%d/cmdline" % pid, c); os.makedirs(t.proc + "/%d/fd" % pid); os.symlink("/dev/dri/renderD128" if dri else "/dev/null", t.proc + "/%d/fd/5" % pid)
r = t.rapor()
dogrula("açılış süresi ve geciktirenler", r["acilisSure"] == {"sn": 95, "yavas": [{"ad": "uzun", "sn": 62}, {"ad": "lightdm", "sn": 51}, {"ad": "NetworkManager-wait-online", "sn": 31}]})
dogrula("ağ: kablo hızı, kayıp, adres", r["agKalite"] == {"kablosuz": False, "hiz": 100, "hata": 7, "kayip": 10, "ms": 1.2, "adres": "10.42.46.244/26"} or r["agKalite"]["ms"] == 1.3)
dogrula("Pardus: bekleyen ve yarım paket", r["pardus"]["bekleyen"] == 2 and r["pardus"]["yarim"] is True and r["pardus"]["ad"] == "Pardus 23.4")
dogrula("çöken programlar ve ekran kartı", r["coken"] == [{"ad": "Chrome", "adet": 2}, {"ad": "Masaüstü (Cinnamon)", "adet": 1}] and r["ekranKarti"] == 1)
dogrula("dokunmatik ve yalnız onun kopması", r["dokunma"] == {"var": True, "ad": "Dokunmatik", "kopma": 1})
dogrula("grafik, sekme, ısınınca yavaşlama", r["grafik"]["masaustu"] is True and r["grafik"]["tarayici"] is False and r["sekme"] == 1 and r["kisilma"] == 41)
ns = {}; exec(open(ARAC).read().split('{"izle": izle')[0], ns)
b = bytearray(512)
for i, (k, d, h) in enumerate(((5, 100, 8), (9, 90, 21000), (197, 100, 2), (231, 88, 0))): b[2 + 12 * i], b[5 + 12 * i] = k, d; b[7 + 12 * i:13 + 12 * i] = h.to_bytes(6, "little")
b[511] = -sum(b) & 255; x = ns["smart_coz"](bytes(b))
dogrula("SMART tablosu çözülür, bozuk tablo atılır", x == {"yenidenAyrilan": 8, "bekleyen": 2, "okunamayan": 0, "kablo": 0, "saat": 21000, "omur": 88} and ns["smart_coz"](bytes(b[:511]) + b"\x01") is None)
print("== Soğutma testi, disk geçmişi, sıcaklık karşılaştırması (2.24.0) ==")
import threading
def isi_yaz(t, v): 
    y = t.kok + "/sys/class/hwmon/hwmon0"; os.makedirs(y, exist_ok=True); os.path.exists(y + "/name") or open(y + "/name", "w").write("coretemp\n"); open(y + "/temp1_input.y", "w").write(str(v * 1000)); os.replace(y + "/temp1_input.y", y + "/temp1_input")
def sogut(t, f):
    # f(geçen sn) -> sıcaklık; sahte tahta: 0,8 sn boş (4 x 0,2), 2,8 sn yük, 1 sn soğuma
    dur, b = threading.Event(), time.time()
    def dongu():
        while not dur.is_set(): isi_yaz(t, f(time.time() - b)); t.yuk(5, 0); time.sleep(0.03)
    isi_yaz(t, f(0)); h = threading.Thread(target=dongu); h.start()
    r = subprocess.run([sys.executable, ARAC, "sogut"], env=t.cevre(TAHTA_TEST_SOGUT="2.8,1,0.2"), capture_output=True, text=True).stdout; dur.set(); h.join(); return json.loads(r)
t = Tahta(); r = sogut(t, lambda s: 40 if s < 1.3 or s > 4.2 else 72)
dogrula("macun belirtisi: hemen fırlar, hemen düşer", r["durum"] == "tamam" and r["bas"] == 40 and r["en"] == 72 and r["ilk3"] == 32 and r["dus3"] == 32 and not r["durdu"])
r = sogut(t, lambda s: round(40 + min(45, max(0, s - 1) * 16))); dogrula("yavaş ısınma ayrılır", r["ilk3"] < 25 and r["en"] >= 75 and r["dus3"] < 10)
b = time.time(); r = sogut(t, lambda s: 40 if s < 1 else 93); dogrula("90 derecede kendini durdurur", r["durdu"] and r["sn"] < 1.5)
dogrula("sıcak tahtada ve algılayıcısız tahtada başlamaz", sogut(t, lambda s: 78)["durum"] == "sicak" and json.loads(subprocess.run([sys.executable, ARAC, "sogut"], env=Tahta().cevre(TAHTA_TEST_SOGUT="1,1,0.1"), capture_output=True, text=True).stdout)["durum"] == "algilayici-yok")
dogrula("test bitince yük süreci kalmaz", subprocess.run(["pgrep", "-f", ARAC + " sogut"], capture_output=True).returncode == 1)
ns["DIZIN"] = D + "/gec"; os.makedirs(D + "/gec"); S = lambda n: {"yenidenAyrilan": n, "bekleyen": 0, "okunamayan": 0}
json.dump([["2020-01-01", 11], ["2020-02-01", 11]], open(D + "/gec/disk.json", "w")); x = ns["disk_gecmisi"](S(11)); z = ns["disk_gecmisi"](S(14))
dogrula("disk sayacının artışı görülür", x["ilk"] == x["simdi"] == 11 and x["onceki"] is None and z == {"ilkGun": "2020-01-01", "ilk": 11, "simdi": 14, "onceki": 11, "degisti": time.strftime("%Y-%m-%d")} and ns["disk_gecmisi"]()["simdi"] == 14)
l = [{"k": "ozet", "c": 5, "s": 40 + i} for i in range(5)] + [{"k": "ozet", "c": 60, "s": 70}] * 3 + [{"k": "ozet", "c": 5}]
dogrula("boştaki ve yükteki olağan sıcaklık", ns["isi_yuk"](l) == {"bos": 42, "yuk": 70} and ns["isi_yuk"]([]) == {"bos": None, "yuk": None})
print("== Tahta takıldı, gece, fan, bellek modülü, Pardus sayımı (2.25.0) ==")
t = Tahta(); t.ac(); t.mem(88); t.sur(0.6, 70); f0 = t.kok + "/run/tahta-saglik/takildi"
dogrula("istek dosyasını öğretmen yazabilir, klasörü değiştiremez", os.stat(f0).st_mode & 0o777 == 0o666 and os.stat(os.path.dirname(f0)).st_mode & 0o777 == 0o755)
for _ in range(3): open(f0, "w").write("."); t.sur(0.3)
t.kapat(); b = [o for o in t.rapor()["olaylar"] if o["tur"] == "bildirim"]
dogrula("düğme: son dakikaların durumu yazılır, üst üste basma tek kayıt", len(b) == 1 and b[0]["olcu"]["bellek"] == 88 and b[0]["olcu"]["cpu"] >= 60 and b[0]["prog"][0]["ad"] == "Chrome")
p = json.load(open(t.kok + "/var/log/tahta-saglik/bildirim.json"))
dogrula("son bildirim panel uyarısı için ayrı dosyaya yazılır (2.26.0)", p["bellek"] == 88 and p["cpu"] >= 60 and type(p["cpu"]) is int and time.time() - p["z"] < 60)
gz = lambda gun, saat: {"k": "ozet", "z": int(time.mktime((*time.localtime(time.time() - gun * 86400)[:3], saat, 0, 0, 0, 0, -1)))}
dogrula("gece açık kalma: gece başına bir sayılır", ns["gece_acik"]([gz(1, 2), gz(1, 3), gz(2, 3), gz(3, 10), gz(20, 3)]) == 2)
t = Tahta(); h = t.kok + "/sys/class/hwmon/hwmon1"; os.makedirs(h); open(h + "/fan1_input", "w").write("1450\n"); open(h + "/fan2_input", "w").write("0\n")
def modul(i, n, uzun=0):
    y = t.kok + "/sys/firmware/dmi/entries/17-%d" % i; os.makedirs(y); b = bytearray(40); b[12:14] = n.to_bytes(2, "little"); b[28:32] = uzun.to_bytes(4, "little"); open(y + "/raw", "wb").write(b)
modul(0, 4096); modul(1, 0); modul(2, 0x7FFF, 32768); r = t.rapor()
dogrula("fan ve bellek modülleri okunur", r["fan"] == [1450, 0] and r["ram"] == {"moduller": [32768, 4096], "yuva": 3} and Tahta().rapor()["fan"] is None)
os.makedirs(t.kok + "/komut"); open(t.kok + "/komut/apt-get", "w").write("Inst a (1)\nInst b (1)\n"); os.makedirs(t.kok + "/var/lib/apt/lists")
subprocess.run([sys.executable, ARAC, "pardus"], env=t.cevre(), check=True); p = json.load(open(t.kok + "/var/log/tahta-saglik/pardus.json"))
dogrula("Pardus sayımı dosyaya yazılır", p["bekleyen"] == 2 and p["yarim"] is False and time.time() - p["z"] < 5)
print("== Parola politikası ==")
f = re.search(r"(parola_politikasi_ekle\(\) \{\n.*?\nPY\n\})", metin, re.S).group(1)
K = D + "/pol"; os.makedirs(K + "/c"); os.makedirs(K + "/f"); os.makedirs(K + "/g")
json.dump({"HomepageLocation": "x", "ManagedBookmarks": [{"name": "Eğitim"}]}, open(K + "/c/t.json", "w")); json.dump({"policies": {"ExtensionSettings": {"uBlock0@raymondhill.net": {}}}}, open(K + "/f/policies.json", "w"))
baska = '{"policies": {"Homepage": 1}}'; open(K + "/g/policies.json", "w").write(baska)
kos = lambda: subprocess.run(["bash", "-c", f + "\nKOK='%s' CHROME_DIZINLERI='/c /yok' CHROME_DOSYA=t.json FIREFOX_DOSYALARI='/f/policies.json /g/policies.json' ; parola_politikasi_ekle" % K], capture_output=True, text=True).stdout
ilk, iki = kos(), kos(); c = json.load(open(K + "/c/t.json")); x = json.load(open(K + "/f/policies.json"))["policies"]
dogrula("Chrome: parola ve hesap eşitleme kapanır, eski ayar kalır", c["PasswordManagerEnabled"] is False and c["SyncDisabled"] is True and c["BrowserSignin"] == 0 and c["ManagedBookmarks"][0]["name"] == "Eğitim")
dogrula("Firefox: parola kapanır; bizim olmayan dosyaya dokunulmaz", x["PasswordManagerEnabled"] is False and open(K + "/g/policies.json").read() == baska)
dogrula("ikinci çalıştırma yazmaz, olmayan dosya oluşmaz", ilk.count("[OK]") == 2 and iki == "" and not os.path.exists(K + "/yok"))
shutil.rmtree(D); print("\n%d geçti, %d kaldı" % (gecen, kalan)); sys.exit(kalan > 0)
PY
