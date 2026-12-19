<div align="center">

<img src="assets/icon/wallet_mark.png" alt="Dompetku Logo" width="96" />

# Dompetku

**Aplikasi pencatat keuangan pribadi yang ringan, modern, dan 100% offline.**  
Tanpa login, tanpa server, tanpa iklan — semua data tersimpan aman di HP Anda.

[![Download Dompetku APK](https://img.shields.io/badge/Download_APK-Dompetku.apk_(Android)-3B82F6?style=for-the-badge&logo=android&logoColor=white)](https://github.com/wilid123/dompetku/releases/latest/download/Dompetku.apk)

![Platform](https://img.shields.io/badge/Platform-Android_(arm64)-16A34A?style=flat-square)
![Offline](https://img.shields.io/badge/100%25-Offline-6366F1?style=flat-square)
![Ukuran](https://img.shields.io/badge/Ukuran-~10%20MB-0EA5E9?style=flat-square)

</div>

---

## Cara Download & Install di HP Android

1. **Download APK** — Tap tombol biru **Download APK** di atas (atau buka [halaman Releases](https://github.com/wilid123/dompetku/releases/latest)) langsung dari browser HP Anda. Tidak perlu login GitHub dan tidak perlu ekstrak ZIP.
2. **Buka File** — Setelah selesai mengunduh, tap notifikasi unduhan atau buka file **`Dompetku.apk`** di folder **Download**.
3. **Install** — Tap **Install**.
   - Jika muncul permintaan izin *Install unknown apps / Sumber tidak dikenal*, tap **Pengaturan (Settings)** → aktifkan **Izinkan dari sumber ini**, lalu kembali dan tap **Install**.
   - Jika muncul peringatan **Google Play Protect** *(wajar karena di-install langsung dari GitHub, bukan Play Store)*, tap **Selengkapnya (More details)** → **Tetap install (Install anyway)**.
4. **Update Versi Baru** — Cukup download & install `Dompetku.apk` terbaru menimpa aplikasi lama; seluruh catatan keuangan Anda **tetap aman** dan tidak terhapus.

---

## Fitur Utama

- **[Quick Scan](QUICK_SCAN.md)** — Pilih nominal dari gambar bukti pembayaran di Chrome atau Android. Versi Android juga menyediakan tombol melayang opsional.
- **Buku Kas Modern & Saldo Berjalan** — Riwayat transaksi dikelompokkan per hari dengan kolom **Tanggal · Terima · Bayar** lengkap dengan saldo berjalan di setiap transaksi, ditambah filter **Semua · Harian · Mingguan · Bulanan · Tahunan**.
- **Catat Cepat (Terima & Bayar)** — Tombol *fixed* di atas footer, chip nominal cepat (`+10rb`, `+25rb`, `+50rb`, `+100rb`), **Kalkulator Cepat**, tombol **Simpan & Lanjut**, serta lampiran **foto bukti tagihan** (kamera/galeri).
- **Rincian Barang Otomatis** — Tambahkan daftar belanja/penjualan (nama barang, qty, satuan, harga) untuk menghitung total otomatis dan mengisi catatan multi-baris secara rapi.
- **Kalender Interaktif** — Kalender bulanan (mulai Senin) dengan penanda hijau/merah; klik tanggal mana saja untuk melihat transaksi pada hari tersebut.
- **Tagihan Rutin** — Daftar tagihan mingguan/bulanan/tahunan dengan hitung mundur jatuh tempo dan tombol **Tandai Lunas**.
- **Anggaran & Hutang/Piutang** — Batas anggaran bulanan per kategori dengan progress bar, serta pencatatan hutang/piutang beserta cicilannya.
- **Laporan & Export PDF / Excel** — Filter periode (termasuk rentang custom), jenis transaksi, dan metode pembayaran; grafik donat per kategori; export langsung ke **PDF** dan **Excel (.xlsx)**.
- **Backup & Restore ZIP** — Cadangkan dan pulihkan database beserta foto bukti secara offline kapan saja.
- **Personalisasi** — Upload foto profil sendiri, ubah nama, mode Terang/Gelap, serta kelola kategori (nama, ikon, warna) dan metode pembayaran.

---

## Teknologi

- **Framework:** Flutter 3.41.6 (Dart, Material 3)
- **Database:** SQLite (`sqflite`) di Android/iOS · `localStorage` (`shared_preferences`) di Web
- **Kalender & Grafik:** `table_calendar`, `fl_chart`
- **Export & Backup:** `pdf`, `excel`, `archive`, `share_plus`, `file_picker`

## Struktur Folder

```text
lib/
├── main.dart                  # Entry point & navigasi 5 tab (FloatingPillNav)
├── app/
│   ├── app_state.dart         # State global (tema, tab aktif, profil & foto)
│   └── theme.dart             # Design system (soft blue, pastel, pill)
├── core/
│   ├── format.dart            # Format Rupiah, angka ringkas, tanggal Indonesia
│   └── period.dart            # Kalkulasi periode harian/mingguan/bulanan/tahunan
├── data/
│   ├── database.dart          # Skema SQLite, migrasi & warna kategori semantik
│   ├── models.dart            # Model entitas & kalkulasi ringkasan
│   ├── repository.dart        # Akses data lintas platform (SQLite & Web)
│   └── web_store.dart         # Penyimpanan persisten untuk Web
├── features/
│   ├── home/                  # Beranda (Kartu Saldo, menu cepat & Buku Kas)
│   ├── transaction/           # Form Terima/Bayar, Rincian Barang, Kalkulator & Detail
│   ├── calendar/              # Kalender per tanggal
│   ├── bills/                 # Tagihan rutin
│   ├── report/                # Laporan & export PDF/Excel
│   └── more/                  # Anggaran, Hutang/Piutang, Kelola Kategori/Metode, Pengaturan
├── services/                  # Export PDF/Excel, Backup ZIP, File Saver
└── widgets/                   # Komponen UI reusable, UserAvatar & ReceiptImage
```

## Untuk Developer

```powershell
# Install dependensi
flutter pub get

# Preview di Chrome (Web)
flutter run -d chrome

# Jalankan di HP / Emulator Android
flutter run

# Analisis & unit test
flutter analyze
flutter test
```

Workflow [`.github/workflows/build-apk.yml`](.github/workflows/build-apk.yml) otomatis membangun **`Dompetku.apk`** (`android-arm64`) dan memperbarui halaman [Releases](https://github.com/wilid123/dompetku/releases/latest) saat tag versi seperti `v1.1.0` dikirim.
