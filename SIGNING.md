# Pembaruan APK Dompetku

## Rilis berikutnya

Kunci sudah dikonfigurasi di GitHub Actions Secrets. Jangan membuat ulang kunci. Salinan lokal ada di `$HOME/Dompetku-Signing/dompetku.p12` dan sandi di `password.dpapi` yang terikat ke akun Windows pada komputer ini. Simpan cadangan kunci dan kata sandi di tempat aman sebelum berpindah komputer. Untuk memindahkan kata sandi ke pengelola kata sandi, jalankan perintah berikut di sesi pribadi dengan riwayat dan sinkronisasi clipboard dinonaktifkan, lalu bersihkan clipboard.

```powershell
$secure = Get-Content "$HOME/Dompetku-Signing/password.dpapi" | ConvertTo-SecureString
([System.Net.NetworkCredential]::new('', $secure)).Password | Set-Clipboard
```

Naikkan versi dan nomor build di `pubspec.yaml`, misalnya `1.1.1+111`. Commit dan push ke main, lalu buat tag yang cocok dengan versi tersebut dan kirim ke GitHub. Contoh berikut untuk versi 1.1.1.

```powershell
git tag v1.1.1
git push origin refs/tags/v1.1.1
```

Setiap tag versi baru membuat rilis terpisah tanpa mengganti APK rilis sebelumnya.

Untuk build rilis lokal, atur variabel lingkungan `DOMPETKU_STORE_FILE` ke lokasi absolut file p12 dan `DOMPETKU_STORE_PASSWORD` ke kata sandinya. Gunakan nomor build yang dikoordinasikan dengan GitHub Actions. Untuk pengujian biasa, gunakan build debug di perangkat terpisah.

## Memindahkan transaksi dari APK lama

1. Buka **Lainnya → Backup Data (ZIP)** di HP. Simpan ZIP di luar folder aplikasi dan salin ke komputer pribadi. Pastikan ZIP bisa dibuka, berisi `dompetku.db` yang tidak kosong dan foto bukti yang diperlukan di `bukti/`. Jika ragu, uji pemulihan di perangkat lain dahulu.
2. Coba pasang APK rilis baru langsung. Jika tanda tangan berbeda dan kunci lama hilang, hapus versi lama hanya setelah cadangan terverifikasi dan APK pengganti siap.
3. Setelah instalasi bersih, buka **Lainnya → Restore dari Backup**, pilih ZIP, lalu periksa saldo, transaksi dan lampiran. Pemulihan menggantikan database lokal.
4. Untuk pembaruan berikutnya, buka APK baru dan pilih **Update**. Pertahankan ID aplikasi `com.wildan.dompetku` dan kunci yang sama.
