# MacOs Audio Mixer

Volume mixer ala Windows buat macOS 14.2 ke atas. Klik ikon fader di menu bar: tiap aplikasi yang lagi bunyi
punya fader, tombol bisu, dan pilihan output sendiri. Tanpa driver tambahan.

## Pasang
1. Unduh `MacOs-Audio-Mixer.zip` dari halaman [rilis terbaru](https://github.com/CRYPTPIKS/macos-audio-mixer/releases/latest), lalu buka zip-nya.
2. Pindahin app-nya ke folder **Applications**.
3. App ini nggak ditandatangani akun Apple berbayar, jadi macOS bakal nahan waktu pertama dibuka. Buka
   **Pengaturan Sistem → Privasi & Keamanan → Tetap Buka**.
4. Klik **Kasih izin** di jendela mixer, lalu izinin Rekaman Audio Sistem.

## Ganti tampilan
Klik ikon gerigi di jendela mixer, lalu pilih salah satu dari 6 tampilan. Pilihannya diingat. Di **Hi-fi retro**,
kenopnya diputar dengan geser naik/turun. Di semua tampilan, klik dua kali = balik ke 100%.

## Update
Buka ikon gerigi → **Cek update**. Kalau ada versi baru, klik **Update**: app-nya diunduh dari GitHub, diperiksa, diganti,
lalu kebuka lagi sendiri. App juga ngecek sendiri waktu dibuka, dan ikon gerigi dikasih titik merah kalau ada yang baru.
App-nya harus ada di folder Applications.

## Build sendiri
```bash
xcode-select --install      # sekali aja
scripts/build-app.sh
open "build/MacOs Audio Mixer.app"
```
Tes: `swift test` (butuh Xcode).

## Perlu tahu
- Aplikasi yang fadernya belum disentuh nggak diproses sama sekali. Begitu diubah, suaranya lewat mixer dan
  telat sedikit.
- Fader hilang 10 detik setelah aplikasinya diam. Pengaturannya diingat selama mixer jalan; belum disimpan
  setelah ditutup (Tahap 3).
- Waktu aplikasi yang udah diatur mulai bunyi lagi, suara aslinya bisa kedengeran sekejap sebelum mixer ngambil alih.
- Master = volume & output utama macOS; ganti output di situ sama dengan ganti di Pengaturan Suara. Aplikasi yang dikirim ke output lain nggak ikut Master.
- Izin audio harusnya nggak ditanya lagi habis update. Kalau udah diizinin tapi tetap hening, hapus lalu tambahin
  lagi app-nya di Pengaturan Sistem → Privasi & Keamanan → Rekaman Layar & Audio Sistem.
- Keluar dari mixer = semua suara balik normal.
