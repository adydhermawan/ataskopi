# Implementation Plan: Aplikasi Kasir AtasKopi

Terakhir diperbarui: 12 November 2026
Status: Backend POS dan app kasir sudah live di prod sejak 12 November 2026. Sebagian fitur wajib belum dibuat (lihat bagian 2). Tes hardware (Fase 0) dan pilot di outlet belum punya hasil tercatat.

## 1. Tujuan

Aplikasi kasir Android untuk outlet yang ramai, dengan tiga target utama:

1. **Input order sangat cepat.** Order 2–3 item selesai di bawah 15 detik.
2. **Order online masuk ke app yang sama.** Kasir dan bar cukup memantau satu antrian.
3. **Struk foto selfie.** Customer dapat print foto yang layak diposting, sebagai awareness di media sosial.

Input suara hanya dikerjakan kalau lolos tes di outlet. Kalau malah menambah salah input, fitur ini tidak dibuat.

## 2. Status saat ini

Hasil membandingkan plan ini dengan kode per 12 November 2026. Fitur yang tercatat "sudah ada" terbukti ada di kode, tetapi belum semuanya dites di outlet.

### Sudah live

- **Backend:** semua endpoint POS, model data baru, dan perbaikan backend di bagian 7, kecuali yang tercatat belum.
- **App kasir** (`ataskopi_pos/`), versi release diinstal di S10, mengarah ke `https://ataskopi.dady.my.id`.
- **Menu terbaru** sudah disinkronkan ke prod lewat `ataskopi_admin/scripts/sync-menu.ts`.

### Belum dibuat

| Fitur | Kondisi sekarang | Prioritas |
|---|---|---|
| Void dengan alasan | Endpoint ada, app belum punya tombol dan belum memanggilnya | Tinggi |
| Refund dengan metode dan alasan | Endpoint ada, app belum memakai | Tinggi |
| Tandai menu habis dari HP | Endpoint ada, app hanya menampilkan menu yang sudah habis | Tinggi |
| Laporan ringkas di HP per metode bayar dan per kasir | Belum ada | Tinggi |
| Voucher dan poin saat transaksi | Baru ada diskon manual berupa nominal | Sedang |
| Form harga ShopeeFood dan Grab di admin | Tabel, API, dan app siap, tetapi harga belum bisa diisi. Tabel di prod masih kosong | Sedang |
| Toggle auto-pause order online di admin | Aturan dan heartbeat POS sudah jalan, tetapi `posAutoPauseEnabled` tidak bisa dinyalakan dari mana pun | Sedang |
| Halaman admin untuk shift, void, refund, dan audit log | Data tersimpan, belum ada tampilan | Sedang |
| Tombol undo di alur utama | Belum ada | Rendah |
| Pengingat pickup terjadwal | Jam ambil tampil di kartu order, tanpa pengingat | Rendah |
| Bonus poin kalau customer tag IG | Belum ada, aturannya juga belum ditentukan | Rendah |

### Baru sebagian

| Fitur | Yang sudah | Yang kurang |
|---|---|---|
| Pencarian nama panggilan | Pencarian fuzzy, "kopsu" dan "kps" menemukan Kopsu Atas Aren | Daftar alias, misalnya "kopi susu" |
| Status printer | Notifikasi saat print gagal dengan tombol print ulang | Indikator koneksi yang selalu terlihat |
| Diskon | Diskon manual per order | Voucher dan poin |

## 3. Keputusan yang sudah final

| Topik | Keputusan |
|---|---|
| Perangkat | Samsung S10 sebagai HP kasir, printer Bluetooth portable 58mm yang sudah ada |
| Skala | 1 outlet berjalan, data tetap mendukung multi-outlet |
| Stasiun produksi | Hanya bar, tidak ada dapur |
| Pajak | Belum diterapkan. POS mengikuti `taxEnabled`, tanpa baris pajak saat nonaktif |
| Waktu bayar | Boleh di awal atau di akhir. Cetak struk tidak mewajibkan lunas |
| Order online | Kasir tap Terima untuk print dan mulai proses |
| Customer walk-in | Nomor HP tidak wajib, nama saja cukup |
| Kanal ojol | Harga ShopeeFood dan Grab berbeda dari harga outlet |
| Pembayaran walk-in | Tunai dan QRIS statis outlet |
| Otorisasi | Kasir boleh void, refund, dan diskon sendiri, tanpa PIN supervisor |
| Rilis | Kasir dan selfie rilis bersamaan di HP yang sama |

## 4. Arsitektur

App Flutter terpisah di `ataskopi_pos/`. Backend tetap `ataskopi_admin` dengan endpoint khusus POS di `/api/pos/*`.

```text
App POS (Flutter, S10)
├── Database lokal: menu, keranjang, shift, order, antrian sync
├── Printer Bluetooth 58mm
├── Kamera selfie: foto tidak di-upload
└── Sync ke backend
        │
        ▼
Next.js API (ataskopi_admin) ──▶ PostgreSQL
        ▲
        │
App customer dan live board web
```

Alasan utama:

- **Flutter:** stack-nya sudah ada di repo dan bisa mengakses printer Bluetooth serta kamera.
- **App terpisah:** izin dan jadwal rilisnya tidak mengganggu app customer.
- **Offline-first:** order walk-in tersimpan di HP dulu, struk langsung keluar, lalu sync berjalan di background.

Live board web tetap dipertahankan sebagai cadangan.

## 5. Scope fitur

Tanda: ✅ sudah ada, 🟡 sebagian, ⬜ belum.

### Wajib untuk rilis

**Alur transaksi**

- ✅ Grid menu satu layar, urut menu terlaris
- ✅ Tap sekali untuk menambah item dengan opsi default
- ✅ Tahan tile untuk mengubah opsi, topping, dan catatan
- 🟡 Pencarian menu dengan nama panggilan: fuzzy sudah ada, alias belum
- ✅ Open bill: "Bayar nanti" dan "Simpan, sisanya nanti"
- ✅ Pembayaran tunai dengan tombol Uang Pas, 50rb, dan 100rb
- ✅ Pembayaran QRIS statis dengan konfirmasi manual oleh kasir
- ✅ Split payment berdasarkan nominal
- ✅ Struk belum lunas diberi tanda "BELUM LUNAS"
- ✅ Cetak ulang struk

**Koreksi transaksi**

- ⬜ Void dengan alasan wajib
- ⬜ Refund dengan metode dan alasan wajib
- 🟡 Diskon manual sudah ada, voucher dan poin belum
- 🟡 Koreksi mencatat kasir dan waktu di server, tetapi belum bisa dilakukan dari app

**Operasional**

- ✅ Login PIN per kasir
- ✅ Buka dan tutup shift dengan modal awal, kas masuk-keluar, dan selisih kas
- ⬜ Laporan ringkas di HP: penjualan hari ini per metode bayar dan per kasir
- ⬜ Tandai menu habis per outlet dari HP
- ✅ Indikator online/offline dan jumlah order belum sync
- 🟡 Status printer: notifikasi gagal dan print ulang sudah ada, indikator koneksi belum

**Order online dan kanal**

- ✅ Tab Online dengan suara, getar, dan badge
- ✅ Antrian gabungan untuk order kasir dan order online
- ✅ Pause Online per outlet
- 🟡 Input manual order ShopeeFood dan Grab sudah ada, harga per kanal belum bisa diisi dari admin

**Selfie**

- ✅ Ambil foto dari HP kasir
- ✅ Strip berisi foto, frame AtasKopi, akun IG/TikTok, nomor antrian, dan rincian order
- ✅ Struk biasa kalau customer tidak mau foto
- ✅ Mode rush untuk mematikan selfie saat outlet kewalahan

### Di luar scope rilis pertama

- QRIS dinamis dan payment gateway
- Split bill per item
- Struk digital via WhatsApp
- Kitchen display terpisah
- Integrasi otomatis GoFood, GrabFood, dan ShopeeFood
- Stok potong otomatis per resep
- Denah meja visual

## 6. Aturan supaya input tetap cepat

- ✅ Alur utama hanya **tap menu, bayar, selesai**.
- ✅ Fitur tambahan disembunyikan di tahan-tile atau menu Lainnya.
- ⬜ Tidak ada dialog konfirmasi di alur utama, tetapi ada tombol undo beberapa detik. Undo belum dibuat.
- ✅ Keranjang tersimpan otomatis kalau app crash atau HP mati.
- ✅ Tombol Bayar anti double-tap, dan `clientOrderId` mencegah order tersimpan dua kali.
- ✅ Tutup shift diblok kalau masih ada order belum sync.
- Update app dilakukan bertahap di luar jam operasional.

## 7. Alur utama

### Order walk-in

1. Kasir memilih menu dan mengisi nama kalau perlu.
2. Order disimpan di HP dan mendapat nomor antrian, misalnya `A-047`.
3. Tiket bar ter-print, lalu minuman mulai dibuat.
4. Customer membayar sekarang atau nanti.
5. Customer selfie kalau mau.
6. Strip atau struk biasa ter-print.
7. Order sync ke server di background.

### Order online

1. Order masuk dari app customer dan HP kasir berbunyi.
2. Kasir tap **Terima**. Kalau belum lunas, kasir mengikuti aturan pembayaran order tersebut.
3. Order pindah ke `preparing` dan tiket ter-print dengan nomor seperti `O-012`.
4. Tiket menampilkan meja untuk dine-in, jam ambil untuk pickup, atau alamat untuk delivery.
5. Kasir mengubah status sampai selesai. Customer tetap mendapat notifikasi dan poin.

Pickup terjadwal menampilkan jam ambil di kartu order. Pengingat menjelang jam ambil belum dibuat.

### Internet putus

- Order walk-in tetap berjalan.
- Order online tidak bisa masuk karena datang lewat server.
- POS menampilkan banner merah yang jelas.
- Outlet otomatis ditandai tutup untuk order online kalau POS lama tidak terhubung. **Belum aktif:** heartbeat dan aturannya sudah ada, tetapi `posAutoPauseEnabled` belum bisa dinyalakan dari admin.

## 8. Pekerjaan backend

### Masalah yang harus dibereskan

| Masalah | Status |
|---|---|
| Order tercatat atas nama user login, sehingga poin bisa masuk ke kasir | ✅ Order walk-in memakai user sistem `walk-in` |
| Nomor order bisa dobel | 🟡 Penomoran atomik lewat `order_counters` sudah jalan. Unique constraint di `orders.order_number` belum ada |
| Status bayar selalu `pending` saat order dibuat | ✅ POS mengirim pembayaran saat sync |
| Belum ada API update status | ✅ `PATCH /api/pos/orders/:id/status` lewat service bersama |
| Aturan "harus lunas dulu" hanya ada di UI web | ✅ Dipindah ke server; order kasir boleh bayar belakangan |
| Pengecekan izin di-comment di `actions/orders.ts` | 🟡 Update status dan pembayaran sudah dicek. Izin lihat order (baris 10) masih di-comment |
| Nama status tidak konsisten: `on_delivery` dan `on_the_way` | ✅ Disatukan di `lib/order-status.ts` |
| Menu habis per outlet tidak dicek saat order | ✅ `OutletProduct.isAvailable` dicek di `/api/orders` |
| Toggle mode order berlaku global | ✅ Pause Online per outlet (`outlets.online_orders_paused`) |
| Tabel `orders` belum punya index | ✅ Index outlet + status dan outlet + waktu update |
| `/api/upload` tidak mengecek auth dan menghasilkan URL publik | ⬜ Belum ada auth. Selfie tidak memakai endpoint ini |

### Perubahan data (sudah di prod)

**Tambahan pada `Order`:** `source`, `channel`, `clientOrderId` (unik), `queueNumber`, `cashierId`, `shiftId`, `posRevision`, serta kolom void (`voidedAt`, `voidedBy`, `voidReason`).

**Tambahan pada `Outlet`:** `onlineOrdersPaused`, `posAutoPauseEnabled`, `posLastSeenAt`.

**Model baru:** `OrderPayment`, `OrderRefund`, `Shift`, `ShiftCashMovement`, `ProductChannelPrice`, `OrderCounter`, `AuditLog`.

### Endpoint POS

| Endpoint | Fungsi | Dipakai app |
|---|---|---|
| `GET /api/pos/catalog` | Menu, opsi, harga kanal, status habis, dan heartbeat POS | ✅ |
| `POST /api/pos/orders/sync` | Kirim order baru dan perubahan, aman diulang | ✅ |
| `GET /api/pos/inbox?since=` | Perubahan order online terbaru, polling 5 detik | ✅ |
| `PATCH /api/pos/orders/:id/status` | Ubah status order | ✅ |
| `POST /api/pos/orders/:id/payments` | Catat pembayaran | ✅ |
| `POST /api/pos/shifts`, `PATCH /api/pos/shifts/:id` | Buka dan tutup shift | ✅ |
| `POST /api/pos/shifts/:id/cash-movements` | Kas masuk dan keluar | ✅ |
| `PATCH /api/pos/outlet/online` | Pause Online | ✅ |
| `POST /api/pos/orders/:id/void` | Void order | ⬜ |
| `POST /api/pos/orders/:id/refund` | Refund order | ⬜ |
| `PATCH /api/pos/products/:id/availability` | Tandai menu habis | ⬜ |
| `GET /api/pos/customers` | Cari customer | ⬜ |

Supabase Realtime belum dipakai supaya data order tidak terbuka ke HP lewat aturan akses yang salah.

Kalau web dan POS menerima order yang sama, server hanya menerima update pertama. Tiket hanya di-print oleh perangkat yang berhasil.

### Aturan deploy schema

Build Vercel menjalankan `prisma db push` **tanpa** `--accept-data-loss`, dan ini disengaja. Perubahan schema yang memicu peringatan Prisma, misalnya unique index baru pada tabel berisi data, akan membuat build gagal. Langkahnya:

1. Backup DB prod.
2. Buat SQL dengan `prisma migrate diff --from-url <prod> --to-schema-datamodel prisma/schema.prisma --script`.
3. Pastikan SQL-nya hanya menambah, lalu jalankan dalam satu transaksi (`psql -1 -v ON_ERROR_STOP=1`).
4. Deploy. `db push` akan menemukan schema sudah sesuai.

Unique constraint `orders.order_number` nanti perlu lewat langkah ini, setelah dipastikan tidak ada nomor dobel di data lama.

## 9. Selfie

### Alur

Selfie tidak menahan produksi. Tiket bar keluar lebih dulu, sehingga minuman sudah dibuat saat customer berfoto.

### Teknis (sudah dibuat)

- Lebar foto 384 dot untuk kertas 58mm
- Foto diubah ke hitam-putih dengan dithering Atkinson
- Strip dikirim lewat antrian print yang sama dengan tiket dan struk, dengan jeda sobek antar-cetakan
- Ketahanan printer murah saat menerima gambar besar perlu dibuktikan di tes Fase 0

### Privasi (sudah dibuat)

- Foto hanya dibuat kalau customer setuju.
- Foto diproses di HP, di-print, lalu file-nya dihapus.
- Foto tidak di-upload ke server.

### Supaya diposting

- ✅ Frame dengan akun IG/TikTok
- ⬜ Caption lucu acak
- ⬜ Bonus poin kalau customer tag outlet, dengan aturan yang ditentukan sebelum rilis

## 10. Voice

Voice tidak masuk build utama sampai lolos tes.

**Tes 1–2 hari:** rekam 50 order saat jam ramai, lalu cocokkan hasilnya dengan daftar menu dan nama panggilan.

**Syarat lanjut:**

- Minimal 90% order benar tanpa diedit
- Total waktunya lebih cepat dari tap

Kalau lolos, voice hanya mengisi keranjang dan tidak boleh otomatis membayar.

## 11. Tahapan development

| Fase | Pekerjaan | Status |
|---|---|---|
| **0. Tes hardware** | Tes `ataskopi_pos_spike` di S10 dan printer | Hasil belum tercatat |
| **1. Backend POS** | Perbaikan bagian 8, model data, endpoint, dan tes | Selesai dan live, sisa unique nomor order, auth upload, dan izin lihat order |
| **2. App kasir** | Semua fitur wajib selain selfie | Sebagian besar selesai, sisa daftar di bagian 2 |
| **3. Selfie** | Kamera, frame, strip, mode rush, dan antrian print | Selesai di kode, belum dites di outlet |
| **4. Pilot dan rilis** | Jam sepi, lalu jam ramai, dengan cara lama sebagai cadangan | Belum mulai |

### Urutan kerja berikutnya

1. **Fitur kasir harian:** void, refund, tandai menu habis, dan laporan harian di HP. Backend untuk empat fitur ini sudah siap, kecuali laporan.
2. **Admin:** form harga ShopeeFood/Grab, toggle auto-pause, dan halaman shift/void/refund.
3. **Tes Fase 0** di S10 dan printer, lalu catat hasilnya di bagian 13.
4. **Pilot:** jam sepi dulu, lalu jam ramai.
5. **Sisanya:** voucher dan poin, undo, alias menu, indikator printer, pengingat pickup, unique nomor order, dan auth upload.

### Kriteria lolos Fase 0

- Satu strip selesai maksimal 15 detik
- Wajah jelas dikenali
- 10 strip berturut-turut berjalan lancar tanpa gagal atau printer kepanasan

Kalau gagal, opsinya:

1. Kecilkan foto ke tinggi 4 cm.
2. Matikan foto saat ramai lewat mode rush.
3. Tambah printer khusus foto.

### Kriteria lolos pilot

Satu minggu tanpa order hilang atau selisih kas.

## 12. Risiko utama

| Risiko | Mitigasi |
|---|---|
| Satu printer 58mm menjadi bottleneck | Ukur di Fase 0, tiket bar diprioritaskan, dan mode rush tersedia |
| Baterai atau koneksi printer putus saat ramai | Notifikasi gagal dan print ulang sudah ada. Indikator koneksi belum. Charger selalu terpasang saat shift |
| QRIS statis rawan bukti bayar palsu | Kasir mengecek notifikasi masuk, bukan hanya layar customer |
| Selisih POS dan dashboard | Laporan memakai data order yang sama, dan shift tidak bisa ditutup sebelum sync selesai |
| Order hilang saat offline | Order tersimpan lokal dan `clientOrderId` membuat sync aman diulang |
| Order online tidak terlihat saat POS offline | Banner offline sudah ada. Auto-pause belum aktif sampai toggle admin dibuat |
| Kasir salah input tanpa bisa koreksi | Void dan refund belum ada di app. Sementara koreksi dilakukan lewat admin web |
| Schema baru menggagalkan deploy | Ikuti aturan deploy schema di bagian 8 |

## 13. Yang masih perlu dipastikan

- [ ] Hasil tes Fase 0: waktu print, kualitas foto, dan stabilitas printer
- [ ] Setting `taxEnabled` di admin prod sudah nonaktif. Default database aktif, dan kode order memakai 11% saat aktif
- [ ] Order ojol dicatat sebagai nilai kotor atau bersih setelah komisi
- [ ] Harga ShopeeFood dan Grab per produk
- [ ] Definisi final "kasir bisa menentukan": saat ini berarti kasir boleh void, refund, dan diskon tanpa persetujuan orang lain
- [ ] Akun kasir di prod perlu dihubungkan ke outlet atau tidak. Saat ini `outlet_id` kosong dan tetap jalan karena hanya ada satu outlet
- [ ] Desain caption dan aturan bonus poin tag IG
