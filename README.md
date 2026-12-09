# JoCleanCare — Platform Layanan Kebersihan On-Demand (Mobile & Web)

Platform layanan kebersihan terpadu area DI Yogyakarta (**Customer App** berbasis Flutter Android/Web, **Admin Dispatch Portal** berbasis React, dan **Mitra Cleaner Portal** berbasis React) dengan integrasi **Supabase PostgreSQL + RLS**, **Google OAuth Login**, **Gemini AI API**, dan **3 Model Machine Learning** sebagai sistem pendukung keputusan operasional.

## Tautan Publik & Arsitektur

- **Customer Web**: `https://vercel-app-beta-liard.vercel.app`
- **Portal Admin**: `https://vercel-app-beta-liard.vercel.app/admin`
- **Portal Mitra**: `https://vercel-app-beta-liard.vercel.app/mitra`
- **API Health & Telemetry**: `https://vercel-app-beta-liard.vercel.app/api/health`
- **API ML Endpoints**: `https://vercel-app-beta-liard.vercel.app/api/ml`

```text
JoCleanCare/
├── lib/
│   ├── main.dart                                  # Inisialisasi Supabase PKCE & realtime sync
│   ├── supabase_config.dart                       # Konfigurasi URL & Publishable Key Supabase
│   ├── ml/joclean_ml_engine.dart                  # 3 Algoritma ML (OLS Linear Reg, Logistic Reg, Naive Bayes)
│   ├── services/
│   │   ├── admin_repository.dart                  # Sinkronisasi 3 portal (/api/state, /api/action)
│   │   ├── ai_service.dart                        # Klien AI API (/api/ai -> Gemini 3.5 Flash Lite)
│   │   ├── auth_service.dart                      # Supabase Auth, Google OAuth, RBAC role resolution
│   │   └── booking_service.dart                   # Layanan booking & cache
│   └── presentation/                              # UI Customer, Mitra, Checkout, CleanScan, Estimator ML
├── jocleancare-admin/                             # Portal Web Admin (React + Vite + Tailwind)
├── jocleancare-mitra/                             # Portal Web Mitra Pekerja (React + Vite + Tailwind)
├── vercel-template/                               # Serverless API Vercel (Supabase + Gemini AI + ML)
│   ├── api/_supabase.mjs                          # Adapter PostgreSQL Supabase (14 tabel relasional)
│   ├── api/_ai.mjs                                # Integrasi AI API (Gemini / Groq / OpenAI)
│   ├── api/_ml.mjs                                # Mesin ML server-side & metrik pelatihan
│   └── api/index.mjs                              # Unified handler (/api/state, /api/action, /api/ai, /api/ml)
├── supabase/schema.sql                            # Skema PostgreSQL, seed 32 data ML, trigger & RLS
├── scripts/prepare_vercel.ps1                     # Build Flutter Web + Admin + Mitra ke bundle Vercel
└── test/                                          # Unit & widget test (26/26 passed)
```

## Implementasi Persyaratan Teknis

1. **Integrasi Mobile & Web End-to-End**
   - Pemesanan layanan dari APK Android/Customer Web langsung terbaca di Portal Admin (`/admin`) dan Portal Mitra (`/mitra`), mencakup pendaftaran Mitra mandiri, ACC KYC Admin, klaim order, update progres status (`Menuju Lokasi` → `Dikerjakan` → `Selesai`), serta obrolan 2 arah Customer ↔ Mitra.
2. **Supabase PostgreSQL, Google Login & RBAC (Row-Level Security)**
   - Menggunakan 14 tabel relasional di Supabase (`profiles`, `services`, `cleaners`, `orders`, `customers`, `vouchers`, `rewards`, `payouts`, `bulk_orders`, `incidents`, `tickets`, `audit_logs`, `app_state_meta`, `ml_training_orders`).
   - Pengaturan hak akses via trigger `handle_new_auth_user()`, fungsi `is_admin()`, serta kebijakan RLS untuk peran `customer`, `mitra`, dan `admin`.
   - Autentikasi Email/Password & **Google OAuth PKCE** (`io.supabase.jocleancare://login-callback` di Android dan redirect web Vercel).
3. **AI API (`gemini-3.5-flash-lite`)**
   - Dapat diakses langsung melalui menu grid **Asisten AI, ML Estimator & B2B** pada Beranda Customer:
   - **AI CleanScan** (`lib/presentation/widgets/ai_clean_scan_sheet.dart`): menganalisis deskripsi kondisi ruangan/noda dan merekomendasikan chemical, estimasi durasi, serta paket layanan resmi.
   - **Voice Booking AI** (`lib/presentation/widgets/voice_booking_sheet.dart`): mengekstrak permintaan berbahasa Indonesia santai menjadi data pesanan terstruktur (alamat, layanan, jadwal, tarif).
4. **Algoritma Machine Learning Asli**
   - **Multiple Linear Regression (OLS Normal Equation)**: memprediksi durasi pengerjaan (menit) dari luas area (`m²`), tipe properti, tingkat noda, kepadatan furnitur, dan kamar mandi (`R² = 0.991`, `MAE = ±5.08 mnt` pada 32 data historis DIY).
   - **Logistic Regression (Binary Cross-Entropy)**: memprediksi probabilitas risiko pembatalan order (`Rendah`, `Sedang`, `Tinggi`) secara otomatis saat booking dibuat.
   - **Multinomial Naive Bayes (Laplace Smoothing)**: mengklasifikasikan tiket bantuan pelanggan ke 4 kategori (`Jadwal`, `Layanan`, `Pembayaran`, `Keluhan`), dilengkapi penguji langsung pada menu **Analitik** Portal Admin.

## Petunjuk Menjalankan Secara Lokal

### Prasyarat
- Flutter SDK `>= 3.47` (`dart >= 3.0`)
- Node.js `>= 20` & npm
- Project Supabase yang telah menjalankan `supabase/schema.sql` dan mengaktifkan provider Google OAuth.

### 1. Menjalankan Pengujian Otomatis
```powershell
flutter test
```

### 2. Menjalankan Aplikasi Flutter (Mobile / Web)
```powershell
flutter pub get

# Mode Web lokal (menghubungkan ke backend produksi Vercel atau localhost:4100)
flutter run -d chrome --dart-define=SYNC_SERVER_URL=https://vercel-app-beta-liard.vercel.app

# Build Android Release APK
flutter build apk --release --dart-define=SYNC_SERVER_URL=https://vercel-app-beta-liard.vercel.app
```

### 3. Menjalankan Portal Admin & Mitra Lokal
```powershell
# Terminal 1 — Portal Admin (http://localhost:5173)
cd jocleancare-admin
npm install
npm run dev

# Terminal 2 — Portal Mitra (http://localhost:5174)
cd jocleancare-mitra
npm install
npm run dev
```

### 4. Konfigurasi Variabel Environment Backend Vercel
Atur variabel berikut di **Vercel Project Settings -> Environment Variables** (jangan pernah commit key rahasia ke Git):
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`
- `GEMINI_API_KEY` (atau `GROQ_API_KEY` / `OPENAI_API_KEY`)

Untuk menyusun bundle deployment terpadu (`vercel-app/`) dan deploy:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\prepare_vercel.ps1
cd vercel-app
vercel deploy --prod
```
