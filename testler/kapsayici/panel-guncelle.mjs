// Mehmet Karadeniz, 2026-2027 — kapsayıcıda kilidin kurulu yardımcı kodu ile panelden betik güncellemesi (ayar-guncelle yolu).
import { readFileSync } from 'node:fs'
import { createHash } from 'node:crypto'
const K = '/opt/tahta-kilit/kaynak/'
const { anahtarUret, imzala } = await import(K + 'shared/imza.js')
const { yollar } = await import(K + 'yardimci/yollar.js')
const { betikYonetici } = await import(K + 'yardimci/betik.js')
const p = anahtarUret(), dosya = process.argv[2], b = readFileSync(dosya)
const m = imzala({ t: 'betik-paket', surum: process.argv[3], sha256: createHash('sha256').update(b).digest('hex'), boyut: b.length }, p.gizli)
const y = yollar('/')
const bt = betikYonetici({ y, panelAcik: p.acik })
const r = await bt.paketKur({ manifesto: m, dosya })
console.log(JSON.stringify({ paket: r, durum: await bt.durum() }))
