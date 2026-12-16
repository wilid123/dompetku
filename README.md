# Dompetku

Aplikasi mobile pencatat keuangan pribadi yang ringan, modern, dan **100% offline** (tanpa login/server). Dibangun dengan Flutter untuk Android (serta mendukung preview di Web).

## Fitur Utama

- **Catat Terima & Bayar** — input nominal dengan pemisah ribuan otomatis, pilih kategori, metode pembayaran (Tunai, Transfer, QRIS, E-Wallet, Kartu), tanggal/waktu, catatan, dan lampiran foto bukti tagihan (kamera/galeri).
- **Ringkasan 4 Periode** — tampilan **Harian, Mingguan (mulai Senin), Bulanan, dan Tahunan** lengkap dengan grafik batang pemasukan vs pengeluaran.
- **Kalender Interaktif** — kalender bulanan dengan indikator titik hijau/merah; klik tanggal untuk melihat seluruh catatan keuangan pada hari tersebut.
- **Tagihan Rutin** — daftar tagihan mingguan/bulanan/tahunan dengan hitung mundur jatuh tempo dan tombol **Tandai Lunas** yang otomatis mencatat transaksi dan memajukan jadwal berikutnya.
- **Anggaran & Hutang/Piutang** — batas anggaran bulanan per kategori dengan progress bar, serta pencatatan hutang/piutang beserta cicilan.
- **Laporan & Export PDF / Excel** — filter periode (termasuk rentang custom), jenis transaksi, dan metode pembayaran; grafik donat per kategori; export langsung ke **PDF** dan **Excel (.xlsx)**.
- **Backup & Restore ZIP** — simpan dan pulihkan database beserta foto bukti secara offline.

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
│   ├── app_state.dart         # State global (tema, tab aktif, nama pengguna)
│   └── theme.dart             # Design system (soft blue, pastel, pill)
├── core/
│   ├── format.dart            # Format Rupiah, angka ringkas, tanggal Indonesia
│   └── period.dart            # Kalkulasi periode harian/mingguan/bulanan/tahunan
├── data/
│   ├── database.dart          # Skema SQLite & data kategori/metode bawaan
│   ├── models.dart            # Model entitas & kalkulasi ringkasan
│   ├── repository.dart        # Akses data lintas platform (SQLite & Web)
│   └── web_store.dart         # Penyimpanan persisten untuk Web
├── features/
│   ├── home/                  # Beranda
│   ├── transaction/           # Form Terima/Bayar & Detail transaksi
│   ├── calendar/              # Kalender per tanggal
│   ├── bills/                 # Tagihan rutin
│   ├── report/                # Laporan & export
│   └── more/                  # Anggaran, Hutang/Piutang, Pengaturan
├── services/                  # Export PDF/Excel, Backup ZIP, File Saver
└── widgets/                   # Komponen UI reusable & penampil foto bukti
```

## Cara Menjalankan

```powershell
# Install dependensi
flutter pub get

# Jalankan di Chrome (Web)
flutter run -d chrome

# Jalankan di HP / Emulator Android
flutter run

# Jalankan analisis & unit test
flutter analyze
flutter test
```

## Build APK Otomatis (GitHub Actions)

Workflow [`.github/workflows/build-apk.yml`](.github/workflows/build-apk.yml) otomatis membangun **`Dompetku.apk`** (`android-arm64`, ±10 MB) setiap kali ada push ke branch `main`. File APK dapat diunduh melalui tab **Actions → Summary → Artifacts → `Dompetku-APK`**.
