import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_colors.dart';
import '../../data/mock_data.dart';
import '../../models/admin_models.dart';
import '../../models/customer_models.dart';
import '../../services/admin_repository.dart';
import '../../services/auth_service.dart';
import '../widgets/service_item_card.dart';
import '../widgets/booking_customizer_sheet.dart';
import 'customer_auth_screen.dart';
import 'order_tracking_screen.dart';
import 'live_chat_screen.dart';
import 'checkout_payment_screen.dart';
import '../../services/booking_service.dart';
import '../widgets/jogja_aqi_weather_banner.dart';
import '../widgets/smart_workload_estimator_sheet.dart';
import '../widgets/ai_clean_scan_sheet.dart';
import '../widgets/voice_booking_sheet.dart';
import '../widgets/cleaner_verification_dialog.dart';
import '../widgets/split_bill_sheet.dart';
import 'juragan_kos_portal_screen.dart';

class CustomerHomeScreen extends StatefulWidget {
  final String? currentUserEmailOverride;

  const CustomerHomeScreen({super.key, this.currentUserEmailOverride});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  int _currentBottomNavIndex = 0;
  int _selectedFilterIndex = 0;
  int _activePromoIndex = 0;
  final PageController _promoPageController = PageController();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  final List<String> _filters = ['Semua', 'Rutin Kos/Rumah', 'Pindahan', 'Deep Clean'];
  bool _hasUnreadNotifications = false;
  bool _showNotificationsFlyout = false;
  bool _hasUnreadAdminMessage = false;
  // State Data Alamat Tersimpan
  int _selectedAddressIndex = 0;
  // Dikosongkan sesuai instruksi Bro Jopal
  final List<Map<String, String>> _savedAddresses = [];
  // State Keranjang Belanja (Multi Paket)
  final List<CartItem> _cartItems = [];

  // State Pesanan Aktif (Ditampilkan di Tab Aktivitas setelah dibayar)
  final List<ActiveBooking> _activeBookings = [];
  int _selectedOrdersFilterIndex = 0; // 0: Berjalan (Active), 1: Selesai (Completed)
  String? _pendingVoucherCode;

  // State Data Metode Pembayaran
  int _selectedPaymentMethodIndex = 0;
  final List<Map<String, dynamic>> _paymentMethods = [
    {
      'id': 'qris',
      'title': 'QRIS Instan (Semua Bank & E-Wallet)',
      'subtitle': 'BCA, Mandiri, GoPay, OVO, ShopeePay, Dana',
      'icon': Icons.qr_code_scanner_rounded,
      'color': Color(0xFF0F766E),
      'isDefault': true,
    },
    {
      'id': 'gopay',
      'title': 'GoPay E-Wallet',
      'subtitle': 'Terhubung otomatis • Saldo aktif',
      'icon': Icons.account_balance_wallet_rounded,
      'color': Color(0xFF00AED6),
      'isDefault': false,
    },
    {
      'id': 'va_bca',
      'title': 'BCA Virtual Account',
      'subtitle': 'Konfirmasi instan otomatis 24 jam',
      'icon': Icons.account_balance_rounded,
      'color': Color(0xFF005DAA),
      'isDefault': false,
    },
    {
      'id': 'va_mandiri',
      'title': 'Mandiri Livin Virtual Account',
      'subtitle': 'Bayar via Livin Mandiri / ATM',
      'icon': Icons.account_balance_rounded,
      'color': Color(0xFF0A3964),
      'isDefault': false,
    },
  ];

  // Kupon aktif disinkronkan langsung dari AdminRepository & difilter per customer
  List<AdminVoucher> get _activeVouchers =>
      AdminRepository().vouchersForCustomer(_currentUserEmail);

  // State Data FAQ Bantuan
  final List<Map<String, String>> _faqItems = [
    {
      'q': 'Bagaimana jika hasil pembersihan mitra kurang bersih?',
      'a': 'JoCleanCare memberikan Garansi Bersih Ulang 24 Jam 100% GRATIS! Jika Anda tidak puas dengan hasil kerja mitra, laporkan via menu Pesan dan kami akan mengirimkan mitra untuk membersihkan ulang tanpa biaya tambahan.',
    },
    {
      'q': 'Apakah mitra kebersihan membawa peralatan dan chemical sendiri?',
      'a': 'Ya! Mitra resmi JoCleanCare telah dibekali perlengkapan pembersih standar profesional (sapu, mop mikrofiber, ember, spons kerak) serta cairan pembersih higienis aman porselen.',
    },
    {
      'q': 'Bagaimana kebijakan pembatalan atau perubahan jadwal?',
      'a': 'Pembatalan jadwal GRATIS tanpa biaya jika dilakukan minimal 2 jam sebelum waktu kunjungan mitra yang dijadwalkan.',
    },
    {
      'q': 'Apakah aman meninggalkan mitra di dalam kamar kos / rumah?',
      'a': 'Seluruh mitra JoCleanCare telah melewati verifikasi SKCK resmi kepolisian, tes bebas narkoba, dan seleksi identitas ketat. Namun demi kenyamanan bersama, kami sarankan Anda tetap berada di lokasi atau menitipkan kunci pada pengelola kos.',
    },
  ];

  @override
  void initState() {
    super.initState();
    AdminRepository().ensureLoaded();
    _loadNotificationReadState();
  }

  Future<void> _loadNotificationReadState() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = AuthService().currentUserId;
    if (uid == null) {
      if (mounted) setState(() => _hasUnreadNotifications = false);
      return;
    }

    final String readKey = 'has_read_notif_$uid';
    final bool alreadyRead = prefs.getBool(readKey) ?? false;

    // Cek apakah dia akun baru terdaftar
    final String newKey = 'is_new_user_$uid';
    final bool isBrandNewUser = prefs.getBool(newKey) ?? false;

    if (mounted) {
      setState(() {
        _hasUnreadNotifications =
            _notifications.isNotEmpty && isBrandNewUser && !alreadyRead;
        _hasUnreadAdminMessage = false;
      });
    }
  }

  Future<void> _markAdminMessageAsReadPermanently() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = AuthService().currentUserId;
    if (uid != null) {
      final String adminReadKey = 'has_read_admin_msg_$uid';
      await prefs.setBool(adminReadKey, true);
    }
    if (mounted) {
      setState(() {
        _hasUnreadAdminMessage = false;
      });
    }
  }

  Future<void> _markNotificationAsReadPermanently() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = AuthService().currentUserId;
    if (uid != null) {
      final String readKey = 'has_read_notif_$uid';
      final String newKey = 'is_new_user_$uid';
      await prefs.setBool(readKey, true);
      // Hapus status user baru agar selamanya tidak muncul titik merah lagi
      await prefs.setBool(newKey, false);
    }
    if (mounted) {
      setState(() {
        _hasUnreadNotifications = false;
      });
    }
  }

  // Notifikasi dimulai kosong (hanya tampil jika ada pemberitahuan riil)
  final List<Map<String, dynamic>> _notifications = [];

  IconData _iconForService(AdminServicePricing s) {
    final lower = '${s.title} ${s.category}'.toLowerCase();
    if (lower.contains('ac') || lower.contains('elektronik')) {
      return Icons.ac_unit_outlined;
    }
    if (lower.contains('kasur') ||
        lower.contains('sofa') ||
        lower.contains('tungau')) {
      return Icons.airline_seat_recline_extra_outlined;
    }
    if (lower.contains('kos')) return Icons.single_bed_outlined;
    if (lower.contains('pindah')) return Icons.local_shipping_outlined;
    if (lower.contains('deep') || lower.contains('kerak')) {
      return Icons.sanitizer_outlined;
    }
    if (lower.contains('setrika')) return Icons.iron_outlined;
    return Icons.cleaning_services_outlined;
  }

  List<CleaningServiceItem> get _repoServices {
    return AdminRepository()
        .services
        .where((s) => s.isActive)
        .map((s) {
          final preset = MockData.services.where((m) => m.id == s.id).firstOrNull;
          return CleaningServiceItem(
            id: s.id,
            title: s.title,
            category: s.category,
            durationLabel: preset?.durationLabel ?? '${s.estimatedHours} Jam',
            basePrice: s.basePrice,
            shortDesc: preset?.shortDesc ?? '${s.category} • ${s.priceUnit}',
            inclusionList: preset?.inclusionList ??
                [
                  'Layanan ${s.title} standar JoCleanCare',
                  'Tarif transparan ${s.priceUnit}',
                  'Garansi kepuasan layanan 24 jam',
                ],
            icon: preset?.icon ?? _iconForService(s),
          );
        })
        .toList();
  }

  // Filter katalog berdasarkan search bar & filter chip
  List<CleaningServiceItem> get _filteredServices {
    return _repoServices.where((service) {
      final query = _searchQuery.toLowerCase().trim();
      final matchQuery = query.isEmpty ||
          service.title.toLowerCase().contains(query) ||
          service.shortDesc.toLowerCase().contains(query) ||
          service.category.toLowerCase().contains(query);

      bool matchChip = true;
      final lowerTitle = '${service.title} ${service.category}'.toLowerCase();
      if (_selectedFilterIndex == 1) {
        matchChip = lowerTitle.contains('kos') || lowerTitle.contains('rumah');
      } else if (_selectedFilterIndex == 2) {
        matchChip = lowerTitle.contains('pindah');
      } else if (_selectedFilterIndex == 3) {
        matchChip = lowerTitle.contains('deep');
      }

      return matchQuery && matchChip;
    }).toList();
  }

  // Buka Modal Dialog / Bottom Sheet "Semua Menu Lengkap"
  void _openAllServicesMenuModal() {
    final services = _repoServices;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 480),
      builder: (context) {
        return Material(
          color: Colors.white,
          clipBehavior: Clip.antiAlias,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.grid_view_rounded, size: 20, color: Color(0xFF0F766E)),
                      SizedBox(width: 8),
                      Text(
                        'Seluruh Layanan JoCleanCare',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFF64748B), size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Text(
                'Pilih kategori jasa kebersihan yang Anda butuhkan',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 16),
              if (services.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'Belum ada layanan tersedia dari Admin.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: services.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    itemBuilder: (context, index) {
                      final srv = services[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 0),
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F766E).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(srv.icon, color: const Color(0xFF0F766E), size: 22),
                      ),
                      title: Text(
                        srv.title,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                      ),
                      subtitle: Text(
                        srv.shortDesc,
                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Mulai Rp ${(srv.basePrice / 1000).toStringAsFixed(0)}rb',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F766E)),
                          ),
                          Text(
                            srv.durationLabel,
                            style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                          ),
                        ],
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        _openBookingSheet(srv);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
          ),
        );
      },
    );
  }

  void _toggleNotificationFlyout() {
    setState(() {
      _showNotificationsFlyout = !_showNotificationsFlyout;
      if (_showNotificationsFlyout) {
        _markNotificationAsReadPermanently();
      }
    });
  }


  // Current logged in user helpers (mendukung Supabase Auth, Firebase Auth, & mode lokal)
  String? get _currentUserEmail =>
      widget.currentUserEmailOverride ?? AuthService().currentUserEmail;

  String get _userName {
    final display = AuthService().currentUserDisplayName;
    if (display != null && display.isNotEmpty) {
      return display;
    }
    final dir = AdminRepository().findCustomerByEmail(_currentUserEmail);
    if (dir != null && dir.fullName.isNotEmpty) {
      return dir.fullName;
    }
    return 'Sahabat JoClean';
  }

  void _openBookingSheet(CleaningServiceItem service) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 480),
      builder: (context) => BookingCustomizerSheet(
        service: service,
        onAddToCart: (unit, addons, total) {
          Navigator.pop(context);
          setState(() {
            _cartItems.add(
              CartItem(
                id: 'cart_${DateTime.now().millisecondsSinceEpoch}',
                serviceTitle: service.title,
                unit: unit,
                addons: addons,
                totalPrice: total,
              ),
            );
          });
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Paket "${unit.label}" masuk keranjang',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              backgroundColor: const Color(0xFF0F766E),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(milliseconds: 1500), // Hilang cepat 1.5 detik
              margin: const EdgeInsets.only(bottom: 80, left: 20, right: 20),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        },
        onProceed: (unit, addons, total) {
          Navigator.pop(context);

          // Validasi Wajib: Customer HARUS sudah mengisi alamat sebelum pesan!
          if (_savedAddresses.isEmpty) {
            _showAddressRequiredDialog(
              onAddressSaved: () {
                _openBookingSheet(service);
              },
            );
            return;
          }

          final activeAddr = _savedAddresses[_selectedAddressIndex.clamp(0, _savedAddresses.length - 1)];
          final directItem = CartItem(
            id: 'direct_${DateTime.now().millisecondsSinceEpoch}',
            serviceTitle: service.title,
            unit: unit,
            addons: addons,
            totalPrice: total,
          );

          // Meluncurkan Layar Penuh Checkout & Pembayaran (QRIS, GoPay, & VA)
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => _buildCheckoutScreen(
                items: [directItem],
                activeAddr: activeAddr,
                onBookingCreated: (booking) {
                  setState(() {
                    _activeBookings.insert(0, booking);
                    _currentBottomNavIndex = 1; // Pindah otomatis ke Tab Aktivitas
                  });
                },
              ),
            ),
          );
        },
      ),
    );
  }

  CheckoutPaymentScreen _buildCheckoutScreen({
    required List<CartItem> items,
    required Map<String, String> activeAddr,
    required Function(ActiveBooking booking) onBookingCreated,
  }) {
    final zoneKey = activeAddr['zone'];
    final explicitZone = zoneKey == null
        ? null
        : DiyZone.values.where((z) => z.name == zoneKey).firstOrNull;
    return CheckoutPaymentScreen(
      items: items,
      activeAddress: activeAddr,
      initialPaymentMethodIndex: _selectedPaymentMethodIndex,
      customerName: _userName,
      customerEmail: _currentUserEmail ?? '',
      explicitZone: explicitZone,
      initialVoucherCode: _pendingVoucherCode,
      onBookingCreated: (booking) {
        _pendingVoucherCode = null;
        onBookingCreated(booking);
      },
    );
  }

  void _onQuickServiceTap(CleaningServiceItem service) {
    _openBookingSheet(service);
  }

  @override
  void dispose() {
    _promoPageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 600;

    return ListenableBuilder(
      listenable: AdminRepository(),
      builder: (context, _) {
        return Scaffold(
          backgroundColor: isDesktop ? const Color(0xFFE2E8F0) : AppColors.slate50,
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: isDesktop
                      ? [
                          const BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 30,
                            offset: Offset(0, 10),
                          ),
                        ]
                      : null,
                ),
                child: Stack(
                  children: [
                    Scaffold(
                      backgroundColor: const Color(0xFFF8FAFC),
                      body: SafeArea(
                        child: _buildCurrentTab(),
                      ),
                      bottomNavigationBar: _buildBottomNavigationBar(),
                    ),
                    // Floating Action Cart Button di Pojok Kanan Bawah (HANYA tampil di Beranda)
                    if (_currentBottomNavIndex == 0)
                      Positioned(
                        bottom: 75,
                        right: 16,
                        child: _buildFloatingCartButton(),
                      ),
                    if (_showNotificationsFlyout) _buildInFrameNotificationBubble(),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCurrentTab() {
    switch (_currentBottomNavIndex) {
      case 0:
        return _buildHomeTab();
      case 1:
        return _buildOrdersTab();
      case 2:
        return _buildMessagesTab();
      case 3:
        return _buildProfileTab();
      default:
        return _buildHomeTab();
    }
  }

  // ================= TAB 1: BERANDA ALA SUPERAPP GRAB =================
  Widget _buildHomeTab() {
    return CustomScrollView(
      slivers: [
        // 1. Header Lokasi & Profil Bar ala Grab
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Location Picker + Notifications
                Row(
                  children: [
                    Expanded(
                    child: InkWell(
                      onTap: _openSavedAddressesModal,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0F766E).withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.location_on, size: 16, color: Color(0xFF0F766E)),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: const [
                                      Text(
                                        'Lokasi Layanan Anda',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF64748B),
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                                      SizedBox(width: 2),
                                      Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: Color(0xFF64748B)),
                                    ],
                                  ),
                                  Text(
                                    _savedAddresses.isNotEmpty
                                        ? (_savedAddresses[_selectedAddressIndex.clamp(0, _savedAddresses.length - 1)]['label'] ?? 'Sleman, DI Yogyakarta')
                                        : 'Atur Alamat Kunjungan',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: _savedAddresses.isNotEmpty ? const Color(0xFF0F172A) : const Color(0xFF0F766E),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.notifications_none_outlined, size: 22, color: Color(0xFF334155)),
                          onPressed: _toggleNotificationFlyout,
                        ),
                        if (_hasUnreadNotifications)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFFEF4444),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Greeting & Search bar
                // Interactive Live Search Bar
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _searchQuery.isNotEmpty ? const Color(0xFF0F766E) : Colors.transparent,
                      width: 1,
                    ),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      setState(() => _searchQuery = val);
                    },
                    style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A), fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      hintText: 'Cari jasa: kos, cuci ac, setrika, tungau...',
                      hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8), fontWeight: FontWeight.normal),
                      prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF0F766E)),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.cancel_rounded, size: 18, color: Color(0xFF94A3B8)),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // 2. Banner Indeks Kualitas Udara (Aktif jika dihidupkan Admin)
        SliverToBoxAdapter(
          child: JogjaAqiWeatherBanner(
            config: AdminRepository().aqiConfig,
            onActionTap: () {
              final allServices = _repoServices;
              if (allServices.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Layanan belum tersedia dari Admin.'),
                    backgroundColor: Color(0xFF0F766E),
                  ),
                );
                return;
              }
              final recName = AdminRepository().aqiConfig.recommendedService.toLowerCase();
              final match = allServices.firstWhere(
                (s) => s.title.toLowerCase().contains(recName),
                orElse: () => allServices.first,
              );
              _openBookingSheet(match);
            },
          ),
        ),

        // 2.5. Inovasi Sains Data & Fitur Cerdas Carousel
        SliverToBoxAdapter(
          child: _buildInnovationQuickSection(),
        ),

        // 3. Grid Layanan Cepat (Sinkron dari Katalog Admin)
        if (_repoServices.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Expanded(
                          child: Text(
                            'Pilihan Layanan Kebersihan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                          ),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'On-Demand 24/7',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF0F766E)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Builder(
                      builder: (context) {
                        final visibleServices = _repoServices.take(7).toList();
                        final totalTiles = visibleServices.length + 1;
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: totalTiles,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 8,
                            childAspectRatio: 0.82,
                          ),
                          itemBuilder: (context, index) {
                            if (index == visibleServices.length) {
                              return InkWell(
                                onTap: _openAllServicesMenuModal,
                                borderRadius: BorderRadius.circular(10),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF0F766E).withValues(alpha: 0.1),
                                        shape: BoxShape.circle,
                                        border: Border.all(color: const Color(0xFF0F766E).withValues(alpha: 0.2)),
                                      ),
                                      child: const Icon(Icons.grid_view_rounded, color: Color(0xFF0F766E), size: 22),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Semua',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                                      maxLines: 1,
                                    ),
                                  ],
                                ),
                              );
                            }
                            final srv = visibleServices[index];
                            const Color color = Color(0xFF0F766E);
                            return InkWell(
                              onTap: () => _onQuickServiceTap(srv),
                              borderRadius: BorderRadius.circular(10),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: color.withValues(alpha: 0.2)),
                                    ),
                                    child: Icon(srv.icon, color: color, size: 24),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    srv.title,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1E293B),
                                      height: 1.1,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Rp ${(srv.basePrice / 1000).toStringAsFixed(0)}rb',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF64748B),
                                    ),
                                    maxLines: 1,
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),

        // 4. Promo Banner Carousel (Hanya muncul jika Admin menerbitkan kupon aktif)
        if (_activeVouchers.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 110,
                    child: PageView.builder(
                      controller: _promoPageController,
                      onPageChanged: (index) => setState(() => _activePromoIndex = index),
                      itemCount: _activeVouchers.length,
                      itemBuilder: (context, index) {
                        final voucher = _activeVouchers[index];
                        final badgeText = voucher.isPersonal
                            ? 'KHUSUS UNTUKMU'
                            : voucher.targetSegment.toUpperCase();
                        return InkWell(
                          onTap: () {
                            setState(() => _pendingVoucherCode = voucher.code);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Kupon "${voucher.code}" dipasang! Akan otomatis diterapkan saat Checkout.',
                                ),
                                backgroundColor: const Color(0xFF0F766E),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: voucher.isPersonal
                                    ? const [Color(0xFF115E59), Color(0xFF0F766E)]
                                    : const [Color(0xFF0F766E), Color(0xFF115E59)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: voucher.isPersonal
                                  ? Border.all(color: const Color(0xFFFCD34D), width: 1.2)
                                  : null,
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x1A0F766E),
                                  blurRadius: 10,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: voucher.isPersonal
                                              ? const Color(0xFFFDE68A).withValues(alpha: 0.25)
                                              : Colors.white.withValues(alpha: 0.2),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          badgeText,
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800,
                                            color: voucher.isPersonal
                                                ? const Color(0xFFFEF08A)
                                                : Colors.white,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        voucher.title,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                          height: 1.2,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Pakai kode: ${voucher.code} • Tap untuk pasang',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w400,
                                          color: Colors.white.withValues(alpha: 0.85),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Icon(
                                  voucher.isPersonal
                                      ? Icons.workspace_premium_outlined
                                      : Icons.local_offer_outlined,
                                  color: voucher.isPersonal
                                      ? const Color(0xFFFDE68A)
                                      : Colors.white.withValues(alpha: 0.8),
                                  size: 36,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _activeVouchers.length,
                      (i) => Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: _activePromoIndex == i ? 14 : 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: _activePromoIndex == i ? const Color(0xFF0F766E) : const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        // 5. Jaminan Kepercayaan & SLA
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.shield_outlined, size: 20, color: Color(0xFF16A34A)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Mitra JoCleanCare lulus verifikasi SKCK, tes kesehatan, dan bersertifikat.',
                      style: TextStyle(fontSize: 11, color: Color(0xFF166534), fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // 6. Section Header Katalog Layanan & Filter Tabs
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _searchQuery.isNotEmpty ? 'Pencarian: "$_searchQuery"' : 'Katalog Layanan Lengkap',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${_filteredServices.length} Paket',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF0F766E)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(_filters.length, (index) {
                      final isSelected = _selectedFilterIndex == index;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          selected: isSelected,
                          label: Text(_filters[index]),
                          labelStyle: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? Colors.white : const Color(0xFF475569),
                          ),
                          backgroundColor: Colors.white,
                          selectedColor: const Color(0xFF0F766E),
                          checkmarkColor: Colors.white,
                          showCheckmark: false,
                          side: BorderSide(
                            color: isSelected ? const Color(0xFF0F766E) : const Color(0xFFCBD5E1),
                          ),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          onSelected: (_) => setState(() => _selectedFilterIndex = index),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
        ),

        // 7. Daftar Kartu Layanan Detail
        if (_filteredServices.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.search_off_rounded, size: 40, color: Color(0xFF94A3B8)),
                    const SizedBox(height: 10),
                    Text(
                      _repoServices.isEmpty
                          ? 'Belum Ada Layanan Tersedia'
                          : 'Layanan "$_searchQuery" Tidak Ditemukan',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _repoServices.isEmpty
                          ? 'Katalog layanan sedang disiapkan oleh Admin JoCleanCare.'
                          : 'Coba kata kunci lain atau pilih dari menu layanan di atas.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final service = _filteredServices[index];
                  return ServiceItemCard(
                    service: service,
                    onTap: () => _openBookingSheet(service),
                  );
                },
                childCount: _filteredServices.length,
              ),
            ),
          ),
      ],
    );
  }

  void _openServiceByHint(String hint) {
    final services = _repoServices;
    if (services.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rekomendasi AI siap! Silakan pilih layanan saat katalog tersedia.'),
          backgroundColor: Color(0xFF0F766E),
        ),
      );
      return;
    }
    final lower = hint.toLowerCase();
    final matched = services.firstWhere(
      (s) {
        final t = s.title.toLowerCase();
        if (lower.contains('deep') && t.contains('deep')) return true;
        if (lower.contains('pindah') && t.contains('pindah')) return true;
        if (lower.contains('ac') && t.contains('ac')) return true;
        if (lower.contains('setrika') && t.contains('setrika')) return true;
        if ((lower.contains('kasur') || lower.contains('sofa') || lower.contains('tungau')) &&
            t.contains('kasur')) return true;
        if (lower.contains('rumah') && t.contains('rumah')) return true;
        if (lower.contains('kos') && t.contains('kos')) return true;
        return false;
      },
      orElse: () => services.first,
    );
    _openBookingSheet(matched);
  }

  Widget _buildToolTile(Map<String, dynamic> tool) {
    final color = tool['color'] as Color;
    return Expanded(
      child: InkWell(
        onTap: tool['action'] as VoidCallback,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: tool['bg'] as Color,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      tool['icon'] as IconData,
                      size: 16,
                      color: color,
                    ),
                  ),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        tool['tag'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                tool['title'] as String,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                tool['subtitle'] as String,
                style: const TextStyle(
                  fontSize: 10,
                  color: Color(0xFF64748B),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInnovationQuickSection() {
    final tools = [
      {
        'title': 'AI CleanScan',
        'subtitle': 'Diagnosa noda via Gemini AI',
        'tag': 'GEMINI AI',
        'icon': Icons.document_scanner_rounded,
        'color': const Color(0xFF0284C7),
        'bg': const Color(0xFFE0F2FE),
        'action': () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            constraints: const BoxConstraints(maxWidth: 480),
            builder: (ctx) => AiCleanScanSheet(
              onSelectService: (serviceName, _) => _openServiceByHint(serviceName),
            ),
          );
        },
      },
      {
        'title': 'Voice Booking AI',
        'subtitle': 'Ekstrak pesan otomatis ke order',
        'tag': 'NLP AI',
        'icon': Icons.mic_rounded,
        'color': const Color(0xFF7C3AED),
        'bg': const Color(0xFFF3E8FF),
        'action': () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            constraints: const BoxConstraints(maxWidth: 480),
            builder: (ctx) => VoiceBookingSheet(
              onBookingExtracted: (_, service, __, ___) => _openServiceByHint(service),
            ),
          );
        },
      },
      {
        'title': 'Kalkulator Estimasi',
        'subtitle': 'Prediksi ML Regresi OLS',
        'tag': 'ML OLS',
        'icon': Icons.calculate_outlined,
        'color': const Color(0xFF0F766E),
        'bg': const Color(0xFFCCFBF1),
        'action': () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            constraints: const BoxConstraints(maxWidth: 480),
            builder: (ctx) => SmartWorkloadEstimatorSheet(
              onApplyEstimate: (_, __, summary) => _openServiceByHint(summary),
            ),
          );
        },
      },
      {
        'title': 'Juragan Kos B2B',
        'subtitle': 'Booking turnover kamar kos',
        'tag': 'B2B HUB',
        'icon': Icons.apartment_rounded,
        'color': const Color(0xFFD97706),
        'bg': const Color(0xFFFEF3C7),
        'action': () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (ctx) => const JuraganKosPortalScreen()),
          );
        },
      },
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x04000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.auto_awesome_rounded, size: 18, color: Color(0xFF0F766E)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Asisten AI, ML Estimator & B2B',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Diagnosa ruangan via Gemini AI, kalkulator ML Regresi & kontrak kos',
              style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildToolTile(tools[0]),
                const SizedBox(width: 10),
                _buildToolTile(tools[1]),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _buildToolTile(tools[2]),
                const SizedBox(width: 10),
                _buildToolTile(tools[3]),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ================= TAB 2: PESANAN / AKTIVITAS (REAL-TIME SUPABASE + CLOUD) =================
  Widget _buildOrdersTab() {
    final String? currentUserId = AuthService().currentUserId;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Aktivitas Pesanan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                _buildOrdersTabFilterButton(0, 'Sedang Berjalan', Icons.bolt_rounded),
                const SizedBox(width: 8),
                _buildOrdersTabFilterButton(1, 'Riwayat Selesai', Icons.history_rounded),
              ],
            ),
          ),
        ),
      ),
      body: StreamBuilder<List<ActiveBooking>>(
        stream: BookingService().streamUserBookings(currentUserId),
        builder: (context, snapshot) {
          final adminOrders = AdminRepository().orders;
          final Map<String, ActiveBooking> mergedById = {};
          final Map<String, AdminOrderRecord> adminRecordById = {};

          for (final rec in adminOrders) {
            final b = rec.booking;
            final belongsToUser = currentUserId == null ||
                b.userId == null ||
                b.userId == currentUserId ||
                (rec.customerName == _userName && b.userId != 'admin_manual');
            if (belongsToUser) {
              mergedById[b.orderId] = b;
              adminRecordById[b.orderId] = rec;
            }
          }
          for (final b in (snapshot.data ?? _activeBookings)) {
            mergedById.putIfAbsent(b.orderId, () => b);
          }

          final allBookings = mergedById.values.toList()
            ..sort((a, b) {
              final at = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              final bt = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              return bt.compareTo(at);
            });

          final filteredList = allBookings.where((b) {
            final rec = adminRecordById[b.orderId];
            final isCancelled = rec?.isCancelled ?? false;
            if (_selectedOrdersFilterIndex == 0) {
              return !isCancelled && b.status != BookingStatus.completed;
            } else {
              return isCancelled || b.status == BookingStatus.completed;
            }
          }).toList();

          if (filteredList.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF1F5F9),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _selectedOrdersFilterIndex == 0
                            ? Icons.cleaning_services_outlined
                            : Icons.assignment_turned_in_outlined,
                        size: 42,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _selectedOrdersFilterIndex == 0
                          ? 'Belum Ada Pesanan Berjalan'
                          : 'Belum Ada Riwayat Selesai',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _selectedOrdersFilterIndex == 0
                          ? 'Pesan layanan kebersihan pertama Anda dan pantau mitra secara real-time.'
                          : 'Seluruh pesanan yang telah tuntas dibersihkan akan tercatat rapi di sini.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    if (_selectedOrdersFilterIndex == 0) ...[
                      const SizedBox(height: 18),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F766E),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                        onPressed: () => setState(() => _currentBottomNavIndex = 0),
                        child: const Text('Pesan Layanan Sekarang', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: filteredList.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final booking = filteredList[index];
              return _buildBookingCard(booking, adminRecord: adminRecordById[booking.orderId]);
            },
          );
        },
      ),
    );
  }

  Widget _buildOrdersTabFilterButton(int index, String label, IconData icon) {
    final isSelected = _selectedOrdersFilterIndex == index;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _selectedOrdersFilterIndex = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF0F766E) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: isSelected ? Colors.white : const Color(0xFF64748B)),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBookingCard(ActiveBooking booking, {AdminOrderRecord? adminRecord}) {
    final isCancelled = adminRecord?.isCancelled ?? false;
    final warrantyStatus = adminRecord?.warrantyStatus ?? WarrantyClaimStatus.none;
    final isCompleted = !isCancelled && booking.status == BookingStatus.completed;

    Color badgeBg;
    Color badgeText;
    String statusText;
    if (isCancelled) {
      badgeBg = const Color(0xFFFEE2E2);
      badgeText = const Color(0xFFB91C1C);
      statusText = 'Dibatalkan';
    } else {
      statusText = booking.status.label;
      switch (booking.status) {
        case BookingStatus.confirmed:
          badgeBg = const Color(0xFFCCFBF1);
          badgeText = const Color(0xFF0F766E);
          break;
        case BookingStatus.onTheWay:
          badgeBg = const Color(0xFFE0F2FE);
          badgeText = const Color(0xFF0284C7);
          break;
        case BookingStatus.inProgress:
          badgeBg = const Color(0xFFFEF3C7);
          badgeText = const Color(0xFFD97706);
          break;
        case BookingStatus.completed:
          badgeBg = const Color(0xFFDCFCE7);
          badgeText = const Color(0xFF15803D);
          break;
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: ID + Status Badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F766E).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    booking.orderId,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F766E),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: badgeText,
                    ),
                  ),
                ),
              ],
            ),
            if (!isCancelled && warrantyStatus != WarrantyClaimStatus.none) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: warrantyStatus == WarrantyClaimStatus.refunded
                      ? const Color(0xFFFEE2E2)
                      : const Color(0xFFFEF7EC),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: warrantyStatus == WarrantyClaimStatus.refunded
                        ? const Color(0xFFFECACA)
                        : const Color(0xFFFDE68A),
                  ),
                ),
                child: Text(
                  'Garansi 24 Jam: ${warrantyStatus.label}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: warrantyStatus == WarrantyClaimStatus.refunded
                        ? const Color(0xFFB91C1C)
                        : const Color(0xFFB45309),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),

            // Service Title & Property Label
            Text(
              booking.serviceTitle,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              booking.propertyLabel,
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 8),

            // Address Row
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF64748B)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    booking.address,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF334155)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            // Mitra Info & Rating jika selesai
            if (isCompleted && booking.userRating != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF59E0B)),
                    const SizedBox(width: 4),
                    Text(
                      '${booking.userRating!.toStringAsFixed(1)} / 5.0',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '"${booking.userReview ?? 'Puas dengan pelayanan'}"',
                        style: const TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: Color(0xFF78350F)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 10),
            // Quick order feature chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.call_split_rounded, size: 14, color: Color(0xFF16A34A)),
                    label: const Text('Split Bill', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                    backgroundColor: const Color(0xFFF0FDF4),
                    side: const BorderSide(color: Color(0xFFBBF7D0)),
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        constraints: const BoxConstraints(maxWidth: 480),
                        builder: (ctx) => SplitBillSheet(
                          totalAmount: booking.totalPrice,
                          orderId: booking.orderId,
                          serviceTitle: booking.serviceTitle,
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                  ActionChip(
                    avatar: const Icon(Icons.chat_bubble_outline_rounded, size: 14, color: Color(0xFF0F766E)),
                    label: Text(
                      () {
                        final count = AdminRepository()
                            .orderChatMessages(booking.orderId)
                            .length;
                        return count > 0 ? 'Chat Mitra ($count)' : 'Chat Mitra';
                      }(),
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF0F766E)),
                    ),
                    backgroundColor: const Color(0xFFF0FDFA),
                    side: const BorderSide(color: Color(0xFF99F6E4)),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => LiveChatScreen(
                            interlocutorName: booking.cleaner.id == 'cleaner_default'
                                ? 'Menunggu Mitra Kebersihan'
                                : booking.cleaner.name,
                            orderId: booking.orderId,
                            customerEmail: _currentUserEmail,
                            customerName: _userName,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                  ActionChip(
                    avatar: const Icon(Icons.shield_rounded, size: 14, color: Color(0xFF2563EB)),
                    label: const Text('Cek Mitra', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                    backgroundColor: const Color(0xFFEFF6FF),
                    side: const BorderSide(color: Color(0xFFBFDBFE)),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => CleanerVerificationDialog(cleaner: booking.cleaner),
                      );
                    },
                  ),
                ],
              ),
            ),

            const Divider(height: 18, color: Color(0xFFF1F5F9)),

            // Footer Row: Price + Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('TOTAL BAYAR', style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: Color(0xFF94A3B8))),
                    Text(
                      'Rp ${booking.totalPrice.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFF0F766E)),
                    ),
                  ],
                ),
                Row(
                  children: [
                    if (isCancelled)
                      const Text(
                        'Selesai (Dibatalkan)',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                      )
                    else if (!isCompleted) ...[
                      if (booking.status == BookingStatus.confirmed)
                        TextButton(
                          onPressed: () {
                            AdminRepository().cancelCustomerOrder(booking.orderId);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Pesanan berhasil dibatalkan.'),
                                backgroundColor: Color(0xFFDC2626),
                              ),
                            );
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFFDC2626),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          child: const Text('Batalkan', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                        ),
                      const SizedBox(width: 4),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0F766E),
                          side: const BorderSide(color: Color(0xFF0F766E)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => OrderTrackingScreen(booking: booking),
                            ),
                          );
                        },
                        icon: const Icon(Icons.route_outlined, size: 14),
                        label: const Text('Lacak Status', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                      ),
                    ] else ...[
                      if (warrantyStatus == WarrantyClaimStatus.none) ...[
                        TextButton(
                          onPressed: () => _openWarrantyClaimModal(booking),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFFB45309),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          child: const Text('Klaim Garansi', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(width: 4),
                      ],
                      if (booking.userRating == null)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0F766E),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          ),
                          onPressed: () => _showRatingModal(booking),
                          icon: const Icon(Icons.star_rounded, size: 14, color: Color(0xFFFDE047)),
                          label: const Text('Beri Rating ⭐', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                        )
                      else
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF0F766E),
                            side: const BorderSide(color: Color(0xFF0F766E)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          ),
                          onPressed: () => _showRatingModal(booking),
                          child: const Text('Ubah Ulasan', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600)),
                        ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Modal Pemberian Rating & Ulasan Bintang
  void _showRatingModal(ActiveBooking booking) {
    double selectedRating = booking.userRating ?? 5.0;
    final reviewController = TextEditingController(text: booking.userReview ?? '');
    final quickTags = ['Tepat Waktu', 'Sangat Kinclong', 'Mitra Ramah', 'Peralatan Higienis', 'Hasil Memuaskan'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(width: 36, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
                  const SizedBox(height: 14),
                  const Text('Beri Ulasan Pembersihan', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                  const SizedBox(height: 4),
                  Text(booking.serviceTitle, style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                  const SizedBox(height: 14),

                  // 5 Star Rating Selector
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (i) {
                      final starIndex = i + 1;
                      final isFilled = starIndex <= selectedRating;
                      return IconButton(
                        onPressed: () => setModalState(() => selectedRating = starIndex.toDouble()),
                        icon: Icon(
                          isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: isFilled ? const Color(0xFFF59E0B) : const Color(0xFFCBD5E1),
                          size: 36,
                        ),
                      );
                    }),
                  ),
                  Text(
                    selectedRating == 5
                        ? 'Sangat Puas! ⭐⭐⭐⭐⭐'
                        : selectedRating >= 4
                            ? 'Bagus & Bersih! ⭐⭐⭐⭐'
                            : 'Cukup Memuaskan ⭐⭐⭐',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFFD97706)),
                  ),
                  const SizedBox(height: 12),

                  // Quick Tag Chips
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: quickTags.map((tag) {
                      final isUsed = reviewController.text.contains(tag);
                      return ActionChip(
                        label: Text(tag, style: TextStyle(fontSize: 10, color: isUsed ? Colors.white : const Color(0xFF334155))),
                        backgroundColor: isUsed ? const Color(0xFF0F766E) : const Color(0xFFF1F5F9),
                        onPressed: () {
                          setModalState(() {
                            if (reviewController.text.isEmpty) {
                              reviewController.text = tag;
                            } else if (!reviewController.text.contains(tag)) {
                              reviewController.text = '${reviewController.text}, $tag';
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),

                  // Review Input Box
                  TextField(
                    controller: reviewController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'Tulis kesan hasil kerja mitra JoCleanCare...',
                      hintStyle: const TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.all(10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 14),

                  // Submit Button
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 42),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                    ),
                    onPressed: () async {
                      await AdminRepository().submitOrderRating(
                        orderId: booking.orderId,
                        rating: selectedRating,
                        reviewText: reviewController.text.trim().isEmpty
                            ? 'Puas dengan pelayanan'
                            : reviewController.text.trim(),
                      );
                      if (!mounted) return;
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Terima kasih! Ulasan bintang berhasil dikirim ke mitra.'),
                          backgroundColor: Color(0xFF0F766E),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    child: const Text('Kirim Ulasan & Rating', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openWarrantyClaimModal(ActiveBooking booking) {
    final reasonCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Klaim Garansi 24 Jam (${booking.orderId})',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        content: TextField(
          controller: reasonCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Bagian yang kurang bersih / keluhan',
            hintText: 'Contoh: Lantai kamar mandi masih licin',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD97706),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              AdminRepository().claimOrderWarranty(
                booking.orderId,
                reason: reasonCtrl.text.trim(),
              );
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Klaim garansi diteruskan ke Admin Operasi.'),
                  backgroundColor: Color(0xFF0F766E),
                ),
              );
            },
            child: const Text('Kirim Klaim Garansi'),
          ),
        ],
      ),
    );
  }

  // ================= TAB 3: PESAN / CHAT DUKUNGAN ADMIN & MITRA =================
  Widget _buildMessagesTab() {
    final repo = AdminRepository();
    final customerTickets = repo.ticketsForCustomer(email: _currentUserEmail);
    final latestTicket = customerTickets.isNotEmpty ? customerTickets.first : null;
    final hasRepliedTicket = latestTicket?.status == TicketStatus.replied;
    final assignedActiveOrders = repo.orders
        .where(
          (o) =>
              !o.isCancelled &&
              o.isAssigned &&
              o.booking.status != BookingStatus.completed &&
              o.booking.userId != 'admin_manual',
        )
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Pesan & Dukungan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Chatroom Card CS & Admin JoCleanCare (sinkron ke Inbox Admin)
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x06000000),
                  blurRadius: 10,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  _markAdminMessageAsReadPermanently();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => LiveChatScreen(
                        interlocutorName: 'Admin & CS JoCleanCare',
                        orderId: 'CS-SUPPORT-24H',
                        customerEmail: _currentUserEmail,
                        customerName: _userName,
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: const BoxDecoration(
                              color: Color(0xFF0F766E),
                              shape: BoxShape.circle,
                            ),
                            child: const Center(
                              child: Text(
                                'JC',
                                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              width: 13,
                              height: 13,
                              decoration: BoxDecoration(
                                color: const Color(0xFF16A34A),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Admin & CS JoCleanCare',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                                  ),
                                ),
                                Row(
                                  children: [
                                    if (hasRepliedTicket || _hasUnreadAdminMessage)
                                      Container(
                                        margin: const EdgeInsets.only(right: 6),
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEF4444),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Text(
                                          'BALASAN',
                                          style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Colors.white),
                                        ),
                                      ),
                                    Text(
                                      latestTicket?.status.label ?? 'Online',
                                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF16A34A)),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              latestTicket == null
                                  ? 'Ketuk untuk mengirim pesan langsung ke Inbox Admin & CS JoCleanCare.'
                                  : (latestTicket.adminReply ?? '').isNotEmpty
                                      ? 'Admin: ${latestTicket.adminReply}'
                                      : 'Anda: ${latestTicket.lastMessage}',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.35),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'Tersinkron ke Admin Console • Bantuan 24 Jam',
                                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (assignedActiveOrders.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text(
              'Koordinasi Mitra Pesanan Aktif',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 8),
            for (final rec in assignedActiveOrders)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFE6F4F1),
                    child: Text(
                      rec.booking.cleaner.avatarInitials,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F766E),
                      ),
                    ),
                  ),
                  title: Text(
                    '${rec.booking.cleaner.name} • ${rec.booking.orderId}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${rec.booking.serviceTitle} (${rec.booking.status.label})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => LiveChatScreen(
                          interlocutorName: rec.booking.cleaner.name,
                          orderId: rec.booking.orderId,
                          customerEmail: _currentUserEmail,
                          customerName: _userName,
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ],
      ),
    );
  }

  // ================= TAB 4: PROFIL AKUN SAYA =================
  Widget _buildProfileTab() {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Profil Pengguna', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // User Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFF0F766E),
                  child: Text(
                    _userName.isNotEmpty ? _userName[0].toUpperCase() : 'U',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _userName,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _currentUserEmail ?? 'Akun Terdaftar',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Pelanggan JoCleanCare Terverifikasi',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF15803D)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Menu Options
          Material(
            color: Colors.white,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                _buildProfileMenuItem(
                  Icons.home_outlined,
                  'Alamat Tersimpan (Kos, Rumah)',
                  onTap: _openSavedAddressesModal,
                ),
                _buildDivider(),
                _buildProfileMenuItem(
                  Icons.payment_outlined,
                  'Metode Pembayaran (QRIS, E-Wallet, VA)',
                  onTap: _openPaymentMethodsModal,
                ),
                _buildDivider(),
                _buildProfileMenuItem(
                  Icons.card_giftcard_outlined,
                  'Kupon & Promo Saya',
                  onTap: _openMyCouponsModal,
                ),
                _buildDivider(),
                _buildProfileMenuItem(
                  Icons.help_outline_rounded,
                  'Pusat Bantuan & FAQ',
                  onTap: _openFaqSupportModal,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Logout Button
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFEE2E2),
              foregroundColor: const Color(0xFFDC2626),
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              await AuthService().signOut();
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const CustomerAuthScreen()),
                );
              }
            },
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Keluar dari Akun', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileMenuItem(IconData icon, String title, {required VoidCallback onTap}) {
    return ListTile(
      leading: Icon(icon, size: 20, color: const Color(0xFF475569)),
      title: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
      trailing: const Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFF94A3B8)),
      onTap: onTap,
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 1, indent: 50, color: Color(0xFFF1F5F9));
  }

  // ================= BOTTOM NAVIGATION BAR ALA SUPERAPP =================
  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _currentBottomNavIndex,
        onTap: (index) => setState(() => _currentBottomNavIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF0F766E),
        unselectedItemColor: const Color(0xFF94A3B8),
        selectedFontSize: 11,
        unselectedFontSize: 11,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
        elevation: 0,
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long_rounded),
            label: 'Aktivitas',
          ),
          BottomNavigationBarItem(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.chat_bubble_outline_rounded),
                if (_hasUnreadAdminMessage ||
                    AdminRepository()
                        .ticketsForCustomer(email: _currentUserEmail)
                        .any((t) => t.status == TicketStatus.replied))
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            activeIcon: const Icon(Icons.chat_bubble_rounded),
            label: 'Pesan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Akun',
          ),
        ],
      ),
    );
  }

  // Gelembung notifikasi presisi di dalam frame HP
  Widget _buildInFrameNotificationBubble() {
    return Positioned.fill(
      child: GestureDetector(
        onTap: () => setState(() => _showNotificationsFlyout = false),
        behavior: HitTestBehavior.opaque,
        child: Container(
          color: Colors.black26,
          alignment: Alignment.topRight,
          padding: const EdgeInsets.only(top: 60, right: 12, left: 12),
          child: GestureDetector(
            onTap: () {}, // Prevent dismissal when tapping inside bubble
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x28000000),
                    blurRadius: 20,
                    offset: Offset(0, 6),
                  ),
                ],
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: const [
                            Icon(Icons.notifications_active_outlined, size: 18, color: Color(0xFF0F766E)),
                            SizedBox(width: 8),
                            Text(
                              'Pemberitahuan',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                        InkWell(
                          onTap: () => setState(() => _showNotificationsFlyout = false),
                          borderRadius: BorderRadius.circular(20),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.close_rounded, size: 18, color: Color(0xFF64748B)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  if (_notifications.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                      child: Center(
                        child: Text(
                          'Belum ada pemberitahuan baru.',
                          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                        ),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      itemCount: _notifications.length,
                      separatorBuilder: (_, __) => const Divider(height: 1, indent: 52, color: Color(0xFFF8FAFC)),
                      itemBuilder: (context, idx) {
                        final item = _notifications[idx];
                      final color = item['color'] as Color;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(item['icon'] as IconData, size: 16, color: color),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item['title'] as String,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0F172A),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Text(
                                        item['time'] as String,
                                        style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item['message'] as String,
                                    style: const TextStyle(fontSize: 11, color: Color(0xFF475569), height: 1.3),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  // Footer
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: TextButton(
                      onPressed: () {
                        setState(() {
                          _showNotificationsFlyout = false;
                        });
                      },
                      child: const Text(
                        'Tutup',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F766E),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ================= 1. MODAL ALAMAT TERSIMPAN =================
  void _openSavedAddressesModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 480),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.location_on_outlined, color: Color(0xFF0F766E), size: 22),
                          SizedBox(width: 8),
                          Text(
                            'Alamat Layanan Tersimpan',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Color(0xFF64748B), size: 20),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Text(
                    'Pilih alamat tujuan kunjungan mitra kebersihan',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 16),
                  if (_savedAddresses.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: const [
                          Icon(Icons.location_off_outlined, size: 40, color: Color(0xFF94A3B8)),
                          SizedBox(height: 10),
                          Text(
                            'Belum Ada Alamat Tersimpan',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Tambahkan alamat kos atau rumah Anda agar mitra dapat langsung menuju lokasi dengan akurat.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, color: Color(0xFF64748B), height: 1.3),
                          ),
                        ],
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _savedAddresses.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final addr = _savedAddresses[index];
                        final isSelected = _selectedAddressIndex == index;
                        return GestureDetector(
                          onTap: () {
                            setState(() => _selectedAddressIndex = index);
                            setModalState(() {});
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF0F766E).withValues(alpha: 0.06) : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF0F766E) : const Color(0xFFE2E8F0),
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                                  color: isSelected ? const Color(0xFF0F766E) : const Color(0xFF94A3B8),
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            addr['label']!,
                                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                                          ),
                                          if (index == 0) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFDCFCE7),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: const Text(
                                                'Utama',
                                                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(0xFF15803D)),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        addr['address']!,
                                        style: const TextStyle(fontSize: 12, color: Color(0xFF334155), height: 1.3),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Patokan: ${addr['notes']!}',
                                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontStyle: FontStyle.italic),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0F766E),
                      side: const BorderSide(color: Color(0xFF0F766E)),
                      minimumSize: const Size(double.infinity, 44),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      _showAddNewAddressDialog();
                    },
                    icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                    label: const Text('Tambah Alamat Baru', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showAddNewAddressDialog({VoidCallback? onSuccess}) {
    final labelCtrl = TextEditingController();
    final addrCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    DiyZone selectedZone = DiyZone.sleman;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) => AlertDialog(
            title: const Text('Tambah Alamat Baru', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: labelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Label Alamat (Contoh: Kos Baru, Rumah)',
                      labelStyle: TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<DiyZone>(
                    initialValue: selectedZone,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Wilayah / Klaster Layanan DIY',
                      labelStyle: TextStyle(fontSize: 12),
                    ),
                    items: DiyZone.values
                        .map((z) => DropdownMenuItem(value: z, child: Text(z.label)))
                        .toList(),
                    onChanged: (z) {
                      if (z != null) setModalState(() => selectedZone = z);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: addrCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Alamat Lengkap',
                      labelStyle: TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Patokan / Catatan Kamar',
                      labelStyle: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Batal', style: TextStyle(color: Color(0xFF64748B))),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F766E),
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  if (labelCtrl.text.isNotEmpty && addrCtrl.text.isNotEmpty) {
                    setState(() {
                      _savedAddresses.add({
                        'label': labelCtrl.text.trim(),
                        'address': '${addrCtrl.text.trim()}, ${selectedZone.label}',
                        'notes': notesCtrl.text.trim().isEmpty ? '-' : notesCtrl.text.trim(),
                        'type': selectedZone.label,
                        'zone': selectedZone.name,
                      });
                      _selectedAddressIndex = _savedAddresses.length - 1;
                    });
                    Navigator.pop(context);
                    if (onSuccess != null) {
                      onSuccess();
                    } else {
                      _openSavedAddressesModal();
                    }
                  }
                },
                child: const Text('Simpan Alamat'),
              ),
            ],
          ),
        );
      },
    );
  }

  // Dialog Peringatan Wajib Alamat Sebelum Memesan
  void _showAddressRequiredDialog({required VoidCallback onAddressSaved}) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFFFEF2F2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.location_off_rounded, size: 36, color: Color(0xFFDC2626)),
              ),
              const SizedBox(height: 14),
              const Text(
                'Alamat Layanan Belum Diatur',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              const Text(
                'Mitra kebersihan membutuhkan alamat lengkap kos atau rumah Anda agar dapat menuju ke lokasi dengan tepat.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.4),
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Nanti Saja', style: TextStyle(color: Color(0xFF64748B))),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                Navigator.pop(context);
                _showAddNewAddressDialog(onSuccess: onAddressSaved);
              },
              icon: const Icon(Icons.add_location_alt_rounded, size: 16),
              label: const Text('Isi Alamat Sekarang', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        );
      },
    );
  }

  // ================= 2. MODAL METODE PEMBAYARAN =================
  void _openPaymentMethodsModal({VoidCallback? onBackToCheckout}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 480),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.payment_rounded, color: Color(0xFF0F766E), size: 22),
                          SizedBox(width: 8),
                          Text(
                            'Metode Pembayaran',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Color(0xFF64748B), size: 20),
                        onPressed: () {
                          Navigator.pop(context);
                          if (onBackToCheckout != null) {
                            onBackToCheckout();
                          }
                        },
                      ),
                    ],
                  ),
                  const Text(
                    'Terhubung dengan Payment Gateway resmi (QRIS, E-Wallet, VA Bank)',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 16),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _paymentMethods.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = _paymentMethods[index];
                        final isSelected = _selectedPaymentMethodIndex == index;
                        final Color color = item['color'] as Color;
                        return GestureDetector(
                          onTap: () {
                            setState(() => _selectedPaymentMethodIndex = index);
                            setModalState(() {});
                            if (onBackToCheckout != null) {
                              Navigator.pop(context);
                              onBackToCheckout();
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isSelected ? color.withValues(alpha: 0.06) : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected ? color : const Color(0xFFE2E8F0),
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(item['icon'] as IconData, color: color, size: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item['title'] as String,
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item['subtitle'] as String,
                                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  isSelected ? Icons.check_circle_rounded : Icons.radio_button_off,
                                  color: isSelected ? color : const Color(0xFFCBD5E1),
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(Icons.verified_user_rounded, size: 20, color: Color(0xFF16A34A)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Pembayaran Resmi & Terverifikasi Otomatis',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF166534),
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Didukung payment gateway berlisensi Bank Indonesia. Pembayaran terverifikasi instan tanpa perlu kirim bukti transfer manual.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF15803D),
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ================= 3. MODAL KUPON & PROMO SAYA =================
  void _openMyCouponsModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 480),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.card_giftcard_rounded, color: Color(0xFF0F766E), size: 22),
                          SizedBox(width: 8),
                          Text(
                            'Kupon & Promo Saya',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Color(0xFF64748B), size: 20),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Text(
                    'Gunakan kupon saat memesan. Kupon yang telah diklaim/dipakai akan otomatis hangus.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 16),
                  Builder(
                    builder: (context) {
                      final coupons = _activeVouchers;
                      if (coupons.isEmpty) {
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Column(
                            children: const [
                              Icon(Icons.local_offer_outlined, size: 40, color: Color(0xFF94A3B8)),
                              SizedBox(height: 10),
                              Text(
                                'Belum Ada Kupon Promo Aktif',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Promo yang diterbitkan oleh Admin akan tampil di sini.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                              ),
                            ],
                          ),
                        );
                      }
                      return Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: coupons.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final coupon = coupons[index];
                            final Color color = coupon.isPersonal
                                ? const Color(0xFFB45309)
                                : const Color(0xFF0F766E);
                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: coupon.isPersonal ? const Color(0xFFFFFBEB) : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: coupon.isPersonal
                                      ? const Color(0xFFFCD34D)
                                      : const Color(0xFFCBD5E1),
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x06000000),
                                    blurRadius: 8,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          coupon.isPersonal
                                              ? 'KHUSUS UNTUKMU'
                                              : coupon.targetSegment.toUpperCase(),
                                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color),
                                        ),
                                      ),
                                      Text(
                                        'Berlaku s/d ${coupon.expiresAt}',
                                        style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    coupon.title,
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    coupon.isPercentage
                                        ? 'Diskon ${coupon.discountValue}% • Min. order Rp ${coupon.minOrder}'
                                        : 'Potongan Rp ${coupon.discountValue} • Min. order Rp ${coupon.minOrder}',
                                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF1F5F9),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: const Color(0xFFE2E8F0)),
                                        ),
                                        child: Text(
                                          coupon.code,
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F172A), letterSpacing: 1),
                                        ),
                                      ),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                          backgroundColor: const Color(0xFF0F766E),
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            _pendingVoucherCode = coupon.code;
                                            _currentBottomNavIndex = 0;
                                          });
                                          Navigator.pop(context);
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text('Kode "${coupon.code}" dipilih & otomatis terpasang saat Checkout.'),
                                              backgroundColor: const Color(0xFF0F766E),
                                              behavior: SnackBarBehavior.floating,
                                            ),
                                          );
                                        },
                                        child: const Text('Gunakan Kode', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ================= 4. MODAL PUSAT BANTUAN & FAQ =================
  void _openFaqSupportModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 480),
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.help_outline_rounded, color: Color(0xFF0F766E), size: 22),
                      SizedBox(width: 8),
                      Text(
                        'Pusat Bantuan & FAQ',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFF64748B), size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Text(
                'Pertanyaan umum seputar layanan dan dukungan mitra 24/7',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _faqItems.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final faq = _faqItems[index];
                    return Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: ExpansionTile(
                        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
                        title: Text(
                          faq['q']!,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                            child: Text(
                              faq['a']!,
                              style: const TextStyle(fontSize: 11, color: Color(0xFF475569), height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              // Direct WhatsApp Support Button
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () async {
                  final String message = Uri.encodeComponent(
                    'Halo Admin & CS JoCleanCare, saya customer butuh bantuan seputar layanan kebersihan. Mohon infonya ya kak. Terima kasih!',
                  );
                  final Uri waUri = Uri.parse('https://wa.me/6285382191181?text=$message');
                  if (await canLaunchUrl(waUri)) {
                    await launchUrl(waUri, mode: LaunchMode.externalApplication);
                  } else {
                    await launchUrl(waUri, mode: LaunchMode.platformDefault);
                  }
                },
                icon: const Icon(Icons.chat_rounded, size: 18),
                label: const Text('Hubungi CS JoCleanCare via WhatsApp', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ),
            ],
          ),
        );
      },
    );
  }

  // ================= 5. FLOATING CART ACTION BUTTON =================
  Widget _buildFloatingCartButton() {
    final int totalCount = _cartItems.length;
    final int totalAmount = _cartItems.fold(0, (sum, item) => sum + item.totalPrice);
    final bool hasItems = _cartItems.isNotEmpty;

    return GestureDetector(
      onTap: _openCartModal,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: EdgeInsets.symmetric(horizontal: hasItems ? 14 : 12, vertical: hasItems ? 10 : 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0F766E), Color(0xFF115E59)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [
            BoxShadow(
              color: Color(0x330F766E),
              blurRadius: 14,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  hasItems ? Icons.shopping_cart_rounded : Icons.shopping_bag_outlined,
                  color: Colors.white,
                  size: 22,
                ),
                if (hasItems)
                  Positioned(
                    top: -6,
                    right: -6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$totalCount',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
            if (hasItems) ...[
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Keranjang', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white70)),
                  Text(
                    'Rp ${totalAmount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(width: 8),
              const Text(
                'Keranjang',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ================= 6. MODAL LEMBAR KERANJANG BELANJA =================
  void _openCartModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 480),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final int cartTotal = _cartItems.fold(0, (sum, item) => sum + item.totalPrice);

            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.shopping_bag_outlined, color: Color(0xFF0F766E), size: 22),
                          const SizedBox(width: 8),
                          Text(
                            'Keranjang Pesanan (${_cartItems.length})',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Color(0xFF64748B), size: 20),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Text(
                    'Daftar seluruh paket layanan kebersihan yang siap dipesan bersamaan',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 14),
                  if (_cartItems.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        children: const [
                          Icon(Icons.remove_shopping_cart_outlined, size: 40, color: Color(0xFF94A3B8)),
                          SizedBox(height: 8),
                          Text('Keranjang Masih Kosong', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _cartItems.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = _cartItems[index];
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.serviceTitle,
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                                      ),
                                      Text(
                                        item.unit.label,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0F766E)),
                                      ),
                                      if (item.addons.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 4),
                                          child: Text(
                                            '+ Addon: ${item.addons.map((a) => a.name).join(", ")}',
                                            style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                                          ),
                                        ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Rp ${item.totalPrice.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}',
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFDC2626), size: 20),
                                  onPressed: () {
                                    setState(() => _cartItems.removeAt(index));
                                    setModalState(() {});
                                    if (_cartItems.isEmpty) Navigator.pop(context);
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 16),
                  if (_cartItems.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('TOTAL PEMBAYARAN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
                        Text(
                          'Rp ${cartTotal.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F766E)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F766E),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 46),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        if (_savedAddresses.isEmpty) {
                          _showAddressRequiredDialog(
                            onAddressSaved: () {
                              final activeAddr = _savedAddresses[_selectedAddressIndex.clamp(0, _savedAddresses.length - 1)];
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => _buildCheckoutScreen(
                                    items: List.from(_cartItems),
                                    activeAddr: activeAddr,
                                    onBookingCreated: (booking) {
                                      setState(() {
                                        _activeBookings.insert(0, booking);
                                        _cartItems.clear();
                                        _currentBottomNavIndex = 1;
                                      });
                                    },
                                  ),
                                ),
                              );
                            },
                          );
                        } else {
                          final activeAddr = _savedAddresses[_selectedAddressIndex.clamp(0, _savedAddresses.length - 1)];
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => _buildCheckoutScreen(
                                items: List.from(_cartItems),
                                activeAddr: activeAddr,
                                onBookingCreated: (booking) {
                                  setState(() {
                                    _activeBookings.insert(0, booking);
                                    _cartItems.clear();
                                    _currentBottomNavIndex = 1;
                                  });
                                },
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text('Lanjut ke Pembayaran', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

}
