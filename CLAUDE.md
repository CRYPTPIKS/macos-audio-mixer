# CLAUDE.md — peta kode MacOs Audio Mixer

App menu bar pribadi Rafa: volume, bisu, dan output per aplikasi, ala Volume Mixer Windows. Swift/SwiftUI + SwiftPM
(tanpa proyek Xcode), Core Audio Process Tap (macOS 14.2+), tanpa driver virtual, tanpa sandbox.

## Aturan proyek
- Teks UI, pesan error, komentar: bahasa Indonesia santai. Buka PR, jangan merge tanpa oke Rafa. TANPA fitur preset.
- Logika murni di `MixerCore` (tanpa Core Audio, dites). Kode thread audio di `MixerDSP` (C): jangan ada alokasi,
  lock, atau log di sana.
- Jalur per aplikasi: `CATapDescription` (`.mutedWhenTapped`) → aggregate device privat (output + tap) → IOProc →
  gain. Aplikasi yang belum diubah JANGAN di-tap (hemat, tanpa telat, dan aman kalau izin belum ada).
- Tanpa izin, tap ngasih hening, jadi jangan bikin jalur sebelum `AudioPermission.status()` oke. Cek izin & "proses
  penanggung jawab" (Safari/WebKit) pakai fungsi privat lewat dlsym; harus tetap jalan kalau fungsinya hilang.
- Jalur dilepas 10 detik setelah aplikasi diam: IO yang nyala terus bikin Mac nggak bisa tidur.
- Listener Core Audio pakai fungsi C, bukan block (block dari Swift nggak bisa dicabut).
- Semua state `AudioEngine` cuma disentuh di `queue`-nya; UI dapat `MixerSnapshot` di main thread.
- 6 tampilan (`Theme`): warna, kaca, konsol, hifi, led, ringkas. File tema cuma ngegambar `Channel`; logika & gestur
  tetap di `MixerModel`/`Controls`, jadi fitur baru otomatis ada di semua tema. rawValue `Theme` jangan diganti
  (kesimpan di UserDefaults `tampilan`).
- Versi satu sumber: `Sources/MixerCore/AppInfo.swift`. Naikin versi = tulis juga bagiannya di `CHANGELOG.md` (dicek CI).
- Update: merge ke main dengan versi baru → CI bikin rilis GitHub `vX.Y.Z` → app baca `releases/latest`. Sebelum app lama
  diganti: SHA-256 dari GitHub, bundle ID, versi, dan tanda tangan harus cocok (`UpdateInstaller`). Jangan ganti nama
  aset `MacOs-Audio-Mixer.zip` atau bundle ID.
- Tanda tangan ad-hoc pakai syarat identitas = bundle ID (`build-app.sh`), biar izin audio nggak ilang tiap update.
  Konsekuensinya app lain yang ngaku bundle ID sama bisa numpang izin itu; diterima karena nggak ada akun Apple berbayar.
- Tahapan (satu PR per tahap): 1 fader + routing satu output (v0.1) → 2 multi-output + level meter → 3 ingat
  pengaturan, perangkat colok/cabut, jalan saat login, kompensasi lag Bluetooth.

## Peta folder
```
Sources/MixerCore/        AppOwner (proses → aplikasi), ActiveApps (muncul/hilang), Routing (jalur apa yang harus ada),
                          Volume (posisi fader → gain), AppVersion, Theme (daftar tampilan), IconColor (warna khas ikon), AppInfo
Sources/MixerDSP/         render + IOProc (C)
Sources/MixerUpdate/      Release (urai JSON GitHub), UpdateClient (cek & unduh), UpdateInstaller (periksa & ganti app)
Sources/MacOsAudioMixer/  main, MixerModel (state UI), UpdateModel, Potret (gambar tampilan data contoh)
  Audio/                  HAL (properti), ProcessScanner, SystemOutput (perangkat + Master), AudioPermission,
                          TapRoute (satu jalur), AudioEngine (pantau + atur jalur)
  Tampilan/               MixerPanel (ikon menu bar + jendela), MixerView, SettingsView (pilih tampilan), UpdateSection,
                          Channel (data satu kolom), Controls (fader/kenop, bisu, output: dipakai semua tema)
  Tampilan/Tema/          ThemeBody (susunan + warna dasar tiap tema), satu file *Strip/Row per tema
Resources/                Info.plist, AppIcon.svg + AppIcon-kecil.svg (sumber logo; yang kecil buat ≤ 64 px) → AppIcon.icns
scripts/                  build-app.sh (bikin .app + tanda tangan ad-hoc), catatan-rilis.sh (ambil dari CHANGELOG.md)
```

## Perintah
```bash
swift test
scripts/build-app.sh
"build/MacOs Audio Mixer.app/Contents/MacOS/MacOsAudioMixer" --potret build/potret
```
CI `build-mac.yml` (macos-15) ngejalanin tiganya. `--potret` juga gagal kalau ukuran jendela nggak pas sama isinya. Suara beneran cuma bisa diuji di Mac Rafa.
