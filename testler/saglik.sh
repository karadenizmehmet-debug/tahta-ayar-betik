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
