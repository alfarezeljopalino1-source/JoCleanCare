# Product Requirements Document: JoCleanCare

## 1. Gambaran Produk

### 1.1 Visi Produk
Platform layanan kebersihan on-demand yang menghubungkan pengguna dengan petugas kebersihan profesional. Dibangun dengan Flutter untuk pengalaman mobile lintas platform.

### 1.2 Permasalahan
- Pemesanan layanan kebersihan manual tidak efisien
- Tidak ada transparansi harga
- Sulit melacak kredensial dan ulasan petugas kebersihan
- Proses pembayaran tidak jelas
- Konflik jadwal sering terjadi

### 1.3 Target Pengguna
- **Primer**: Pemilik rumah, penyewa yang membutuhkan layanan kebersihan rutin/satu kali
- **Sekunder**: Pemilik usaha kecil, pengelola properti
- **Penyedia Layanan**: Petugas kebersihan individu, perusahaan kebersihan

## 2. Fitur Utama

### 2.1 Fitur Pengguna

#### Autentikasi
- Registrasi nomor telepon/email
- Verifikasi OTP
- Login sosial media (Google, Apple)
- Manajemen profil (nama, alamat, metode pembayaran)

#### Pencarian Layanan
- Kategori layanan:
  - Kebersihan rumah umum
  - Pembersihan mendalam (deep cleaning)
  - Kebersihan pindahan rumah
  - Kebersihan kantor
  - Khusus (karpet, jendela, dll.)
- Detail layanan: deskripsi, durasi, harga
- Opsi paket (satu kali, mingguan, dua mingguan, bulanan)

#### Alur Pemesanan
1. Pilih jenis layanan
2. Pilih tanggal dan slot waktu
3. Tambahkan detail properti (ukuran, ruangan, kebutuhan khusus)
4. Lihat estimasi harga
5. Pilih petugas kebersihan (atau penugasan otomatis)
6. Konfirmasi pemesanan

#### Pemilihan Petugas Kebersihan
- Lihat profil petugas:
  - Foto, nama, rating
  - Tahun pengalaman
  - Ulasan dan rating
  - Layanan yang telah diselesaikan
  - Sertifikasi/lencana verifikasi latar belakang
- Filter berdasarkan rating, pengalaman, ketersediaan
- Favoritkan petugas untuk pemesanan ulang

#### Penjadwalan
- Tampilan kalender slot tersedia
- Setup pemesanan berulang
- Opsi reschedule/batal (dengan kebijakan)
- Dukungan multi alamat

#### Pembayaran
- Metode pembayaran dalam aplikasi:
  - Kartu kredit/debit
  - Dompet digital (GoPay, OVO, Dana)
  - Transfer bank
- Tampilan rincian harga
- Penerapan kode promo
- Riwayat pembayaran
- Pembuatan struk

#### Pelacakan & Komunikasi
- Status pemesanan real-time:
  - Dikonfirmasi
  - Petugas dalam perjalanan
  - Sedang berlangsung
  - Selesai
- Lokasi petugas secara langsung (selama jendela layanan)
- Chat dalam aplikasi dengan petugas
- Notifikasi push untuk update status

#### Ulasan & Rating
- Beri rating layanan (1-5 bintang)
- Ulasan tertulis
- Upload foto (sebelum/sesudah)
- Opsi tip

#### Dukungan
- Pusat bantuan/FAQ
- Chat dukungan dalam aplikasi
- Pelaporan masalah
- Permintaan pengembalian dana

### 2.2 Fitur Petugas Kebersihan

#### Registrasi & Onboarding
- Pembuatan profil:
  - Info personal
  - Verifikasi identitas
  - Persetujuan pemeriksaan latar belakang
  - Area layanan
  - Jenis layanan yang tersedia
- Upload dokumen (sertifikat, lisensi)
- Alur persetujuan

#### Manajemen Pekerjaan
- Lihat pekerjaan tersedia
- Terima/tolak pemesanan
- Atur kalender ketersediaan
- Blokir tanggal

#### Navigasi
- Tampilan alamat pekerjaan
- Integrasi navigasi GPS
- Check-in/check-out di lokasi

#### Penghasilan
- Dashboard menampilkan:
  - Penghasilan harian/mingguan/bulanan
  - Pembayaran pending
  - Pekerjaan selesai
- Penarikan ke rekening bank
- Riwayat transaksi

#### Metrik Kinerja
- Tampilan rating dan ulasan
- Statistik penyelesaian pekerjaan
- Pelacakan waktu respons

### 2.3 Fitur Admin (Dashboard Web)

#### Manajemen Pengguna
- Lihat/cari pengguna
- Manajemen status akun
- Log aktivitas pengguna

#### Manajemen Petugas Kebersihan
- Review dan persetujuan aplikasi
- Status verifikasi
- Monitoring kinerja
- Suspend/ban akun

#### Konfigurasi Layanan
- Tambah/edit jenis layanan
- Manajemen harga
- Setup area layanan

#### Manajemen Pemesanan
- Lihat semua pemesanan
- Tangani sengketa
- Pembuatan pemesanan manual
- Proses pengembalian dana

#### Analitik
- Laporan pendapatan
- Metrik pertumbuhan pengguna
- Popularitas layanan
- Peringkat kinerja petugas
- Peta panas geografis

#### Manajemen Konten
- Edit FAQ
- Pengiriman notifikasi push
- Pembuatan kode promo

## 3. Kebutuhan Teknis

### 3.1 Platform
- Flutter 3.x
- Target: iOS 13+, Android 8+
- Desain responsif untuk tablet

### 3.2 Arsitektur
- Pola Clean Architecture
- State management: Riverpod/Bloc
- Dependency injection
- Struktur folder berbasis fitur

### 3.3 Integrasi Backend
- RESTful API / GraphQL
- WebSocket untuk update real-time
- Autentikasi: JWT
- Upload file untuk foto/dokumen

### 3.4 Layanan Pihak Ketiga
- Maps: Google Maps API / Mapbox
- Notifikasi: Firebase Cloud Messaging
- Analitik: Firebase Analytics / Mixpanel
- Crash reporting: Sentry / Firebase Crashlytics
- Integrasi payment gateway
- Layanan SMS/OTP

### 3.5 Penyimpanan Data
- Lokal: SQLite / Hive untuk caching
- Secure storage untuk token/kredensial

### 3.6 Performa
- Peluncuran aplikasi < 3 detik
- Transisi layar < 300ms
- Kemampuan offline untuk melihat pemesanan lalu
- Kompresi gambar untuk upload

### 3.7 Keamanan
- SSL pinning
- Enkripsi data sensitif
- Penanganan pembayaran aman (kepatuhan PCI)
- Rate limiting pada panggilan API

## 4. Pengalaman Pengguna

### 4.1 Onboarding
- Carousel intro 3 layar
- Opsi skip
- Alur registrasi cepat

### 4.2 Prinsip Desain
- UI bersih dan modern
- Warna primer: membangkitkan kepercayaan (biru/hijau)
- Target tap besar (min 44x44pt)
- Hierarki tipografi jelas
- Ikonografi konsisten

### 4.3 Aksesibilitas
- Dukungan screen reader
- Kontras warna memadai (WCAG AA)
- Dukungan scaling teks
- Haptic feedback

### 4.4 Lokalisasi
- Bahasa Indonesia (primer)
- Bahasa Inggris
- Pertimbangan dukungan right-to-left

## 5. Logika Bisnis

### 5.1 Model Harga
- Harga dasar layanan
- Faktor dynamic pricing:
  - Ukuran properti
  - Layanan tambahan
  - Waktu dalam hari/hari dalam minggu
  - Tingkat pengalaman petugas
- Komisi platform: 15-25% per pemesanan

### 5.2 Kebijakan Pembatalan
- Pembatalan gratis > 24 jam sebelum layanan
- Biaya 50% untuk 12-24 jam sebelum
- Biaya penuh < 12 jam sebelum
- Penalti pembatalan petugas

### 5.3 Garansi Layanan
- Jendela garansi kepuasan (24 jam pasca layanan)
- Opsi pembersihan ulang
- Proses pengembalian dana

### 5.4 Algoritma Pencocokan
- Penugasan otomatis berdasarkan:
  - Ketersediaan
  - Kedekatan lokasi
  - Threshold rating
  - Kecocokan jenis layanan
- Fallback ke pemilihan manual

## 6. Metrik Kesuksesan

### 6.1 Metrik Pengguna
- Pengguna aktif bulanan (Monthly Active Users)
- Tingkat konversi pemesanan
- Tingkat pemesanan ulang
- Nilai pesanan rata-rata
- Retensi pengguna (Hari ke-7, 30, 90)

### 6.2 Metrik Layanan
- Tingkat penyelesaian pemesanan
- Rating rata-rata
- Waktu respons
- Tingkat pembatalan

### 6.3 Metrik Bisnis
- Gross Merchandise Value (GMV)
- Pertumbuhan pendapatan
- Customer Acquisition Cost (CAC)
- Lifetime Value (LTV)

## 7. Batasan & Asumsi

### 7.1 Batasan
- Peluncuran awal: satu kota/wilayah
- Set fitur minimum viable untuk v1.0
- Anggaran untuk biaya payment gateway
- Persyaratan persetujuan app store

### 7.2 Asumsi
- Pengguna memiliki smartphone dengan GPS
- Target market memiliki konektivitas internet
- Petugas kebersihan memiliki skill smartphone dasar
- Kepatuhan regulasi untuk platform pekerja layanan

## 8. Pengembangan Masa Depan (Pasca-MVP)

- Optimasi harga berbasis AI
- Saran penjadwalan cerdas
- Program loyalitas
- Paket berlangganan
- Layanan tambahan (pest control, pipa, dll.)
- Inspeksi video langsung
- Integrasi IoT (perangkat smart home)
- Perintah suara multi-bahasa
- Scanning ruangan AR untuk estimasi akurat

## 9. Strategi Peluncuran

### 9.1 MVP (v1.0)
- Alur pemesanan inti
- Profil pengguna/petugas dasar
- Satu metode pembayaran
- Verifikasi petugas manual
- Panel admin esensial

### 9.2 Fase 2 (v1.5)
- Multi metode pembayaran
- Pemesanan berulang
- Chat dalam aplikasi
- Filter lanjutan

### 9.3 Fase 3 (v2.0)
- Pelacakan real-time
- Konsultasi video
- Program loyalitas
- Kategori layanan diperluas

## 10. Dependensi & Risiko

### 10.1 Dependensi
- Timeline penyelesaian backend API
- Persetujuan payment gateway
- Rekrutmen petugas kebersihan
- Persyaratan legal/asuransi

### 10.2 Risiko
- Pasokan petugas awal rendah
- Keterlambatan integrasi payment gateway
- Perubahan regulasi
- Kompetisi dari pemain yang sudah ada
- Kontrol kualitas dalam skala besar

### 10.3 Mitigasi
- Program onboarding petugas paralel
- Penyedia pembayaran cadangan
- Konsultasi legal di awal
- Sistem rating kuat dan pemeriksaan kualitas
- Proposisi nilai unik (kecepatan, kepercayaan, transparansi)
