import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/admin_models.dart';
import '../models/customer_models.dart';
import 'booking_service.dart';

class AdminRepository extends ChangeNotifier {
  static final AdminRepository _instance = AdminRepository._internal();
  factory AdminRepository() => _instance;

  AdminRepository._internal() {
    _seedInitialData();
    syncFromBookingService();
    _bookingSub = BookingService().streamAllBookings().listen(_mergeLiveBookings);
    _loadFuture = _loadFromPrefs();
  }

  static const String _storageKey = 'jocleancare_admin_state_v2';
  static const double platformFeeRate = 0.15;

  static const CleanerProfile unassignedCleanerPlaceholder = CleanerProfile(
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

  final BookingService _bookingService = BookingService();
  StreamSubscription<List<ActiveBooking>>? _bookingSub;
  final Random _random = Random();
  Future<void>? _loadFuture;
  bool _isLoaded = false;

  // Sinkronisasi real-time antar portal (Flutter :8080 <-> Admin :5173 <-> Mitra :5174)
  static const String defaultSyncServerUrl = String.fromEnvironment(
    'SYNC_SERVER_URL',
    defaultValue: 'http://localhost:4100',
  );

  static String resolveDefaultSyncUrl() {
    if (defaultSyncServerUrl != 'http://localhost:4100') {
      return defaultSyncServerUrl;
    }
    if (kIsWeb) {
      final host = Uri.base.host.toLowerCase();
      if (host.isNotEmpty && host != 'localhost' && host != '127.0.0.1') {
        return Uri.base.origin;
      }
    }
    return defaultSyncServerUrl;
  }

  bool _realtimeSyncEnabled = false;
  String _syncBaseUrl = defaultSyncServerUrl;
  http.Client _httpClient = http.Client();
  Timer? _syncPollTimer;
  int _remoteSyncVersion = 0;
  bool _isPushingToServer = false;
  bool _pendingPushToServer = false;

  bool get isLoaded => _isLoaded;
  bool get isRealtimeSyncActive => _realtimeSyncEnabled;
  int get remoteSyncVersion => _remoteSyncVersion;

  late List<AdminCleanerAccount> _cleaners;
  late List<AdminOrderRecord> _orders;
  late List<AdminServicePricing> _services;
  late List<AdminVoucher> _vouchers;
  late List<AdminRewardItem> _rewards;
  late AdminAqiConfig _aqiConfig;
  late List<AdminPayoutRequest> _payouts;
  late List<KosBulkOrder> _bulkOrders;
  late List<KosIncident> _incidents;
  late List<CustomerDirectoryEntry> _customers;
  late List<AdminSupportTicket> _tickets;
  late List<AdminAuditEntry> _auditLogs;

  List<AdminCleanerAccount> get cleaners => List.unmodifiable(_cleaners);
  List<AdminOrderRecord> get orders => List.unmodifiable(_orders);
  List<AdminServicePricing> get services => List.unmodifiable(_services);
  List<AdminVoucher> get vouchers => List.unmodifiable(_vouchers);
  List<AdminRewardItem> get rewards => List.unmodifiable(_rewards);
  AdminAqiConfig get aqiConfig => _aqiConfig;
  List<AdminPayoutRequest> get payouts => List.unmodifiable(_payouts);
  List<KosBulkOrder> get bulkOrders => List.unmodifiable(_bulkOrders);
  List<KosIncident> get incidents => List.unmodifiable(_incidents);
  List<CustomerDirectoryEntry> get customers => List.unmodifiable(_customers);
  List<AdminSupportTicket> get tickets => List.unmodifiable(_tickets);
  List<AdminAuditEntry> get auditLogs => List.unmodifiable(_auditLogs);

  Future<void> ensureLoaded() {
    if (_isLoaded) return Future.value();
    _loadFuture ??= _loadFromPrefs();
    return _loadFuture!;
  }

  int get activeOrderCount => _orders
      .where((o) => !o.isCancelled && o.booking.status != BookingStatus.completed)
      .length;

  int get pendingMitraCount => _cleaners
      .where((c) => c.verificationStatus == CleanerVerificationStatus.pending)
      .length;

  int get pendingPayoutCount =>
      _payouts.where((p) => p.status == PayoutStatus.pending).length;

  int get openIncidentCount =>
      _incidents.where((i) => i.status != KosIncidentStatus.done).length;

  int get openTicketCount =>
      _tickets.where((t) => t.status != TicketStatus.resolved).length;

  int get activeCleanersCount => _cleaners
      .where((c) => c.verificationStatus == CleanerVerificationStatus.verified && c.isOnDuty)
      .length;

  AdminCleanerAccount? findCleanerByEmail(String? email) {
    final normalized = (email ?? '').trim().toLowerCase();
    if (normalized.isEmpty) return null;
    for (final cleaner in _cleaners) {
      if (cleaner.email.trim().toLowerCase() == normalized) {
        return cleaner;
      }
    }
    return null;
  }

  bool isCleanerEmail(String? email) => findCleanerByEmail(email) != null;

  static String normalizePhoneDigits(String? phone) {
    final digits = (phone ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('62')) return digits.substring(2);
    if (digits.startsWith('0')) return digits.substring(1);
    return digits;
  }

  CustomerDirectoryEntry? findCustomerByEmail(String? email) {
    final normalized = (email ?? '').trim().toLowerCase();
    if (normalized.isEmpty) return null;
    for (final c in _customers) {
      if (c.email.trim().toLowerCase() == normalized) return c;
    }
    return null;
  }

  CustomerDirectoryEntry? findCustomerByPhone(String? phone) {
    final key = normalizePhoneDigits(phone);
    if (key.isEmpty) return null;
    for (final c in _customers) {
      if (normalizePhoneDigits(c.phoneNumber) == key) return c;
    }
    return null;
  }

  AdminCleanerAccount? findCleanerByPhone(String? phone) {
    final key = normalizePhoneDigits(phone);
    if (key.isEmpty) return null;
    for (final c in _cleaners) {
      if (normalizePhoneDigits(c.phoneNumber) == key) return c;
    }
    return null;
  }

  void syncFromBookingService() {
    _mergeLiveBookings(_bookingService.getCachedBookings());
  }

  bool get _hasAnyLocalData =>
      _cleaners.isNotEmpty ||
      _orders.isNotEmpty ||
      _services.isNotEmpty ||
      _vouchers.isNotEmpty ||
      _rewards.isNotEmpty ||
      _payouts.isNotEmpty ||
      _bulkOrders.isNotEmpty ||
      _incidents.isNotEmpty ||
      _customers.isNotEmpty ||
      _tickets.isNotEmpty ||
      _auditLogs.isNotEmpty;

  Map<String, dynamic> _exportStateMap() => {
        'cleaners': _cleaners.map((e) => e.toMap()).toList(),
        'orders': _orders.map((e) => e.toMap()).toList(),
        'services': _services.map((e) => e.toMap()).toList(),
        'vouchers': _vouchers.map((e) => e.toMap()).toList(),
        'rewards': _rewards.map((e) => e.toMap()).toList(),
        'aqiConfig': _aqiConfig.toMap(),
        'payouts': _payouts.map((e) => e.toMap()).toList(),
        'bulkOrders': _bulkOrders.map((e) => e.toMap()).toList(),
        'incidents': _incidents.map((e) => e.toMap()).toList(),
        'customers': _customers.map((e) => e.toMap()).toList(),
        'tickets': _tickets.map((e) => e.toMap()).toList(),
        'auditLogs': _auditLogs.map((e) => e.toMap()).toList(),
      };

  void _applyPayloadMap(
    Map<String, dynamic> data, {
    bool syncBookingsToService = false,
  }) {
    List<T> parseList<T>(String key, T Function(Map<String, dynamic>) builder) {
      final items = data[key];
      if (items is! List) return <T>[];
      return items
          .whereType<Map>()
          .map((m) => builder(Map<String, dynamic>.from(m)))
          .toList();
    }

    _cleaners = parseList('cleaners', AdminCleanerAccount.fromMap);
    _orders = parseList('orders', AdminOrderRecord.fromMap);
    _services = parseList('services', AdminServicePricing.fromMap);
    _vouchers = parseList('vouchers', AdminVoucher.fromMap);
    _rewards = parseList('rewards', AdminRewardItem.fromMap);
    _payouts = parseList('payouts', AdminPayoutRequest.fromMap);
    _bulkOrders = parseList('bulkOrders', KosBulkOrder.fromMap);
    _incidents = parseList('incidents', KosIncident.fromMap);
    _customers = parseList('customers', CustomerDirectoryEntry.fromMap);
    _tickets = parseList('tickets', AdminSupportTicket.fromMap);
    _auditLogs = parseList('auditLogs', AdminAuditEntry.fromMap);
    if (data['aqiConfig'] is Map) {
      _aqiConfig = AdminAqiConfig.fromMap(
        Map<String, dynamic>.from(data['aqiConfig'] as Map),
      );
    }

    if (syncBookingsToService) {
      for (final order in _orders) {
        _bookingService.upsertRemoteBookingCache(order.booking);
      }
    }
    _mergeLiveBookings(_bookingService.getCachedBookings(), persist: false);
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) {
        _isLoaded = true;
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        _isLoaded = true;
        return;
      }
      _applyPayloadMap(Map<String, dynamic>.from(decoded));
      _isLoaded = true;
      notifyListeners();
    } catch (e) {
      _loadFuture = null;
      debugPrint('[AdminRepository] Gagal muat cache lokal: $e');
    }
  }

  Future<void> _saveToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode(_exportStateMap());
      await prefs.setString(_storageKey, payload);
    } catch (e) {
      debugPrint('[AdminRepository] Gagal simpan cache lokal: $e');
    }
  }

  /// Menghidupkan sinkronisasi real-time dengan Local Sync Server (`:4100`).
  /// Sengaja hanya dipanggil dari `main.dart` / runtime nyata (aman di widget test).
  Future<void> startRealtimeSync({
    String? baseUrl,
    http.Client? client,
  }) async {
    _syncBaseUrl = (baseUrl ?? resolveDefaultSyncUrl()).replaceAll(RegExp(r'/+$'), '');
    if (client != null) {
      _httpClient = client;
    }
    _realtimeSyncEnabled = true;
    await ensureLoaded();
    await pullFromSyncServer(pushIfServerInitial: true);
    if (_services.isEmpty) {
      seedDefaultCatalogIfEmpty();
    }

    _syncPollTimer?.cancel();
    _syncPollTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => unawaited(pullFromSyncServer()),
    );
  }

  /// Menjamin katalog layanan tetap tersedia saat backend lokal belum tersambung
  /// (misalnya saat APK dibuka mandiri atau preview web tanpa sync-server).
  void seedDefaultCatalogIfEmpty() {
    if (_services.isNotEmpty) return;
    _services = const [
      AdminServicePricing(
        id: 'cat_kos',
        title: 'Pembersihan Kamar Kos',
        category: 'Mahasiswa / Kos',
        basePrice: 35000,
        priceUnit: 'per kamar',
        estimatedHours: 1.5,
        isActive: true,
      ),
      AdminServicePricing(
        id: 'cat_rumah',
        title: 'Pembersihan Rumah Tingkat / Keluarga',
        category: 'Harian / Rutin',
        basePrice: 85000,
        priceUnit: 'per paket',
        estimatedHours: 3.5,
        isActive: true,
      ),
      AdminServicePricing(
        id: 'cat_deep',
        title: 'Deep Cleaning Ekstra Higienis',
        category: 'Intensif',
        basePrice: 120000,
        priceUnit: 'per ruang',
        estimatedHours: 4.5,
        isActive: true,
      ),
      AdminServicePricing(
        id: 'cat_pindahan',
        title: 'Pindahan Kos / Rumah (Move-in / Move-out)',
        category: 'Pindahan',
        basePrice: 120000,
        priceUnit: 'per unit',
        estimatedHours: 5.0,
        isActive: true,
      ),
      AdminServicePricing(
        id: 'cat_ac',
        title: 'Cuci AC & Alat Elektronik Rumah',
        category: 'Perawatan Elektronik',
        basePrice: 65000,
        priceUnit: 'per unit',
        estimatedHours: 1.5,
        isActive: true,
      ),
      AdminServicePricing(
        id: 'cat_setrika',
        title: 'Setrika Rapi Express',
        category: 'Perawatan Pakaian',
        basePrice: 30000,
        priceUnit: 'per keranjang',
        estimatedHours: 1.5,
        isActive: true,
      ),
      AdminServicePricing(
        id: 'cat_kasur',
        title: 'Vakum Hydro Tungau Kasur & Sofa',
        category: 'Sanitasi Kasur & Sofa',
        basePrice: 60000,
        priceUnit: 'per item',
        estimatedHours: 1.5,
        isActive: true,
      ),
    ];
    notifyListeners();
  }

  void stopRealtimeSync() {
    _syncPollTimer?.cancel();
    _syncPollTimer = null;
    _realtimeSyncEnabled = false;
  }

  Future<void> pullFromSyncServer({bool pushIfServerInitial = false}) async {
    if (!_realtimeSyncEnabled || _isPushingToServer) return;
    try {
      final res = await _httpClient
          .get(Uri.parse('$_syncBaseUrl/api/state'))
          .timeout(const Duration(seconds: 3));
      if (res.statusCode != 200) return;
      final decoded = jsonDecode(res.body);
      if (decoded is! Map) return;
      final map = Map<String, dynamic>.from(decoded);
      final serverVersion = (map['version'] as num?)?.toInt() ?? 0;

      if (pushIfServerInitial && serverVersion <= 1 && _hasAnyLocalData) {
        await pushToSyncServer();
        return;
      }

      if (serverVersion > _remoteSyncVersion) {
        _remoteSyncVersion = serverVersion;
        _applyPayloadMap(map, syncBookingsToService: true);
        unawaited(_saveToPrefs());
        notifyListeners();
      }
    } catch (_) {
      // Aman saat sync server offline: fallback tetap ke SharedPreferences + Firestore.
    }
  }

  Future<bool> pushToSyncServer() async {
    if (!_realtimeSyncEnabled) return false;
    if (_isPushingToServer) {
      _pendingPushToServer = true;
      return true;
    }
    _isPushingToServer = true;
    try {
      final res = await _httpClient
          .put(
            Uri.parse('$_syncBaseUrl/api/state'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(_exportStateMap()),
          )
          .timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map && decoded['version'] is num) {
          _remoteSyncVersion = (decoded['version'] as num).toInt();
        }
        return true;
      }
      return false;
    } catch (_) {
      return false;
    } finally {
      _isPushingToServer = false;
      if (_pendingPushToServer) {
        _pendingPushToServer = false;
        unawaited(pushToSyncServer());
      }
    }
  }

  Future<void> _sendAtomicOrderChatToServer({
    required String orderId,
    required String sender,
    required String senderName,
    required String text,
  }) async {
    if (!_realtimeSyncEnabled) return;
    try {
      final res = await _httpClient
          .post(
            Uri.parse('$_syncBaseUrl/api/action'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'type': 'SEND_ORDER_CHAT',
              'payload': {
                'orderId': orderId,
                'sender': sender,
                'senderName': senderName,
                'text': text,
              },
            }),
          )
          .timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map && decoded['state'] is Map) {
          final stateMap = Map<String, dynamic>.from(decoded['state'] as Map);
          final serverVer = (stateMap['version'] as num?)?.toInt() ?? 0;
          if (serverVer > _remoteSyncVersion) {
            _remoteSyncVersion = serverVer;
            _applyPayloadMap(stateMap, syncBookingsToService: true);
            unawaited(_saveToPrefs());
            notifyListeners();
          }
        }
        return;
      }
    } catch (_) {}
    await pushToSyncServer();
  }

  void _commitChanges() {
    notifyListeners();
    unawaited(_saveToPrefs());
    if (_realtimeSyncEnabled) {
      unawaited(pushToSyncServer());
    }
  }

  Future<void> resetAllData({bool clearPrefs = true}) async {
    _bookingService.clearLocalCache();
    _seedInitialData();
    _isLoaded = true;
    _loadFuture = null;
    _remoteSyncVersion = 0;
    if (clearPrefs) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_storageKey);
      } catch (_) {}
    }
    notifyListeners();
    if (_realtimeSyncEnabled) {
      try {
        await _httpClient
            .post(
              Uri.parse('$_syncBaseUrl/api/action'),
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode({'type': 'RESET_ALL', 'payload': {}}),
            )
            .timeout(const Duration(seconds: 2));
      } catch (_) {}
    }
  }

  void _mergeLiveBookings(List<ActiveBooking> liveList, {bool persist = true}) {
    bool changed = false;
    for (final b in liveList) {
      final idx = _orders.indexWhere((o) => o.booking.orderId == b.orderId);
      if (idx >= 0) {
        if (_orders[idx].booking.status != b.status ||
            _orders[idx].booking.cleaner.id != b.cleaner.id ||
            _orders[idx].booking.userRating != b.userRating) {
          _orders[idx] = _orders[idx].copyWith(
            booking: b,
            isAssigned: b.cleaner.id != 'cleaner_default',
          );
          changed = true;
        }
      } else {
        final matchedCustomer = _customers
            .where((c) => b.userId != null && c.uid == b.userId)
            .firstOrNull;
        _orders.insert(
          0,
          AdminOrderRecord(
            booking: b,
            customerName: matchedCustomer?.fullName ??
                'Pelanggan (${b.userId ?? 'Aplikasi'})',
            customerPhone: matchedCustomer?.phoneNumber ?? '-',
            zone: _inferZone(b.address),
            isAssigned: b.cleaner.id != 'cleaner_default',
            paymentStatus: AdminPaymentStatus.paid,
            xenditRef: 'XND-LIVE-${b.orderId.replaceAll(RegExp(r'[^0-9]'), '')}',
            inspectionPassed: b.status == BookingStatus.completed,
            photosCount: b.status == BookingStatus.completed ? 4 : 0,
          ),
        );
        changed = true;
      }
    }
    if (changed) {
      if (persist) {
        _commitChanges();
      } else {
        notifyListeners();
      }
    }
  }

  DiyZone _inferZone(String address) {
    final lower = address.toLowerCase();
    if (lower.contains('bantul') || lower.contains('sewon') || lower.contains('kasihan')) {
      return DiyZone.bantul;
    }
    if (lower.contains('kota') ||
        lower.contains('gondokusuman') ||
        lower.contains('umbulharjo') ||
        lower.contains('gejayan')) {
      return DiyZone.kotaJogja;
    }
    if (lower.contains('wates') || lower.contains('kulon')) {
      return DiyZone.kulonProgo;
    }
    return DiyZone.sleman;
  }

  String _nowWib() {
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${now.year}-${two(now.month)}-${two(now.day)} ${two(now.hour)}:${two(now.minute)}:${two(now.second)} WIB';
  }

  void _log(
    String action,
    String targetId,
    String details, {
    AuditLevel level = AuditLevel.info,
  }) {
    _auditLogs.insert(
      0,
      AdminAuditEntry(
        id: 'log-${DateTime.now().millisecondsSinceEpoch % 100000}',
        timestamp: _nowWib(),
        adminName: 'Alfarezel Jopalino',
        action: action,
        targetId: targetId,
        details: details,
        level: level,
      ),
    );
  }

  Future<void> ingestCustomerBooking(
    ActiveBooking booking, {
    required String customerName,
    String customerEmail = '',
    String customerPhone = '-',
    DiyZone? explicitZone,
    String? discountCode,
  }) async {
    final resolvedZone = explicitZone ?? _inferZone(booking.address);
    final idx = _orders.indexWhere((o) => o.booking.orderId == booking.orderId);
    if (idx >= 0) {
      _orders[idx] = _orders[idx].copyWith(
        booking: booking,
        customerName: customerName.trim().isEmpty ? _orders[idx].customerName : customerName.trim(),
        customerPhone: customerPhone.trim().isEmpty ? _orders[idx].customerPhone : customerPhone.trim(),
        zone: resolvedZone,
        discountCode: discountCode ?? _orders[idx].discountCode,
        isAssigned: booking.cleaner.id != 'cleaner_default',
      );
    } else {
      _orders.insert(
        0,
        AdminOrderRecord(
          booking: booking,
          customerName: customerName.trim().isEmpty ? 'Pelanggan Aplikasi' : customerName.trim(),
          customerPhone: customerPhone.trim().isEmpty ? '-' : customerPhone.trim(),
          zone: resolvedZone,
          isAssigned: booking.cleaner.id != 'cleaner_default',
          paymentStatus: AdminPaymentStatus.paid,
          xenditRef: 'XND-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
          discountCode: discountCode,
        ),
      );
    }

    final cleanEmail = customerEmail.trim().toLowerCase();
    final uid = booking.userId ?? (cleanEmail.isNotEmpty ? cleanEmail : 'cust_${DateTime.now().millisecondsSinceEpoch}');
    final custIdx = _customers.indexWhere(
      (c) =>
          (booking.userId != null && c.uid == booking.userId) ||
          (cleanEmail.isNotEmpty && c.email.toLowerCase() == cleanEmail),
    );
    if (custIdx >= 0) {
      final curr = _customers[custIdx];
      _customers[custIdx] = curr.copyWith(
        totalOrders: curr.totalOrders + 1,
        totalSpent: curr.totalSpent + booking.totalPrice,
        cityArea: resolvedZone.label,
        lastOrderAt: _nowWib(),
      );
    } else if (cleanEmail.isNotEmpty || customerName.trim().isNotEmpty) {
      _customers.insert(
        0,
        CustomerDirectoryEntry(
          uid: uid,
          fullName: customerName.trim().isEmpty ? 'Pelanggan JoClean' : customerName.trim(),
          email: cleanEmail.isEmpty ? '$uid@customer.joclean' : cleanEmail,
          phoneNumber: customerPhone.trim().isEmpty ? '-' : customerPhone.trim(),
          segment: 'Pelanggan',
          cityArea: resolvedZone.label,
          totalOrders: 1,
          totalSpent: booking.totalPrice,
          joCoins: 0,
          cleanStreakWeeks: 0,
          isActive: true,
          lastOrderAt: _nowWib(),
        ),
      );
    }

    await _bookingService.createBooking(booking);
    _log(
      'LIVE_ORDER_INGESTED',
      booking.orderId,
      'Order baru dari ${customerName.trim().isEmpty ? "Pelanggan" : customerName.trim()} (${resolvedZone.label}, Rp ${booking.totalPrice}).',
    );
    _commitChanges();
  }

  List<AdminChatMessage> orderChatMessages(String orderId) {
    final rec = _orders.where((o) => o.booking.orderId == orderId).firstOrNull;
    if (rec == null) return const [];
    return List.unmodifiable(rec.chatMessages);
  }

  void sendOrderChatMessage({
    required String orderId,
    required String sender, // 'customer' | 'cleaner' | 'admin'
    required String senderName,
    required String text,
  }) {
    final cleanText = text.trim();
    if (cleanText.isEmpty) return;
    final idx = _orders.indexWhere((o) => o.booking.orderId == orderId);
    if (idx < 0) return;

    final now = DateTime.now();
    final hhmm = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final cleanSenderName = senderName.trim().isEmpty
        ? (sender == 'cleaner' ? 'Mitra JoCleanCare' : 'Pelanggan')
        : senderName.trim();
    final msg = AdminChatMessage(
      sender: sender,
      senderName: cleanSenderName,
      text: cleanText,
      time: hhmm,
    );
    _orders[idx] = _orders[idx].copyWith(
      chatMessages: [..._orders[idx].chatMessages, msg],
    );
    notifyListeners();
    unawaited(_saveToPrefs());
    if (_realtimeSyncEnabled) {
      unawaited(
        _sendAtomicOrderChatToServer(
          orderId: orderId,
          sender: sender,
          senderName: cleanSenderName,
          text: cleanText,
        ),
      );
    }
  }

  void cancelCustomerOrder(String orderId, {String reason = 'Dibatalkan oleh pelanggan'}) {
    final idx = _orders.indexWhere((o) => o.booking.orderId == orderId);
    if (idx < 0) return;
    final curr = _orders[idx];
    if (curr.booking.status == BookingStatus.completed || curr.isCancelled) return;
    _orders[idx] = curr.copyWith(
      isCancelled: true,
      paymentStatus: curr.paymentStatus == AdminPaymentStatus.paid
          ? AdminPaymentStatus.refunded
          : curr.paymentStatus,
      notes: reason,
    );
    _log(
      'CUSTOMER_ORDER_CANCELLED',
      orderId,
      'Pelanggan membatalkan order ($reason).',
      level: AuditLevel.warning,
    );
    _commitChanges();
  }

  void claimOrderWarranty(String orderId, {required String reason}) {
    final idx = _orders.indexWhere((o) => o.booking.orderId == orderId);
    if (idx < 0) return;
    final cleanReason = reason.trim().isEmpty
        ? 'Permintaan pembersihan ulang / klaim garansi 24 jam'
        : reason.trim();
    _orders[idx] = _orders[idx].copyWith(
      warrantyStatus: WarrantyClaimStatus.claimed,
      notes: cleanReason,
    );
    _log(
      'WARRANTY_CLAIMED',
      orderId,
      'Pelanggan mengajukan klaim garansi 24 jam: $cleanReason',
      level: AuditLevel.warning,
    );
    _commitChanges();
  }

  Future<void> submitOrderRating({
    required String orderId,
    required double rating,
    required String reviewText,
  }) async {
    final cleanReview = reviewText.trim().isEmpty ? 'Puas dengan pelayanan' : reviewText.trim();
    await _bookingService.submitRatingAndReview(
      orderId: orderId,
      rating: rating,
      reviewText: cleanReview,
    );

    final idx = _orders.indexWhere((o) => o.booking.orderId == orderId);
    if (idx < 0) return;
    final updatedBooking = _orders[idx].booking.copyWith(
          userRating: rating,
          userReview: cleanReview,
        );
    _orders[idx] = _orders[idx].copyWith(booking: updatedBooking);

    // Hitung ulang rating rata-rata nyata milik pekerja yang bertugas
    final cleanerId = updatedBooking.cleaner.id;
    final cIdx = _cleaners.indexWhere((c) => c.profile.id == cleanerId);
    if (cIdx >= 0) {
      final ratedJobs = _orders
          .where(
            (o) =>
                !o.isCancelled &&
                o.booking.cleaner.id == cleanerId &&
                o.booking.userRating != null,
          )
          .toList();
      if (ratedJobs.isNotEmpty) {
        final avg = ratedJobs.fold<double>(
              0.0,
              (s, o) => s + (o.booking.userRating ?? 0.0),
            ) /
            ratedJobs.length;
        final curr = _cleaners[cIdx];
        final nextProfile = CleanerProfile(
          id: curr.profile.id,
          name: curr.profile.name,
          role: curr.profile.role,
          rating: double.parse(avg.toStringAsFixed(2)),
          totalJobs: curr.profile.totalJobs,
          experienceYears: curr.profile.experienceYears,
          isVerifiedPoliceRecord: curr.profile.isVerifiedPoliceRecord,
          isHealthCheckPassed: curr.profile.isHealthCheckPassed,
          avatarInitials: curr.profile.avatarInitials,
        );
        _cleaners[cIdx] = curr.copyWith(profile: nextProfile);
        for (int i = 0; i < _orders.length; i++) {
          if (_orders[i].booking.cleaner.id == cleanerId) {
            _orders[i] = _orders[i].copyWith(
              booking: _orders[i].booking.copyWith(cleaner: nextProfile),
            );
          }
        }
      }
    }

    _log(
      'CUSTOMER_RATING_SUBMITTED',
      orderId,
      'Pelanggan memberi rating ${rating.toStringAsFixed(1)} ★: "$cleanReview"',
    );
    _commitChanges();
  }

  // --- MUTATIONS: DISPATCH ---

  Future<void> updateOrderStatus(String orderId, BookingStatus status) async {
    final idx = _orders.indexWhere((o) => o.booking.orderId == orderId);
    if (idx < 0) return;

    final updated = _orders[idx].booking.copyWith(status: status);
    _orders[idx] = _orders[idx].copyWith(
      booking: updated,
      isCancelled: false,
      inspectionPassed:
          status == BookingStatus.completed ? true : _orders[idx].inspectionPassed,
    );
    await _bookingService.updateBookingStatus(orderId, status);
    _log(
      'DISPATCH_STATUS_OVERRIDE',
      orderId,
      'Status pesanan diubah ke ${status.label}.',
    );
    _commitChanges();
  }

  void cancelOrder(String orderId) {
    final idx = _orders.indexWhere((o) => o.booking.orderId == orderId);
    if (idx < 0) return;
    _orders[idx] = _orders[idx].copyWith(isCancelled: true);
    _log(
      'ORDER_CANCELLED',
      orderId,
      'Order dibatalkan melalui konsol admin.',
      level: AuditLevel.warning,
    );
    _commitChanges();
  }

  Future<void> assignCleaner(String orderId, String cleanerId) async {
    final orderIdx = _orders.indexWhere((o) => o.booking.orderId == orderId);
    final cleanerIdx = _cleaners.indexWhere((c) => c.profile.id == cleanerId);
    if (orderIdx < 0 || cleanerIdx < 0) return;

    final chosen = _cleaners[cleanerIdx];
    final updatedBooking = _orders[orderIdx].booking.copyWith(cleaner: chosen.profile);
    _orders[orderIdx] = _orders[orderIdx].copyWith(
      booking: updatedBooking,
      isAssigned: true,
    );
    await _bookingService.assignCleaner(orderId, chosen.profile);
    _log(
      'DISPATCH_ASSIGN_CLEANER',
      orderId,
      'Mitra ${chosen.profile.name} (${chosen.subCluster.label}) ditugaskan.',
    );
    _commitChanges();
  }

  Future<String> createManualOrder({
    required String customerName,
    required String customerPhone,
    required String serviceTitle,
    required String address,
    required DiyZone zone,
    required int totalPrice,
    String? cleanerId,
  }) async {
    final orderId = 'JCC-2026-${8900 + _random.nextInt(99)}';
    final selectedCleaner = _cleaners
        .where((c) => c.profile.id == cleanerId)
        .firstOrNull;

    final booking = ActiveBooking(
      orderId: orderId,
      serviceTitle: serviceTitle,
      propertyLabel: 'Input Operator Admin',
      scheduleTime: 'Hari ini, segera',
      address: address,
      cleaner: selectedCleaner?.profile ?? unassignedCleanerPlaceholder,
      status: BookingStatus.confirmed,
      totalPrice: totalPrice,
      userId: 'admin_manual',
      createdAt: DateTime.now(),
      paymentMethod: 'Xendit QRIS',
    );

    await _bookingService.createBooking(booking);

    _orders.insert(
      0,
      AdminOrderRecord(
        booking: booking,
        customerName: customerName,
        customerPhone: customerPhone.isEmpty ? '-' : customerPhone,
        zone: zone,
        isAssigned: selectedCleaner != null,
        paymentStatus: AdminPaymentStatus.paid,
        xenditRef: 'XND-MAN-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      ),
    );
    _log(
      'MANUAL_ORDER_CREATED',
      orderId,
      'Order diterbitkan untuk $customerName (Rp $totalPrice).',
    );
    _commitChanges();
    return orderId;
  }

  Future<void> resolveWarranty(String orderId, WarrantyClaimStatus resolution) async {
    final idx = _orders.indexWhere((o) => o.booking.orderId == orderId);
    if (idx < 0) return;

    final isRefund = resolution == WarrantyClaimStatus.refunded;
    final isReclean = resolution == WarrantyClaimStatus.reclean;

    final updatedBooking = isReclean
        ? _orders[idx].booking.copyWith(status: BookingStatus.confirmed)
        : _orders[idx].booking;

    if (isReclean) {
      await _bookingService.updateBookingStatus(orderId, BookingStatus.confirmed);
    }

    _orders[idx] = _orders[idx].copyWith(
      booking: updatedBooking,
      warrantyStatus: resolution,
      paymentStatus: isRefund ? AdminPaymentStatus.refunded : _orders[idx].paymentStatus,
    );
    _log(
      'WARRANTY_RESOLUTION',
      orderId,
      isReclean
          ? 'Penjadwalan ulang gratis (re-clean) disetujui untuk klaim garansi 24 jam.'
          : 'Refund penuh disetujui untuk klaim garansi 24 jam.',
      level: isRefund ? AuditLevel.security : AuditLevel.warning,
    );
    _commitChanges();
  }

  void simulateIncomingOrder() {
    final defaultTitle = _services.isNotEmpty
        ? _services.first.title
        : 'Pembersihan Layanan Baru';
    final defaultPrice = _services.isNotEmpty ? _services.first.basePrice : 50000;
    final orderId = 'JCC-2026-${8810 + _random.nextInt(180)}';
    final booking = ActiveBooking(
      orderId: orderId,
      serviceTitle: defaultTitle,
      propertyLabel: 'Order Uji Live',
      scheduleTime: 'Hari ini, segera',
      address: 'Sleman, DI Yogyakarta',
      cleaner: unassignedCleanerPlaceholder,
      status: BookingStatus.confirmed,
      totalPrice: defaultPrice,
      createdAt: DateTime.now(),
      paymentMethod: 'Xendit QRIS',
    );
    _orders.insert(
      0,
      AdminOrderRecord(
        booking: booking,
        customerName: 'Pelanggan Uji',
        customerPhone: '-',
        zone: DiyZone.sleman,
        isAssigned: false,
        paymentStatus: AdminPaymentStatus.paid,
        xenditRef: 'XND-SIM-${100000 + _random.nextInt(899999)}',
      ),
    );
    _log(
      'LIVE_ORDER_INGESTED',
      orderId,
      'Order uji masuk di klaster Sleman (Rp $defaultPrice).',
    );
    _commitChanges();
  }

  // --- MUTATIONS: CLEANER WORKFLOW & WALLET ---

  Future<void> acceptCleanerJob(String orderId, AdminCleanerAccount cleaner) async {
    final orderIdx = _orders.indexWhere((o) => o.booking.orderId == orderId);
    if (orderIdx < 0) return;

    final updated = _orders[orderIdx].booking.copyWith(
          cleaner: cleaner.profile,
          status: BookingStatus.onTheWay,
        );
    _orders[orderIdx] = _orders[orderIdx].copyWith(
      booking: updated,
      isAssigned: true,
    );
    await _bookingService.assignCleaner(orderId, cleaner.profile);
    await _bookingService.updateBookingStatus(orderId, BookingStatus.onTheWay);
    _log(
      'CLEANER_JOB_ACCEPTED',
      orderId,
      'Pekerja ${cleaner.profile.name} mengambil order dan menuju lokasi.',
    );
    _commitChanges();
  }

  Future<void> completeCleanerJob(String orderId, String cleanerId) async {
    final orderIdx = _orders.indexWhere((o) => o.booking.orderId == orderId);
    if (orderIdx < 0) return;

    final order = _orders[orderIdx];
    final updatedBooking = order.booking.copyWith(status: BookingStatus.completed);
    _orders[orderIdx] = order.copyWith(
      booking: updatedBooking,
      inspectionPassed: true,
    );
    await _bookingService.updateBookingStatus(orderId, BookingStatus.completed);

    final netShare = (order.booking.totalPrice * (1.0 - platformFeeRate)).round();
    final cIdx = _cleaners.indexWhere((c) => c.profile.id == cleanerId);
    if (cIdx >= 0) {
      final curr = _cleaners[cIdx];
      _cleaners[cIdx] = curr.copyWith(
        walletBalance: curr.walletBalance + netShare,
        profile: CleanerProfile(
          id: curr.profile.id,
          name: curr.profile.name,
          role: curr.profile.role,
          rating: curr.profile.rating,
          totalJobs: curr.profile.totalJobs + 1,
          experienceYears: curr.profile.experienceYears,
          isVerifiedPoliceRecord: curr.profile.isVerifiedPoliceRecord,
          isHealthCheckPassed: curr.profile.isHealthCheckPassed,
          avatarInitials: curr.profile.avatarInitials,
        ),
      );
    }

    _log(
      'CLEANER_JOB_COMPLETED',
      orderId,
      'Pekerjaan diselesaikan mitra; upah bersih Rp $netShare masuk dompet.',
    );
    _commitChanges();
  }

  void requestPayout({
    required String cleanerId,
    required int grossAmount,
    required String destination,
  }) {
    final cIdx = _cleaners.indexWhere((c) => c.profile.id == cleanerId);
    if (cIdx < 0 || grossAmount <= 0) return;
    final cleaner = _cleaners[cIdx];
    final amount = min(grossAmount, cleaner.walletBalance);
    if (amount <= 0) return;

    final feePct = (platformFeeRate * 100).round();
    final netAmount = amount;
    final id = 'PAY-${DateTime.now().millisecondsSinceEpoch % 100000}';
    _payouts.insert(
      0,
      AdminPayoutRequest(
        id: id,
        cleanerId: cleanerId,
        cleanerName: cleaner.profile.name,
        grossAmount: amount,
        platformFeePct: feePct,
        netAmount: netAmount,
        destination: destination,
        requestedAt: _nowWib(),
        status: PayoutStatus.pending,
      ),
    );
    _log(
      'PAYOUT_REQUESTED',
      id,
      'Pekerja ${cleaner.profile.name} mengajukan pencairan Rp $amount ke $destination.',
      level: AuditLevel.security,
    );
    _commitChanges();
  }

  // --- MUTATIONS: FLEET ---

  void toggleCleanerDuty(String cleanerId) {
    final idx = _cleaners.indexWhere((c) => c.profile.id == cleanerId);
    if (idx < 0) return;
    final current = _cleaners[idx];
    _cleaners[idx] = current.copyWith(isOnDuty: !current.isOnDuty);
    _log(
      'CLEANER_DUTY_TOGGLED',
      cleanerId,
      '${current.profile.name} diubah status menjadi ${!current.isOnDuty ? "Siaga" : "Off-duty"}.',
    );
    _commitChanges();
  }

  void updateCleanerVerification(
    String cleanerId,
    CleanerVerificationStatus status, {
    bool? skck,
    bool? health,
  }) {
    final idx = _cleaners.indexWhere((c) => c.profile.id == cleanerId);
    if (idx < 0) return;
    final current = _cleaners[idx];
    final updatedProfile = CleanerProfile(
      id: current.profile.id,
      name: current.profile.name,
      role: current.profile.role,
      rating: current.profile.rating,
      totalJobs: current.profile.totalJobs,
      experienceYears: current.profile.experienceYears,
      isVerifiedPoliceRecord: skck ?? current.profile.isVerifiedPoliceRecord,
      isHealthCheckPassed: health ?? current.profile.isHealthCheckPassed,
      avatarInitials: current.profile.avatarInitials,
    );
    _cleaners[idx] = current.copyWith(
      profile: updatedProfile,
      verificationStatus: status,
      isOnDuty: status == CleanerVerificationStatus.suspended
          ? false
          : status == CleanerVerificationStatus.verified
              ? true
              : current.isOnDuty,
    );
    _log(
      status == CleanerVerificationStatus.suspended
          ? 'CLEANER_SUSPENDED'
          : 'VERIFY_CLEANER_KYC',
      '$cleanerId (${current.profile.name})',
      'Status verifikasi diubah menjadi ${status.label}.',
      level: status == CleanerVerificationStatus.suspended
          ? AuditLevel.security
          : AuditLevel.info,
    );
    _commitChanges();
  }

  AdminCleanerAccount registerCleaner({
    required String name,
    String email = '',
    required String role,
    required String phone,
    required DiyZone subCluster,
    required String zoneDetail,
    required String bankAccount,
    required int experienceYears,
    required bool hasSkck,
    required bool hasHealth,
  }) {
    final parts = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final initials = parts.map((w) => w[0]).take(2).join().toUpperCase();
    final id = 'cleaner-${DateTime.now().millisecondsSinceEpoch % 100000}';
    final status = (hasSkck && hasHealth)
        ? CleanerVerificationStatus.verified
        : CleanerVerificationStatus.pending;
    final normalizedEmail = email.trim().toLowerCase();

    final created = AdminCleanerAccount(
      profile: CleanerProfile(
        id: id,
        name: name.trim(),
        role: role.trim(),
        rating: 0.0,
        totalJobs: 0,
        experienceYears: experienceYears,
        isVerifiedPoliceRecord: hasSkck,
        isHealthCheckPassed: hasHealth,
        avatarInitials: initials.isEmpty ? 'MK' : initials,
      ),
      email: normalizedEmail,
      phoneNumber: phone.trim(),
      zoneDetail: zoneDetail.trim(),
      subCluster: subCluster,
      isOnDuty: status == CleanerVerificationStatus.verified,
      verificationStatus: status,
      completionRate: 100.0,
      walletBalance: 0,
      bankAccount: bankAccount.trim().isEmpty ? 'Belum diisi' : bankAccount.trim(),
    );

    _cleaners.insert(0, created);
    _log(
      'CLEANER_REGISTERED',
      id,
      'Pekerja baru $name ($normalizedEmail) didaftarkan oleh Admin di ${subCluster.label}.',
    );
    _commitChanges();
    return created;
  }

  /// Pendaftaran mandiri calon Mitra Kebersihan (ala GoPartner):
  /// Selalu berstatus `pending` sampai Admin melakukan review KYC & menyetujui.
  AdminCleanerAccount submitPartnerApplication({
    required String name,
    required String email,
    required String phone,
    required DiyZone subCluster,
    required String zoneDetail,
    required String specialization,
    required String bankAccount,
    required int experienceYears,
    required bool hasSkckDoc,
    required bool hasHealthDoc,
    String ktpNumber = '',
  }) {
    final normalizedEmail = email.trim().toLowerCase();
    final existing = findCleanerByEmail(normalizedEmail);
    if (existing != null) return existing;

    final parts = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final initials = parts.map((w) => w[0]).take(2).join().toUpperCase();
    final id = 'partner-${DateTime.now().millisecondsSinceEpoch % 100000}';
    final cleanKtp = ktpNumber.replaceAll(RegExp(r'\D'), '');
    final maskedKtp = cleanKtp.length >= 4
        ? 'KTP ****${cleanKtp.substring(cleanKtp.length - 4)}'
        : 'KTP menunggu verifikasi';

    final applicant = AdminCleanerAccount(
      profile: CleanerProfile(
        id: id,
        name: name.trim(),
        role: specialization.trim().isEmpty ? 'Mitra General Clean' : specialization.trim(),
        rating: 0.0,
        totalJobs: 0,
        experienceYears: experienceYears.clamp(0, 40),
        isVerifiedPoliceRecord: hasSkckDoc,
        isHealthCheckPassed: hasHealthDoc,
        avatarInitials: initials.isEmpty ? 'MK' : initials,
      ),
      email: normalizedEmail,
      phoneNumber: phone.trim(),
      zoneDetail: zoneDetail.trim().isEmpty ? subCluster.label : zoneDetail.trim(),
      subCluster: subCluster,
      isOnDuty: false,
      verificationStatus: CleanerVerificationStatus.pending,
      completionRate: 100.0,
      walletBalance: 0,
      bankAccount: bankAccount.trim().isEmpty ? 'Belum diisi' : bankAccount.trim(),
    );

    _cleaners.insert(0, applicant);
    _log(
      'PARTNER_SELF_REGISTERED',
      id,
      'Calon mitra $name ($normalizedEmail) mendaftar di ${subCluster.label} [$maskedKtp] dan menunggu ACC Admin.',
      level: AuditLevel.warning,
    );
    _commitChanges();
    return applicant;
  }

  // --- MUTATIONS: B2B JURAGAN KOS ---

  void updateBulkOrderStatus(String id, KosBulkStatus status) {
    final idx = _bulkOrders.indexWhere((b) => b.id == id);
    if (idx < 0) return;
    final current = _bulkOrders[idx];
    final suggestedCleaners = current.assignedCleaners > 0
        ? current.assignedCleaners
        : max(1, (current.roomCount / 4).ceil());
    _bulkOrders[idx] = current.copyWith(
      status: status,
      assignedCleaners: suggestedCleaners,
    );
    _log('B2B_BULK_STATUS_UPDATED', id, 'Kontrak massal kos diubah ke ${status.label}.');
    _commitChanges();
  }

  void createBulkOrder({
    required String propertyName,
    required String ownerName,
    required String ownerPhone,
    required DiyZone zone,
    required int roomCount,
    required String turnoverDate,
  }) {
    final discountPct = roomCount >= 10 ? 25 : (roomCount >= 5 ? 20 : 0);
    final netTotal = (roomCount * 45000 * (1 - discountPct / 100)).round();
    final id = 'KOS-B2B-${110 + _random.nextInt(880)}';
    _bulkOrders.insert(
      0,
      KosBulkOrder(
        id: id,
        propertyName: propertyName,
        ownerName: ownerName,
        ownerPhone: ownerPhone.isEmpty ? '-' : ownerPhone,
        zone: zone,
        roomCount: roomCount,
        turnoverDate: turnoverDate,
        discountPct: discountPct,
        netTotal: netTotal,
        assignedCleaners: 0,
        status: KosBulkStatus.pending,
      ),
    );
    _log(
      'B2B_BULK_CREATED',
      id,
      'Kontrak massal $roomCount kamar untuk $propertyName (Rp $netTotal).',
    );
    _commitChanges();
  }

  void createIncident({
    required String propertyName,
    required String room,
    required String issue,
    required String reportedBy,
    String priority = 'Sedang',
  }) {
    final id = 'INC-${100 + _random.nextInt(899)}';
    _incidents.insert(
      0,
      KosIncident(
        id: id,
        propertyName: propertyName,
        room: room,
        issue: issue,
        reportedBy: reportedBy,
        priority: priority,
        status: KosIncidentStatus.waiting,
        reportedAt: _nowWib(),
      ),
    );
    _log('KOS_INCIDENT_REPORTED', id, '$propertyName ($room): $issue');
    _commitChanges();
  }

  void updateIncidentStatus(String id, KosIncidentStatus status) {
    final idx = _incidents.indexWhere((i) => i.id == id);
    if (idx < 0) return;
    final current = _incidents[idx];
    _incidents[idx] = current.copyWith(
      status: status,
      assignedTechnician: current.assignedTechnician ?? 'Teknisi Terdaftar',
    );
    _log('KOS_INCIDENT_UPDATED', id, 'Tiket kerusakan diubah menjadi ${status.label}.');
    _commitChanges();
  }

  // --- MUTATIONS: CUSTOMERS & TICKETS ---

  void upsertCustomerFromAuth({
    required String uid,
    required String fullName,
    required String email,
    String? phoneNumber,
    String? cityArea,
  }) {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty) return;
    final idx = _customers.indexWhere(
      (c) => c.uid == uid || c.email.toLowerCase() == cleanEmail,
    );
    if (idx >= 0) return;

    _customers.insert(
      0,
      CustomerDirectoryEntry(
        uid: uid,
        fullName: fullName.trim().isEmpty ? 'Pelanggan JoClean' : fullName.trim(),
        email: cleanEmail,
        phoneNumber: (phoneNumber ?? '').trim().isEmpty ? '-' : phoneNumber!.trim(),
        segment: 'Pelanggan',
        cityArea: (cityArea ?? '').trim().isEmpty ? '-' : cityArea!.trim(),
        totalOrders: 0,
        totalSpent: 0,
        joCoins: 0,
        cleanStreakWeeks: 0,
        isActive: true,
        lastOrderAt: '-',
      ),
    );
    _commitChanges();
  }

  void toggleCustomerStatus(String uid) {
    final idx = _customers.indexWhere((c) => c.uid == uid);
    if (idx < 0) return;
    final nextActive = !_customers[idx].isActive;
    _customers[idx] = _customers[idx].copyWith(isActive: nextActive);
    _log(
      'CUSTOMER_STATUS_UPDATED',
      uid,
      'Akun ${_customers[idx].fullName} ${nextActive ? "diaktifkan" : "dibatasi"}.',
      level: nextActive ? AuditLevel.info : AuditLevel.security,
    );
    _commitChanges();
  }

  List<AdminSupportTicket> ticketsForCustomer({String? email, String? orderId}) {
    final normalized = (email ?? '').trim().toLowerCase();
    return _tickets.where((t) {
      if (orderId != null && orderId.isNotEmpty && t.orderId == orderId) {
        return true;
      }
      if (normalized.isNotEmpty && t.customerEmail.toLowerCase() == normalized) {
        return true;
      }
      return normalized.isEmpty && (t.orderId == orderId);
    }).toList();
  }

  String createOrAppendSupportTicket({
    required String customerEmail,
    required String customerName,
    required String topic,
    required String message,
    String? orderId,
    bool isUrgent = false,
  }) {
    final cleanMsg = message.trim();
    if (cleanMsg.isEmpty) return '';
    final cleanEmail = customerEmail.trim().toLowerCase();
    final now = DateTime.now();
    final hhmm = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final msgEntry = AdminChatMessage(
      sender: 'customer',
      text: cleanMsg,
      time: hhmm,
    );

    final existingIdx = _tickets.indexWhere(
      (t) =>
          t.status != TicketStatus.resolved &&
          ((orderId != null && orderId.isNotEmpty && t.orderId == orderId) ||
              (cleanEmail.isNotEmpty && t.customerEmail.toLowerCase() == cleanEmail)),
    );

    if (existingIdx >= 0) {
      final curr = _tickets[existingIdx];
      final updatedMsgs = [...curr.messages, msgEntry];
      _tickets[existingIdx] = curr.copyWith(
        lastMessage: cleanMsg,
        status: TicketStatus.open,
        updatedAt: _nowWib(),
        clearAdminReply: false,
        messages: updatedMsgs,
      );
      _log(
        'CUSTOMER_TICKET_MESSAGE',
        curr.id,
        'Pesan lanjutan dari $customerName: "$cleanMsg"',
      );
      _commitChanges();
      return curr.id;
    }

    final ticketId = 'TKT-${100 + _random.nextInt(899)}';
    _tickets.insert(
      0,
      AdminSupportTicket(
        id: ticketId,
        customerName: customerName.trim().isEmpty ? 'Pelanggan' : customerName.trim(),
        customerEmail: cleanEmail,
        orderId: (orderId ?? '').trim().isEmpty ? null : orderId!.trim(),
        topic: topic.trim().isEmpty ? 'Bantuan Pelanggan' : topic.trim(),
        lastMessage: cleanMsg,
        isUrgent: isUrgent,
        status: TicketStatus.open,
        updatedAt: _nowWib(),
        messages: [msgEntry],
      ),
    );
    _log(
      'SUPPORT_TICKET_CREATED',
      ticketId,
      'Tiket bantuan baru dari $customerName ($topic): "$cleanMsg"',
    );
    _commitChanges();
    return ticketId;
  }

  void replySupportTicket(String ticketId, String reply, {required bool resolve}) {
    final idx = _tickets.indexWhere((t) => t.id == ticketId);
    if (idx < 0) return;
    final cleanReply = reply.trim();
    final now = DateTime.now();
    final hhmm = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final nextMessages = cleanReply.isEmpty
        ? _tickets[idx].messages
        : [
            ..._tickets[idx].messages,
            AdminChatMessage(sender: 'admin', text: cleanReply, time: hhmm),
          ];
    _tickets[idx] = _tickets[idx].copyWith(
      adminReply: cleanReply.isEmpty ? _tickets[idx].adminReply : cleanReply,
      status: resolve ? TicketStatus.resolved : TicketStatus.replied,
      updatedAt: _nowWib(),
      messages: nextMessages,
    );
    _log(
      resolve ? 'SUPPORT_TICKET_RESOLVED' : 'SUPPORT_TICKET_REPLIED',
      ticketId,
      'Respon admin: "$cleanReply"',
    );
    _commitChanges();
  }

  // --- MUTATIONS: FINANCE & PAYOUTS ---

  void decidePayout(String payoutId, PayoutStatus decision) {
    final idx = _payouts.indexWhere((p) => p.id == payoutId);
    if (idx < 0) return;
    final payout = _payouts[idx];
    _payouts[idx] = payout.copyWith(status: decision);

    if (decision == PayoutStatus.approved) {
      final cIdx = _cleaners.indexWhere((c) => c.profile.id == payout.cleanerId);
      if (cIdx >= 0) {
        final nextBalance = max(0, _cleaners[cIdx].walletBalance - payout.grossAmount);
        _cleaners[cIdx] = _cleaners[cIdx].copyWith(walletBalance: nextBalance);
      }
    }

    _log(
      decision == PayoutStatus.approved ? 'PAYOUT_APPROVED' : 'PAYOUT_REJECTED',
      payoutId,
      '${decision.label} untuk ${payout.cleanerName} (bersih Rp ${payout.netAmount}).',
      level: AuditLevel.security,
    );
    _commitChanges();
  }

  void refundOrderPayment(String orderId) {
    final idx = _orders.indexWhere((o) => o.booking.orderId == orderId);
    if (idx < 0) return;
    _orders[idx] = _orders[idx].copyWith(
      paymentStatus: AdminPaymentStatus.refunded,
      warrantyStatus: WarrantyClaimStatus.refunded,
    );
    _log(
      'XENDIT_REFUND_EXECUTED',
      orderId,
      'Pengembalian dana transaksi diteruskan ke kanal pembayaran asal.',
      level: AuditLevel.security,
    );
    _commitChanges();
  }

  // --- MUTATIONS: PRICING, VOUCHERS, REWARDS & AQI ---

  void addServicePricing({
    required String title,
    required String category,
    required int basePrice,
    required String priceUnit,
    required double estimatedHours,
  }) {
    final id = 'srv-${DateTime.now().millisecondsSinceEpoch % 100000}';
    _services.add(
      AdminServicePricing(
        id: id,
        title: title.trim(),
        category: category.trim().isEmpty ? 'Umum' : category.trim(),
        basePrice: basePrice,
        priceUnit: priceUnit.trim().isEmpty ? 'per paket' : priceUnit.trim(),
        estimatedHours: estimatedHours,
        isActive: true,
      ),
    );
    _log(
      'SERVICE_CREATED',
      id,
      'Layanan baru "${title.trim()}" ditambahkan (Rp $basePrice).',
    );
    _commitChanges();
  }

  void updateServicePricing(String id, {int? basePrice, bool? isActive}) {
    final idx = _services.indexWhere((s) => s.id == id);
    if (idx < 0) return;
    _services[idx] = _services[idx].copyWith(
      basePrice: basePrice,
      isActive: isActive,
    );
    _log(
      'SERVICE_PRICING_UPDATED',
      id,
      'Tarif ${_services[idx].title} diperbarui ke Rp ${_services[idx].basePrice} (${_services[idx].isActive ? "aktif" : "nonaktif"}).',
    );
    _commitChanges();
  }

  void toggleVoucher(String id) {
    final idx = _vouchers.indexWhere((v) => v.id == id);
    if (idx < 0) return;
    final next = !_vouchers[idx].isActive;
    _vouchers[idx] = _vouchers[idx].copyWith(isActive: next);
    _log(
      'VOUCHER_STATUS_TOGGLED',
      _vouchers[idx].code,
      'Kupon ${_vouchers[idx].code} ${next ? "diaktifkan" : "dinonaktifkan"}.',
    );
    _commitChanges();
  }

  AdminVoucher createVoucher({
    required String code,
    required String title,
    required bool isPercentage,
    required int discountValue,
    required int minOrder,
    required int usageLimit,
    required String expiresAt,
    required String targetSegment,
    String? targetCustomerEmail,
  }) {
    final cleanCode = code.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
    final cleanTargetEmail = (targetCustomerEmail ?? '').trim().toLowerCase();
    final hasPersonalTarget = cleanTargetEmail.isNotEmpty;
    final resolvedSegment = hasPersonalTarget && targetSegment.trim().isEmpty
        ? 'Khusus Pelanggan'
        : targetSegment.trim();
    final voucher = AdminVoucher(
      id: 'vouch-${DateTime.now().millisecondsSinceEpoch % 10000}',
      code: cleanCode,
      title: title.trim().isEmpty ? 'Promo $cleanCode' : title.trim(),
      isPercentage: isPercentage,
      discountValue: discountValue,
      minOrder: minOrder,
      usageCount: 0,
      usageLimit: usageLimit,
      isActive: true,
      expiresAt: expiresAt,
      targetSegment: resolvedSegment.isEmpty ? 'Semua Pengguna' : resolvedSegment,
      targetCustomerEmail: hasPersonalTarget ? cleanTargetEmail : null,
    );
    _vouchers.insert(0, voucher);
    _log(
      hasPersonalTarget ? 'CUSTOMER_DISCOUNT_GRANTED' : 'VOUCHER_CREATED',
      cleanCode,
      hasPersonalTarget
          ? 'Diskon personal $cleanCode diberikan khusus ke $cleanTargetEmail.'
          : 'Kupon baru $cleanCode diterbitkan untuk segmen ${voucher.targetSegment}.',
    );
    _commitChanges();
    return voucher;
  }

  AdminVoucher grantCustomerDiscount({
    required CustomerDirectoryEntry customer,
    required String code,
    required String title,
    required bool isPercentage,
    required int discountValue,
    int minOrder = 50000,
    int usageLimit = 1,
    String expiresAt = '2026-12-31',
  }) {
    return createVoucher(
      code: code,
      title: title.trim().isEmpty
          ? 'Diskon Spesial untuk ${customer.fullName.split(' ').first}'
          : title.trim(),
      isPercentage: isPercentage,
      discountValue: discountValue,
      minOrder: minOrder,
      usageLimit: usageLimit,
      expiresAt: expiresAt,
      targetSegment: 'Khusus: ${customer.fullName}',
      targetCustomerEmail: customer.email,
    );
  }

  List<AdminVoucher> vouchersForCustomer(
    String? customerEmail, {
    bool onlyActive = true,
  }) {
    final eligible = _vouchers.where((v) {
      if (onlyActive && (!v.isActive || v.usageCount >= v.usageLimit)) {
        return false;
      }
      return v.isEligibleForCustomer(customerEmail);
    }).toList();
    // Prioritaskan voucher personal agar langsung terlihat oleh customer ybs.
    eligible.sort((a, b) {
      if (a.isPersonal == b.isPersonal) return 0;
      return a.isPersonal ? -1 : 1;
    });
    return eligible;
  }

  AdminVoucher? findValidVoucher(
    String code,
    int orderSubtotal, {
    String? customerEmail,
  }) {
    final clean = code.trim().toUpperCase();
    for (final v in _vouchers) {
      if (v.code.toUpperCase() == clean &&
          v.isActive &&
          v.usageCount < v.usageLimit &&
          orderSubtotal >= v.minOrder &&
          v.isEligibleForCustomer(customerEmail)) {
        return v;
      }
    }
    return null;
  }

  void markVoucherUsed(String code) {
    final clean = code.trim().toUpperCase();
    final idx = _vouchers.indexWhere((v) => v.code.toUpperCase() == clean);
    if (idx < 0) return;
    _vouchers[idx] = _vouchers[idx].copyWith(
      usageCount: _vouchers[idx].usageCount + 1,
    );
    _commitChanges();
  }

  void addRewardItem({
    required String title,
    required String category,
    required int coinCost,
  }) {
    final id = 'rew-${DateTime.now().millisecondsSinceEpoch % 100000}';
    _rewards.add(
      AdminRewardItem(
        id: id,
        title: title.trim(),
        category: category.trim().isEmpty ? 'Voucher Layanan' : category.trim(),
        coinCost: coinCost,
        redeemedCount: 0,
        isActive: true,
      ),
    );
    _log('JOCOINS_REWARD_CREATED', id, 'Item reward "${title.trim()}" ($coinCost koin) ditambahkan.');
    _commitChanges();
  }

  void toggleReward(String id) {
    final idx = _rewards.indexWhere((r) => r.id == id);
    if (idx < 0) return;
    _rewards[idx] = _rewards[idx].copyWith(isActive: !_rewards[idx].isActive);
    _log('JOCOINS_REWARD_TOGGLED', id, 'Status item reward JoCoins diperbarui.');
    _commitChanges();
  }

  void updateAqiConfig(AdminAqiConfig next) {
    _aqiConfig = next;
    _log(
      'AQI_BANNER_UPDATED',
      next.zoneLabel.isEmpty ? 'AQI' : next.zoneLabel,
      'Banner AQI (${next.aqiScore}, kelembaban ${next.humidityPct}%) diperbarui.',
    );
    _commitChanges();
  }

  void sendBroadcast({
    required String segment,
    required String title,
    required String body,
  }) {
    _log(
      'FCM_BROADCAST_SENT',
      segment,
      'Push notif "$title" — "$body" dikirim ke $segment.',
    );
    _commitChanges();
  }

  @override
  void dispose() {
    _syncPollTimer?.cancel();
    _bookingSub?.cancel();
    super.dispose();
  }

  /// Seluruh data operasional, layanan, promo, dan akun dimulai dari nol/kosong.
  void _seedInitialData() {
    _cleaners = [];
    _orders = [];
    _services = [];
    _vouchers = [];
    _rewards = [];
    _aqiConfig = const AdminAqiConfig(
      isEnabled: false,
      zoneLabel: '',
      aqiScore: 0,
      humidityPct: 0,
      recommendedService: '',
      headline: '',
    );
    _payouts = [];
    _bulkOrders = [];
    _incidents = [];
    _customers = [];
    _tickets = [];
    _auditLogs = [];
  }
}
