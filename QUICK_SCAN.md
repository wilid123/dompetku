# Quick Scan

## Catat dari gambar

1. Di Beranda, ketuk ikon pemindai di antara **Terima** dan **Bayar**. Pilih bukti transfer dari galeri. Di Chrome, jalankan ulang `flutter run -d chrome` setelah memperbarui kode agar halaman memuat skrip OCR.
2. Ketuk angka yang ditandai pada gambar atau pilih nominal dari daftar di bawah. Bila bukti memuat harga voucher, pastikan kamu memilih nominal transaksi.
3. Jika angkanya keliru, pilih **Pilih area manual**, tarik kotak mengelilingi nominal, lalu ketuk **Baca area**. Geser kotak untuk memindahkannya atau tarik kotak baru dari luar seleksi. **Ketik sendiri** selalu tersedia.
4. Periksa jumlah, pilih **Terima** atau **Bayar**, dan tulis catatan. Memilih catatan sebelumnya dapat mengisi kategori berdasarkan riwayat terbaru.
5. Buka **Rincian lainnya** untuk mengubah kategori, metode, tanggal, jam, dan lampiran. Pilihan awal memakai waktu saat ini. Pilih **GoPay** atau **ShopeePay** bila sesuai. Metode baru ditambahkan ke daftar ketika dipakai untuk menyimpan transaksi.
6. Tekan **Simpan** sekali. Menutup form sebelum menyimpan membatalkan pencatatan.

Quick Scan membaca angka. Pengguna menentukan nominal, jenis, dan tujuan transaksi. Gambar yang sama masih bisa dicatat dua kali. Periksa buku kas sebelum mengulang pemindaian.

## Tombol melayang di Android

1. Buka **Lainnya → Quick Scan**, aktifkan **Tombol melayang**, lalu berikan izin tampil di atas aplikasi lain untuk Dompetku. Kembali ke Dompetku dan periksa tombol pengaturan. Ukuran, opasitas, dan posisi dapat disesuaikan.
2. Buka bukti pembayaran yang sudah selesai. Tombol disembunyikan saat Dompetku di depan. Ketuk tombol di luar Dompetku, setujui dialog Android, lalu pilih aplikasi yang memuat bukti jika pilihan tersebut tersedia. Jangan memindai saat PIN atau data rahasia terlihat.
3. Android mengambil satu gambar. Jika **Pilih area terlebih dahulu** aktif, pilih area dan nominal secara manual. Jika tidak, popup mengutamakan nominal dengan teks paling tinggi. Periksa angka, isi catatan, pilih **Terima** atau **Bayar**, lalu tekan **Simpan**. Popup menutup setelah berhasil menyimpan. Metode pembayaran memakai **E-Wallet**. Popup tidak melampirkan gambar.
4. Tahan tombol untuk menu cepat, termasuk pencatatan manual. Tarik ke tanda silang untuk mematikan. Kamu juga dapat menambahkan ubin **Quick Scan** melalui menu edit panel setelan cepat Android untuk menyalakan atau mematikan tombol.

Android meminta persetujuan untuk setiap sesi. Jika aplikasi tujuan menyembunyikan tombol atau memblokir tangkapan layar, gunakan gambar bukti yang diizinkan dari galeri atau catat manual. Setelah sistem menghentikan layanan atau HP dimulai ulang, aktifkan kembali tombol bila dibutuhkan.

## Privasi dan penyimpanan

- OCR diproses di perangkat dengan Tesseract.js di web dan ML Kit di Android. Aset OCR web ada di `web/ocr/` dan harus ikut diunggah ke GitHub.
- **Pilih area terlebih dahulu** membatasi bagian gambar yang dikirim ke OCR. Android tetap mengambil satu gambar sebelum pengguna dapat memilih area.
- **Lampirkan gambar lengkap** nonaktif secara default. Bila diaktifkan, seluruh gambar tersimpan bersama transaksi, termasuk bagian di luar seleksi. Lampiran dapat memenuhi penyimpanan lokal browser. Jika gagal menyimpan, coba tanpa lampiran.

## Uji APK dari GitHub Actions

Cadangkan data penting dari **Lainnya** sebelum mengganti instalasi. Workflow **Build Android APK** membuat APK arm64 setiap kali ada push ke `main` atau `master`. Tunggu pekerjaan berhasil, kemudian ambil `Dompetku.apk` dari Releases. Jangan hapus aplikasi lama jika instalasi pembaruan gagal sebelum data dicadangkan.

- Uji dari galeri dahulu menggunakan contoh GoPay gelap dan ShopeePay terang. Periksa pilihan nominal, catatan, metode, dan hasil di buku kas.
- Batalkan dialog tangkapan layar dan pastikan tidak ada transaksi baru. Ulangi dan setujui. Pastikan indikator berbagi layar berhenti setelah gambar diambil.
- Uji menahan, memindahkan, dan mematikan tombol. Coba mode seleksi manual serta input tanpa OCR.
- Jika bermasalah, buka **Lainnya → Quick Scan → Salin status diagnostik**. Sertakan langkah yang gagal dan model HP. Status ini hanya berisi informasi teknis, tanpa nominal, nama, atau foto.
