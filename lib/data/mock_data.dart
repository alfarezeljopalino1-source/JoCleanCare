import 'package:flutter/material.dart';
import '../models/customer_models.dart';

class MockData {
  // Katalog Layanan Utama
  static const List<CleaningServiceItem> services = [
    CleaningServiceItem(
      id: 'cat_kos',
      title: 'Pembersihan Kamar Kos',
      category: 'Mahasiswa / Kos',
      durationLabel: '1 - 2 Jam',
      basePrice: 35000,
      shortDesc: 'Sapu, pel, ganti sprei, lap meja belajar, dan sanitasi kamar mandi kos.',
      inclusionList: [
        'Vakum / sapu & pel lantai kamar kos',
        'Lap debu meja belajar, lemari & rak buku',
        'Sikat lantai & kloset kamar mandi dalam',
        'Pemberian pewangi ruangan segar',
      ],
      icon: Icons.single_bed_outlined,
    ),
    CleaningServiceItem(
      id: 'cat_rumah',
      title: 'Pembersihan Rumah Tingkat / Keluarga',
      category: 'Harian / Rutin',
      durationLabel: '3 - 4 Jam',
      basePrice: 85000,
      shortDesc: 'Pembersihan menyeluruh ruang tamu, kamar tidur, dapur, dan teras.',
      inclusionList: [
        'Sapu & pel lantai seluruh area hunian',
        'Lap debu perabot, kaca jendela, & meja',
        'Pembersihan dapur dasar & tempat cuci piring',
        'Penggantian sprei & buang sampah keluar',
      ],
      icon: Icons.home_work_outlined,
    ),
    CleaningServiceItem(
      id: 'cat_deep',
      title: 'Deep Cleaning Ekstra Higienis',
      category: 'Intensif',
      durationLabel: '4 - 5 Jam',
      basePrice: 120000,
      shortDesc: 'Pembersihan kerak kamar mandi berkerak kuning/hitam dan noda minyak dapur.',
      inclusionList: [
        'Pembersihan kerak porselen dengan chemical standar industri',
        'Degreasing dinding kompor berminyak & cooker hood',
        'Pembersihan rel jendela, kusen & ventilasi',
        'Disinfeksi titik sentuh (gagang pintu, saklar)',
      ],
      icon: Icons.sanitizer_outlined,
    ),
    CleaningServiceItem(
      id: 'cat_pindahan',
      title: 'Pindahan Kos / Rumah (Move-in / Move-out)',
      category: 'Pindahan',
      durationLabel: '4 - 6 Jam',
      basePrice: 120000,
      shortDesc: 'Penyiapan ruangan kosong agar higienis dan siap serah terima pemilik.',
      inclusionList: [
        'Pembersihan total seluruh ruangan kosong',
        'Lap bersih luar-dalam lemari & laci',
        'Pembersihan kerak kamar mandi & lantai kotor',
        'Sterilisasi aroma netral bebas bau apek',
      ],
      icon: Icons.local_shipping_outlined,
    ),
    CleaningServiceItem(
      id: 'cat_ac',
      title: 'Cuci AC & Alat Elektronik Rumah',
      category: 'Perawatan Elektronik',
      durationLabel: '1 - 2 Jam',
      basePrice: 65000,
      shortDesc: 'Cuci evaporator & outdoor AC, bersihkan bagian dalam kulkas atau mesin cuci.',
      inclusionList: [
        'Semprot pembersih filter, evaporator & blower AC',
        'Pengecekan tekanan freon & selang drainase air',
        'Pembersihan casing luar unit pendingin',
      ],
      icon: Icons.ac_unit_outlined,
    ),
    CleaningServiceItem(
      id: 'cat_setrika',
      title: 'Setrika Rapi Express',
      category: 'Perawatan Pakaian',
      durationLabel: '1 - 2 Jam',
      basePrice: 30000,
      shortDesc: 'Setrika halus licin dengan parfum wangi tahan lama, siap pakai.',
      inclusionList: [
        'Setrika kemeja, kaos, celana, dan hijab rapi',
        'Semprotan pelicin pakaian aroma wangi mewah',
        'Lipat rapi sesuai standar per keranjang',
      ],
      icon: Icons.iron_outlined,
    ),
    CleaningServiceItem(
      id: 'cat_kasur',
      title: 'Vakum Hydro Tungau Kasur & Sofa',
      category: 'Sanitasi Kasur & Sofa',
      durationLabel: '1 - 2 Jam',
      basePrice: 60000,
      shortDesc: 'Sedot debu mikro, tungau, dan kotoran kasur dengan teknologi vacuum hydro-filter.',
      inclusionList: [
        'Vakum hydro sedot tungau permukaan kasur & bantal',
        'Sedot serat debu kain sofa ruang tamu',
        'Penyemprotan disinfektan anti alergi tungau',
      ],
      icon: Icons.airline_seat_recline_extra_outlined,
    ),
  ];

  // 8 Grid Cepat di Beranda
  static const List<Map<String, dynamic>> quickServiceCategories = [
    {
      'id': 'cat_kos',
      'title': 'Bersih Kos',
      'subtitle': 'Mulai 35rb',
      'icon': Icons.single_bed_outlined,
      'color': Color(0xFF0F766E),
      'serviceId': 'cat_kos',
    },
    {
      'id': 'cat_rumah',
      'title': 'Bersih Rumah',
      'subtitle': 'Mulai 85rb',
      'icon': Icons.home_work_outlined,
      'color': Color(0xFF2563EB),
      'serviceId': 'cat_rumah',
    },
    {
      'id': 'cat_deep',
      'title': 'Deep Clean',
      'subtitle': 'Kerak & Noda',
      'icon': Icons.sanitizer_outlined,
      'color': Color(0xFF7C3AED),
      'serviceId': 'cat_deep',
    },
    {
      'id': 'cat_pindahan',
      'title': 'Pindahan',
      'subtitle': 'Serah Terima',
      'icon': Icons.local_shipping_outlined,
      'color': Color(0xFFD97706),
      'serviceId': 'cat_pindahan',
    },
    {
      'id': 'cat_ac',
      'title': 'Cuci AC & Alat',
      'subtitle': 'Steril Higienis',
      'icon': Icons.ac_unit_outlined,
      'color': Color(0xFF0284C7),
      'serviceId': 'cat_ac',
    },
    {
      'id': 'cat_setrika',
      'title': 'Setrika Rapi',
      'subtitle': 'Kilat 2 Jam',
      'icon': Icons.iron_outlined,
      'color': Color(0xFFE11D48),
      'serviceId': 'cat_setrika',
    },
    {
      'id': 'cat_kasur',
      'title': 'Vakum Tungau',
      'subtitle': 'Kasur & Sofa',
      'icon': Icons.airline_seat_recline_extra_outlined,
      'color': Color(0xFF059669),
      'serviceId': 'cat_kasur',
    },
    {
      'id': 'cat_lainnya',
      'title': 'Semua Menu',
      'subtitle': 'Lihat Katalog',
      'icon': Icons.grid_view_rounded,
      'color': Color(0xFF475569),
      'serviceId': 'all',
    },
  ];

  // Opsi Spesifik Tiap Layanan di Bottom Sheet (Unit & Addon)
  static Map<String, dynamic> getServiceCustomizerData(String serviceId) {
    switch (serviceId) {
      case 'cat_kos':
        return {
          'headerTitle': 'Pembersihan Kos Mahasiswa',
          'sectionUnitTitle': 'PILIH PAKET PEMBERSIHAN KOS',
          'units': const [
            CustomizerUnitOption(
              id: 'kos_santai',
              label: 'Paket Bersih Santai (1 Jam)',
              description: 'Sapu, pel wangi, lap meja belajar, rapikan kasur, & buang sampah kos',
              price: 35000,
            ),
            CustomizerUnitOption(
              id: 'kos_komplit',
              label: 'Paket Bersih Komplit (2 Jam)',
              description: 'Paket santai + sikat tuntas kloset, wastafel, & lantai kamar mandi dalam',
              price: 55000,
            ),
            CustomizerUnitOption(
              id: 'kos_heavy',
              label: 'Paket Kos Berserakan / Habis Acara (3 Jam)',
              description: 'Pembersihan intensif kamar kotor, sortir kardus/sampah, & sanitasi total',
              price: 80000,
            ),
          ],
          'addons': const [
            CustomizerAddonOption(
              id: 'add_sprei',
              name: 'Ganti & Pasang Sprei Bersih',
              desc: 'Ganti cover sprei dan pasang sarung bantal kencang rapi ala hotel',
              price: 10000,
            ),
            CustomizerAddonOption(
              id: 'add_piring',
              name: 'Cuci Tumpukan Piring & Alat Masak',
              desc: 'Cuci piring kotor di wastafel dan lap rak sampai kering bebas minyak',
              price: 15000,
            ),
            CustomizerAddonOption(
              id: 'add_setrika_kuliah',
              name: 'Setrika Kilat 5 Pakaian Kuliah',
              desc: 'Setrika kemeja/kaos rapi siap pakai kuliah besok pagi',
              price: 15000,
            ),
            CustomizerAddonOption(
              id: 'add_buang_kardus_kos',
              name: 'Bantu Buang Kardus Olshop & Sampah Besar',
              desc: 'Pengangkutan tumpukan kardus paket belanjaan keluar kamar',
              price: 10000,
            ),
          ],
        };

      case 'cat_ac':
        return {
          'headerTitle': 'Perawatan AC & Alat Rumah',
          'sectionUnitTitle': 'PILIH JENIS ALAT / AC',
          'units': const [
            CustomizerUnitOption(
              id: 'ac_standard',
              label: 'Cuci AC Split (0.5 - 1 PK)',
              description: 'Cuci indoor evaporator, outdoor unit, & cek freon',
              price: 65000,
            ),
            CustomizerUnitOption(
              id: 'ac_besar',
              label: 'Cuci AC Split (1.5 - 2 PK)',
              description: 'Untuk ruangan besar atau kamar utama luas',
              price: 85000,
            ),
            CustomizerUnitOption(
              id: 'kulkas_clean',
              label: 'Deep Clean Kulkas 2 Pintu',
              description: 'Cairkan bunga es, lap rak steril & karet antibakteri',
              price: 75000,
            ),
            CustomizerUnitOption(
              id: 'mesin_cuci',
              label: 'Sanitasi Drum Mesin Cuci',
              description: 'Kuras kerak tabung cucian dan bersihkan filter kotoran',
              price: 90000,
            ),
          ],
          'addons': const [
            CustomizerAddonOption(
              id: 'add_freon',
              name: 'Isi Ulang Freon R32 / R410',
              desc: 'Tambah tekanan pendingin hingga dingin maksimal',
              price: 95000,
            ),
            CustomizerAddonOption(
              id: 'add_antibau',
              name: 'Semprot Disinfektan AC Anti Jamur',
              desc: 'Membunuh bakteri bau apek di kisi-kisi AC',
              price: 25000,
            ),
          ],
        };

      case 'cat_setrika':
        return {
          'headerTitle': 'Layanan Setrika Rapi Kilat',
          'sectionUnitTitle': 'PILIH BEBAN SETRIKA',
          'units': const [
            CustomizerUnitOption(
              id: 'iron_mini',
              label: '1 Keranjang Mini (Maks 10 Pcs)',
              description: 'Cocok untuk baju kuliah/kantor harian',
              price: 30000,
            ),
            CustomizerUnitOption(
              id: 'iron_medium',
              label: '1 Keranjang Standar (Maks 20 Pcs)',
              description: 'Pakaian mingguan standar kemeja dan celana',
              price: 50000,
            ),
            CustomizerUnitOption(
              id: 'iron_jumbo',
              label: '1 Keranjang Jumbo (Maks 35 Pcs)',
              description: 'Baju keluarga atau tumpukan pakaian banyak',
              price: 85000,
            ),
          ],
          'addons': const [
            CustomizerAddonOption(
              id: 'add_parfum',
              name: 'Pelicin Parfum Premium Aroma Luxury',
              desc: 'Aroma wangi segar menempel sepanjang hari',
              price: 10000,
            ),
            CustomizerAddonOption(
              id: 'add_plastik',
              name: 'Plastik Pembungkus Baju Rapi',
              desc: 'Pakaian dibungkus satuan anti debu',
              price: 15000,
            ),
          ],
        };

      case 'cat_kasur':
        return {
          'headerTitle': 'Sedot Hydro Tungau & Alergi',
          'sectionUnitTitle': 'PILIH KASUR / SOFA',
          'units': const [
            CustomizerUnitOption(
              id: 'kasur_single',
              label: '1 Kasur Single (No. 3/4 - Luas 120cm)',
              description: 'Sedot tungau kasur single kos/anak',
              price: 60000,
            ),
            CustomizerUnitOption(
              id: 'kasur_king',
              label: '1 Kasur Queen / King (160 - 200cm)',
              description: 'Sedot debu mikro & tungau kasur keluarga besar',
              price: 90000,
            ),
            CustomizerUnitOption(
              id: 'sofa_set',
              label: '1 Set Sofa Tamu (3 Dudukan)',
              description: 'Sedot sela-sela busa sofa dari remah & debu',
              price: 110000,
            ),
          ],
          'addons': const [
            CustomizerAddonOption(
              id: 'add_fogging',
              name: 'Thermal Fogging Anti Kutu Kasur',
              desc: 'Asap disinfektan pembasmi telur kutu dan jamur',
              price: 40000,
            ),
            CustomizerAddonOption(
              id: 'add_bantal',
              name: 'Sedot Tungau 4 Bantal & Guling',
              desc: 'Pembersihan bantal kepala agar tidur nyenyak',
              price: 20000,
            ),
          ],
        };

      case 'cat_deep':
        return {
          'headerTitle': 'Deep Cleaning Noda & Kerak',
          'sectionUnitTitle': 'PILIH TARGET DEEP CLEAN',
          'units': const [
            CustomizerUnitOption(
              id: 'deep_toilet',
              label: 'Kamar Mandi Berkerak Parah (1 Ruang)',
              description: 'Sikat porselen, lantai kuning, & kloset membandel',
              price: 120000,
            ),
            CustomizerUnitOption(
              id: 'deep_dapur',
              label: 'Area Dapur Kompor Berminyak',
              description: 'Degreasing dinding keramik, kompor, dan sink piring',
              price: 150000,
            ),
            CustomizerUnitOption(
              id: 'deep_all',
              label: 'Seluruh Rumah / Apartemen Intensif',
              description: 'Semua sudut tersembunyi disikat hingga higienis',
              price: 260000,
            ),
          ],
          'addons': const [
            CustomizerAddonOption(
              id: 'add_chemical_heavy',
              name: 'Cairan Pengangkat Kerak Heavy-Duty',
              desc: 'Khusus kerak semen, karat, atau noda bertahun-tahun',
              price: 35000,
            ),
            CustomizerAddonOption(
              id: 'add_mesin_sikat',
              name: 'Bawa Mesin Polisher Sikat Lantai',
              desc: 'Sikat lantai bertenaga mesin berputar cepat',
              price: 45000,
            ),
          ],
        };

      case 'cat_pindahan':
        return {
          'headerTitle': 'Pembersihan Pindahan',
          'sectionUnitTitle': 'PILIH SKALA PINDAHAN',
          'units': const [
            CustomizerUnitOption(
              id: 'pindah_kos',
              label: 'Kamar Kos Kosong (Serah Terima)',
              description: 'Pembersihan bekas penghuni lama agar uang deposit aman',
              price: 120000,
            ),
            CustomizerUnitOption(
              id: 'pindah_rumah',
              label: 'Rumah Kontrakan Kosong',
              description: 'Pel, lap lemari, dan sikat kamar mandi sebelum ditinggali',
              price: 250000,
            ),
            CustomizerUnitOption(
              id: 'pindah_ruko',
              label: 'Ruko / Kantor Baru',
              description: 'Pembersihan debu sisa renovasi atau serah terima unit',
              price: 380000,
            ),
          ],
          'addons': const [
            CustomizerAddonOption(
              id: 'add_buang_kardus',
              name: 'Bantu Buang Kardus & Sampah Bekas',
              desc: 'Pengangkutan tumpukan sampah pindahan keluar lokasi',
              price: 40000,
            ),
            CustomizerAddonOption(
              id: 'add_steril_bau',
              name: 'Sterilisasi Ruangan Bebas Bau Apek',
              desc: 'Penghilang bau lembap sebelum barang dimasukkan',
              price: 35000,
            ),
          ],
        };

      case 'cat_rumah':
      default:
        return {
          'headerTitle': 'Pembersihan Rumah Tingkat & Keluarga',
          'sectionUnitTitle': 'PILIH KATEGORI HUNIAN RUMAH',
          'units': const [
            CustomizerUnitOption(
              id: 'rumah_1_lantai',
              label: 'Rumah 1 Lantai Standar (2-3 Jam)',
              description: 'Sapu, pel wangi, lap debu perabot ruang tamu, 1-2 kamar, & dapur dasar',
              price: 85000,
            ),
            CustomizerUnitOption(
              id: 'rumah_2_lantai',
              label: 'Rumah 2 Lantai / Tingkat (3-4 Jam)',
              description: 'Pembersihan lantai 1 & 2 menyeluruh, sikat anak tangga, balkon, & ruang keluarga',
              price: 150000,
            ),
            CustomizerUnitOption(
              id: 'rumah_besar',
              label: 'Rumah Besar / Paviliun Luas (5-6 Jam)',
              description: 'Pembersihan total rumah 3+ kamar tidur, garasi mobil, area jemuran, & ruang makan',
              price: 240000,
            ),
          ],
          'addons': const [
            CustomizerAddonOption(
              id: 'add_kaca_rumah',
              name: 'Lap Kaca Jendela Keliling Rumah',
              desc: 'Kaca jendela depan, samping, & rel ventilasi bebas jaring laba-laba',
              price: 30000,
            ),
            CustomizerAddonOption(
              id: 'add_garasi',
              name: 'Sikat Lantai Garasi & Teras Depan',
              desc: 'Sikat lumut lantai teras depan & pembersihan area parkir kendaraan',
              price: 35000,
            ),
            CustomizerAddonOption(
              id: 'add_dapur_minyak',
              name: 'Deep Degreasing Dapur & Kompor',
              desc: 'Bersihkan kerak minyak di dinding keramik kompor & wastafel cuci piring',
              price: 30000,
            ),
            CustomizerAddonOption(
              id: 'add_km_ekstra',
              name: 'Sikat Ekstra 1 Kamar Mandi Rumah',
              desc: 'Sikat lantai licin, dinding sabun, wastafel, & kloset kamar mandi keluarga',
              price: 25000,
            ),
          ],
        };
    }
  }

  // Promo Banners ala Carousel Grab
  static const List<Map<String, dynamic>> promoBanners = [
    {
      'id': 'promo_1',
      'tag': 'PROMO MAHASISWA',
      'title': 'Diskon 35% Pembersihan Kos Sleman',
      'subtitle': 'Pakai kode: JOCLEANKOS • Khusus area kampus & sekitar',
      'bgGradient': [Color(0xFF0F766E), Color(0xFF115E59)],
      'icon': Icons.school_outlined,
    },
    {
      'id': 'promo_2',
      'tag': 'GARANSI HIGIENIS',
      'title': 'Jaminan Bebas Debu & Kerak 24 Jam',
      'subtitle': 'Kurang bersih? Kami kirim mitra pembersih ulang GRATIS!',
      'bgGradient': [Color(0xFF1E293B), Color(0xFF0F172A)],
      'icon': Icons.verified_user_outlined,
    },
    {
      'id': 'promo_3',
      'tag': 'LANGGANAN BULANAN',
      'title': 'Paket 4x Kunjungan Hemat 120 Ribu',
      'subtitle': 'Jadwal fleksibel, mitra tetap favorit Anda setiap minggu',
      'bgGradient': [Color(0xFF1D4ED8), Color(0xFF1E40AF)],
      'icon': Icons.calendar_month_outlined,
    },
  ];

  // Data template mitra cleaner saat pesanan belum ditugaskan
  static const CleanerProfile assignedCleanerPlaceholder = CleanerProfile(
    id: 'cleaner_default',
    name: 'Menunggu Penugasan',
    role: 'Menunggu konfirmasi Admin',
    rating: 0.0,
    totalJobs: 0,
    experienceYears: 0,
    isVerifiedPoliceRecord: false,
    isHealthCheckPassed: false,
    avatarInitials: 'JC',
  );
}
