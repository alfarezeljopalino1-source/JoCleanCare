import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jocleancare/models/admin_models.dart';
import 'package:jocleancare/models/app_user_model.dart';
import 'package:jocleancare/models/customer_models.dart';
import 'package:jocleancare/presentation/screens/admin_portal_screen.dart';
import 'package:jocleancare/presentation/screens/checkout_payment_screen.dart';
import 'package:jocleancare/presentation/screens/cleaner_partner_mode_screen.dart';
import 'package:jocleancare/presentation/screens/customer_auth_screen.dart';
import 'package:jocleancare/presentation/screens/customer_home_screen.dart';
import 'package:jocleancare/presentation/screens/live_chat_screen.dart';
import 'package:jocleancare/presentation/screens/order_tracking_screen.dart';
import 'package:jocleancare/presentation/widgets/ai_clean_scan_sheet.dart';
import 'package:jocleancare/presentation/widgets/booking_customizer_sheet.dart';
import 'package:jocleancare/presentation/widgets/smart_workload_estimator_sheet.dart';
import 'package:jocleancare/services/admin_repository.dart';
import 'package:jocleancare/services/auth_service.dart';
import 'package:jocleancare/services/booking_service.dart';

void main() {
  final repo = AdminRepository();
  final bookingService = BookingService();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await repo.resetAllData();
  });

  group('Zero-Seed & End-to-End 3-Role Workflow Tests', () {
    test('All operational and catalog lists start completely empty', () {
      expect(repo.cleaners, isEmpty);
      expect(repo.orders, isEmpty);
      expect(repo.services, isEmpty);
      expect(repo.vouchers, isEmpty);
      expect(repo.rewards, isEmpty);
      expect(repo.payouts, isEmpty);
      expect(repo.bulkOrders, isEmpty);
      expect(repo.incidents, isEmpty);
      expect(repo.customers, isEmpty);
      expect(repo.tickets, isEmpty);
      expect(repo.auditLogs, isEmpty);
      expect(repo.aqiConfig.isEnabled, isFalse);
    });

    test('Admin seeds worker/service/voucher -> Customer order -> Worker job & payout flow',
        () async {
      // 1. Admin creates service, voucher, and registers worker
      repo.addServicePricing(
        title: 'Pembersihan Kamar Kos',
        category: 'Mahasiswa / Kos',
        basePrice: 50000,
        priceUnit: 'per kamar',
        estimatedHours: 1.5,
      );
      repo.createVoucher(
        code: 'HEMAT10',
        title: 'Potongan Rp 10.000',
        isPercentage: false,
        discountValue: 10000,
        minOrder: 40000,
        usageLimit: 50,
        expiresAt: '2026-12-31',
        targetSegment: 'Semua',
      );
      final worker = repo.registerCleaner(
        name: 'Andi Pekerja',
        email: 'andi.pekerja@joclean.id',
        role: 'Mitra Kebersihan',
        phone: '081200001111',
        subCluster: DiyZone.sleman,
        zoneDetail: 'Sleman',
        bankAccount: 'BCA 123456',
        experienceYears: 2,
        hasSkck: true,
        hasHealth: true,
      );

      expect(repo.services.length, equals(1));
      expect(repo.vouchers.length, equals(1));
      expect(repo.findValidVoucher('HEMAT10', 50000), isNotNull);
      expect(AuthService.resolveRoleForEmail('andi.pekerja@joclean.id'),
          equals(UserRole.cleaner));

      // 2. Customer places order -> syncs into AdminRepository
      final order = ActiveBooking(
        orderId: 'JCC-ZERO-101',
        serviceTitle: repo.services.first.title,
        propertyLabel: 'Kamar Kos 01',
        scheduleTime: 'Hari ini, 17:00 WIB',
        address: 'Jl. Pogung Baru No. 9, Sleman',
        cleaner: AdminRepository.unassignedCleanerPlaceholder,
        status: BookingStatus.confirmed,
        totalPrice: 100000,
        userId: 'cust_zero_1',
        createdAt: DateTime.now(),
        paymentMethod: 'Xendit QRIS',
      );
      await bookingService.createBooking(order);
      repo.syncFromBookingService();

      final syncedOrder = repo.orders
          .where((o) => o.booking.orderId == 'JCC-ZERO-101')
          .firstOrNull;
      expect(syncedOrder, isNotNull);
      expect(syncedOrder!.isAssigned, isFalse);

      // 3. Worker accepts and completes job -> earns 85% net share (Rp 85.000)
      await repo.acceptCleanerJob('JCC-ZERO-101', worker);
      expect(
        (await bookingService.streamBookingById('JCC-ZERO-101').first)?.status,
        equals(BookingStatus.onTheWay),
      );

      await repo.completeCleanerJob('JCC-ZERO-101', worker.profile.id);
      final updatedWorker = repo.findCleanerByEmail('andi.pekerja@joclean.id')!;
      expect(updatedWorker.walletBalance, equals(85000));
      expect(updatedWorker.profile.totalJobs, equals(1));

      // 4. Worker requests payout and Admin approves it
      repo.requestPayout(
        cleanerId: updatedWorker.profile.id,
        grossAmount: 85000,
        destination: updatedWorker.bankAccount,
      );
      expect(repo.payouts.length, equals(1));

      repo.decidePayout(repo.payouts.first.id, PayoutStatus.approved);
      final afterPayoutWorker =
          repo.findCleanerByEmail('andi.pekerja@joclean.id')!;
      expect(afterPayoutWorker.walletBalance, equals(0));
      expect(repo.auditLogs.first.action, equals('PAYOUT_APPROVED'));
      expect(repo.auditLogs.first.level, equals(AuditLevel.security));
    });

    test('Customer booking, rating, warranty, cancellation & support chat sync with Admin and Worker',
        () async {
      final worker = repo.registerCleaner(
        name: 'Citra Cleaner',
        email: 'citra.pekerja@joclean.id',
        role: 'Mitra Kebersihan',
        phone: '0812555666',
        subCluster: DiyZone.bantul,
        zoneDetail: 'Sewon, Bantul',
        bankAccount: 'BNI 7788',
        experienceYears: 2,
        hasSkck: true,
        hasHealth: true,
      );

      final booking = ActiveBooking(
        orderId: 'JCC-SYNC-201',
        serviceTitle: 'Cuci Kamar Kos',
        propertyLabel: 'Kamar Standar',
        scheduleTime: 'Hari ini, 14:00 WIB',
        address: 'Sewon, Bantul',
        cleaner: AdminRepository.unassignedCleanerPlaceholder,
        status: BookingStatus.confirmed,
        totalPrice: 80000,
        userId: 'cust_sync_1',
        createdAt: DateTime.now(),
        paymentMethod: 'GoPay E-Wallet',
      );

      // 1. Customer checkout ingests order and registers/updates Customer directory
      await repo.ingestCustomerBooking(
        booking,
        customerName: 'Raka Customer',
        customerEmail: 'raka@gmail.com',
        explicitZone: DiyZone.bantul,
      );
      expect(repo.orders.length, equals(1));
      expect(repo.customers.length, equals(1));
      expect(repo.customers.first.totalOrders, equals(1));
      expect(repo.customers.first.totalSpent, equals(80000));
      expect(repo.customers.first.cityArea, equals('Bantul'));

      // 2. Worker accepts, starts, and completes order -> Customer rates 4.5 -> Cleaner profile rating updates
      await repo.acceptCleanerJob('JCC-SYNC-201', worker);
      await repo.updateOrderStatus('JCC-SYNC-201', BookingStatus.inProgress);
      await repo.completeCleanerJob('JCC-SYNC-201', worker.profile.id);
      await repo.submitOrderRating(
        orderId: 'JCC-SYNC-201',
        rating: 4.5,
        reviewText: 'Bersih banget dan ramah',
      );

      final ratedCleaner = repo.findCleanerByEmail('citra.pekerja@joclean.id')!;
      expect(ratedCleaner.profile.rating, equals(4.5));
      expect(repo.orders.first.booking.userRating, equals(4.5));

      // 3. Customer claims warranty -> Admin resolves as re-clean
      repo.claimOrderWarranty('JCC-SYNC-201', reason: 'Sudut kamar mandi belum disikat');
      expect(repo.orders.first.warrantyStatus, equals(WarrantyClaimStatus.claimed));
      await repo.resolveWarranty('JCC-SYNC-201', WarrantyClaimStatus.reclean);
      expect(repo.orders.first.warrantyStatus, equals(WarrantyClaimStatus.reclean));
      expect(repo.orders.first.booking.status, equals(BookingStatus.confirmed));

      // 4. Support ticket chat syncs Customer -> Admin reply -> Customer sees reply
      final ticketId = repo.createOrAppendSupportTicket(
        customerEmail: 'raka@gmail.com',
        customerName: 'Raka Customer',
        topic: 'Pesan Bantuan & CS Pelanggan',
        message: 'Kak, kapan jadwal re-clean dimulai?',
        orderId: 'JCC-SYNC-201',
      );
      expect(repo.tickets.length, equals(1));
      repo.replySupportTicket(ticketId, 'Mitra dijadwalkan ulang pukul 16:00 WIB.', resolve: false);
      final custTickets = repo.ticketsForCustomer(email: 'raka@gmail.com');
      expect(custTickets.first.status, equals(TicketStatus.replied));
      expect(custTickets.first.messages.length, equals(2));
      expect(custTickets.first.messages.last.sender, equals('admin'));

      // 5. Customer cancels an unassigned confirmed order -> auto-refunded & removed from worker queue
      final cancelOrder = ActiveBooking(
        orderId: 'JCC-SYNC-202',
        serviceTitle: 'Pembersihan AC',
        propertyLabel: '1 Unit',
        scheduleTime: 'Besok 10:00 WIB',
        address: 'Sleman',
        cleaner: AdminRepository.unassignedCleanerPlaceholder,
        status: BookingStatus.confirmed,
        totalPrice: 90000,
        userId: 'cust_sync_1',
        createdAt: DateTime.now(),
        paymentMethod: 'QRIS Real-Time',
      );
      await repo.ingestCustomerBooking(
        cancelOrder,
        customerName: 'Raka Customer',
        customerEmail: 'raka@gmail.com',
      );
      repo.cancelCustomerOrder('JCC-SYNC-202');
      final cancelledRec =
          repo.orders.firstWhere((o) => o.booking.orderId == 'JCC-SYNC-202');
      expect(cancelledRec.isCancelled, isTrue);
      expect(cancelledRec.paymentStatus, equals(AdminPaymentStatus.refunded));
    });
  });

  group('Strict 3-Role Separation Tests (Admin, Pekerja, Customer)', () {
    test('Role resolution separates Admin, Worker, and Customer strictly', () {
      expect(
        AuthService.resolveRoleForEmail('alfarezeljopalino1@gmail.com'),
        equals(UserRole.admin),
      );

      repo.registerCleaner(
        name: 'Budi Worker',
        email: 'worker@joclean.id',
        role: 'Cleaner',
        phone: '08123456789',
        subCluster: DiyZone.sleman,
        zoneDetail: 'Sleman',
        bankAccount: 'BCA 999',
        experienceYears: 1,
        hasSkck: true,
        hasHealth: true,
      );
      expect(
        AuthService.resolveRoleForEmail('worker@joclean.id'),
        equals(UserRole.cleaner),
      );
      expect(
        AuthService.resolveRoleForEmail('customer.biasa@gmail.com'),
        equals(UserRole.customer),
      );

      // Even if Firestore document says role=admin, other emails are downgraded
      final impostor = AppUser.fromMap(
        {
          'fullName': 'User Lain',
          'email': 'bukan.admin@gmail.com',
          'role': 'admin',
        },
        'uid_impostor',
      );
      expect(impostor.role, equals(UserRole.customer));
    });

    testWidgets('Primary admin opens AdminPortalScreen without cross-role switcher',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: AdminPortalScreen(
            currentUserEmailOverride: 'alfarezeljopalino1@gmail.com',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('alfarezeljopalino1@gmail.com'), findsOneWidget);
      expect(find.text('Keluar Akun'), findsOneWidget);
      expect(find.text('Portal Customer'), findsNothing);
    });

    testWidgets('Registered worker opens CleanerPartnerModeScreen without Customer switcher',
        (WidgetTester tester) async {
      repo.registerCleaner(
        name: 'Sari Pekerja',
        email: 'sari.pekerja@gmail.com',
        role: 'Mitra Kebersihan',
        phone: '0812999888',
        subCluster: DiyZone.sleman,
        zoneDetail: 'Sleman',
        bankAccount: 'Mandiri 1122',
        experienceYears: 1,
        hasSkck: true,
        hasHealth: true,
      );

      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: CleanerPartnerModeScreen(
            currentUserEmailOverride: 'sari.pekerja@gmail.com',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Portal Pekerja JoCleanCare'), findsOneWidget);
      expect(find.text('Sari Pekerja'), findsOneWidget);
      expect(find.text('Rp 0'), findsOneWidget);
      expect(find.text('Customer Mode'), findsNothing);
      expect(find.text('Keluar Akun'), findsOneWidget);
    });

    testWidgets('Non-admin cannot enter AdminPortalScreen and Customer Akun tab has no cross-role links',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: AdminPortalScreen(
            currentUserEmailOverride: 'userbiasa@gmail.com',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CustomerHomeScreen), findsOneWidget);
      expect(find.byType(AdminPortalScreen), findsNothing);
      expect(find.text('Belum Ada Layanan Tersedia'), findsOneWidget);
      expect(find.text('Kalkulator Estimasi'), findsOneWidget);
      expect(find.text('Juragan Kos B2B'), findsOneWidget);
      expect(find.text('AI CleanScan'), findsOneWidget);
      expect(find.text('Voice Booking AI'), findsOneWidget);
      expect(find.text('CleanStreak & Koin'), findsNothing);
      expect(find.text('Before-After Slider'), findsNothing);
      expect(find.text('Lolos Ibu Kos'), findsNothing);

      await tester.tap(find.text('Akun'));
      await tester.pumpAndSettle();
      expect(find.text('Beralih ke Portal Admin & Operasi'), findsNothing);
      expect(find.text('Beralih ke Mode Mitra Cleaner'), findsNothing);
      expect(find.text('INOVASI & FITUR KHUSUS'), findsNothing);
      expect(find.text('CleanStreak & Hadiah JoCoins'), findsNothing);
      expect(find.text('Sertifikat Lolos Inspeksi Ibu Kos'), findsNothing);
      expect(find.text('Transformasi Before-After Kamar'), findsNothing);
      expect(find.text('Alamat Tersimpan (Kos, Rumah)'), findsOneWidget);
      expect(find.text('Keluar dari Akun'), findsOneWidget);
    });

    testWidgets(
        'AI CleanScan and SmartEstimator CTA buttons pop modal first and keep BookingCustomizerSheet open',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      repo.addServicePricing(
        title: 'Deep Clean Kamar Mandi',
        category: 'Spesialis Kerak',
        basePrice: 65000,
        priceUnit: 'per paket',
        estimatedHours: 1.5,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: CustomerHomeScreen(
            currentUserEmailOverride: 'userbiasa@gmail.com',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tap AI CleanScan tile -> tap 'Pesan Paket Rekomendasi AI Ini'
      final aiScanTile = find.text('AI CleanScan');
      await tester.ensureVisible(aiScanTile);
      await tester.tap(aiScanTile);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(find.byType(AiCleanScanSheet), findsOneWidget);
      final aiOrderBtn = find.text('Pesan Paket Rekomendasi AI Ini');
      await tester.ensureVisible(aiOrderBtn);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(aiOrderBtn);
      await tester.pumpAndSettle();

      expect(find.byType(AiCleanScanSheet), findsNothing);
      expect(find.byType(BookingCustomizerSheet), findsOneWidget);
      expect(find.text('Langsung Pesan'), findsOneWidget);

      // Dismiss BookingCustomizerSheet and verify SmartWorkloadEstimatorSheet CTA too
      await tester.tap(
        find.descendant(
          of: find.byType(BookingCustomizerSheet),
          matching: find.byIcon(Icons.close),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BookingCustomizerSheet), findsNothing);

      final estTile = find.text('Kalkulator Estimasi');
      await tester.ensureVisible(estTile);
      await tester.tap(estTile);
      await tester.pumpAndSettle();

      expect(find.byType(SmartWorkloadEstimatorSheet), findsOneWidget);
      final estOrderBtn = find.text('Gunakan Estimasi Ini untuk Pemesanan');
      await tester.ensureVisible(estOrderBtn);
      await tester.pumpAndSettle();
      await tester.tap(estOrderBtn);
      await tester.pumpAndSettle();

      expect(find.byType(SmartWorkloadEstimatorSheet), findsNothing);
      expect(find.byType(BookingCustomizerSheet), findsOneWidget);
      expect(find.text('Langsung Pesan'), findsOneWidget);
    });
  });

  group('AdminPortalScreen Empty-State & Responsive Widget Tests', () {
    testWidgets('Renders desktop layout and switches across all empty modules cleanly',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: AdminPortalScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Live Dispatch'), findsWidgets);
      expect(find.text('Tidak ada order yang cocok dengan filter saat ini.'), findsOneWidget);

      await tester.tap(find.text('Armada & KYC Mitra'));
      await tester.pumpAndSettle();
      expect(find.text('Daftar armada & kelengkapan KYC (0)'), findsOneWidget);

      await tester.tap(find.text('Juragan Kos B2B'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada antrean booking massal kos.'), findsOneWidget);

      await tester.tap(find.text('Pelanggan & Tiket'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada akun pelanggan terdaftar.'), findsOneWidget);

      await tester.tap(find.text('Keuangan & Payout'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada pengajuan pencairan saldo pekerja.'), findsOneWidget);

      await tester.tap(find.text('Tarif, Promo & Koin'));
      await tester.pumpAndSettle();
      expect(find.text('Tambah layanan'), findsOneWidget);
      expect(find.text('Tambah reward'), findsOneWidget);

      await tester.tap(find.text('Sains Data & BI'));
      await tester.pumpAndSettle();
      expect(find.text('Run-rate GMV & volume pemesanan (14 hari terakhir)'), findsOneWidget);

      await tester.tap(find.text('Audit & Broadcast'));
      await tester.pumpAndSettle();
      expect(find.text('Tidak ada log audit yang sesuai filter.'), findsOneWidget);
    });

    testWidgets('Renders narrow desktop (1024x768) and mobile layout without overflow across sections',
        (WidgetTester tester) async {
      for (final size in [const Size(1024, 768), const Size(390, 844)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        for (final section in AdminSection.values) {
          await tester.pumpWidget(
            MaterialApp(
              home: AdminPortalScreen(
                key: ValueKey('${size.width}_${section.name}'),
                initialSection: section,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(section.title), findsWidgets);
        }
      }
      tester.view.resetPhysicalSize();
    });
  });

  group('Admin Customer-Targeted Discounts & Gojek/GoPartner Onboarding Tests', () {
    testWidgets('Admin grants personal customer discount synced privately to Checkout',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      repo.upsertCustomerFromAuth(
        uid: 'cust_alice',
        fullName: 'Alice Wijaya',
        email: 'alice@mail.com',
        phoneNumber: '+628111111111',
        cityArea: 'Sleman',
      );
      repo.upsertCustomerFromAuth(
        uid: 'cust_bob',
        fullName: 'Bob Santoso',
        email: 'bob@mail.com',
        phoneNumber: '+628222222222',
        cityArea: 'Bantul',
      );

      final aliceEntry = repo.findCustomerByEmail('alice@mail.com')!;
      final personal = repo.grantCustomerDiscount(
        customer: aliceEntry,
        code: 'ALICEVIP25',
        title: 'Promo Spesial Alice',
        isPercentage: true,
        discountValue: 25,
        minOrder: 40000,
        usageLimit: 1,
      );

      expect(personal.isPersonal, isTrue);
      expect(repo.vouchersForCustomer('alice@mail.com').any((v) => v.code == 'ALICEVIP25'), isTrue);
      expect(repo.vouchersForCustomer('bob@mail.com').any((v) => v.code == 'ALICEVIP25'), isFalse);
      expect(repo.findValidVoucher('ALICEVIP25', 80000, customerEmail: 'alice@mail.com'), isNotNull);
      expect(repo.findValidVoucher('ALICEVIP25', 80000, customerEmail: 'bob@mail.com'), isNull);

      await tester.pumpWidget(
        const MaterialApp(
          home: AdminPortalScreen(initialSection: AdminSection.customers),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('1 kupon'), findsOneWidget);
      expect(find.text('Beri Diskon'), findsWidgets);

      await tester.tap(find.text('Beri Diskon').first);
      await tester.pumpAndSettle();
      expect(find.text('Beri Diskon Khusus Pelanggan'), findsOneWidget);
      await tester.tap(find.text('Kirim Diskon'));
      await tester.pumpAndSettle();

      expect(repo.vouchersForCustomer('bob@mail.com').length, equals(1));

      await tester.pumpWidget(
        MaterialApp(
          home: CheckoutPaymentScreen(
            items: const [
              CartItem(
                id: 'cart-alice-1',
                serviceTitle: 'Cuci AC',
                unit: CustomizerUnitOption(
                  id: 'ac_1',
                  label: '1 Unit AC',
                  description: 'AC Split 0.5-1 PK',
                  price: 80000,
                ),
                addons: [],
                totalPrice: 80000,
              ),
            ],
            activeAddress: const {
              'label': 'Kos',
              'address': 'Pogung Baru, Sleman',
              'notes': 'Gerbang hijau',
              'zone': 'sleman',
            },
            customerName: 'Alice Wijaya',
            customerEmail: 'alice@mail.com',
            onBookingCreated: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Khusus • ALICEVIP25 (25%)'), findsOneWidget);
      await tester.tap(find.text('Khusus • ALICEVIP25 (25%)'));
      await tester.pumpAndSettle();
      expect(find.text('ALICEVIP25 (Diskon 25%)'), findsOneWidget);
    });

    testWidgets('Customer 2-step Gojek onboarding supports +62 lookup and Klaster DIY',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: CustomerAuthScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();

      final step1Fields = find.byType(TextField);
      await tester.enterText(step1Fields.at(0), '081234567890');
      await tester.enterText(step1Fields.at(1), 'nadia.jogja@mail.com');
      await tester.enterText(step1Fields.at(2), 'NadiaPass99');
      await tester.pump();

      await tester.ensureVisible(find.text('Lanjut Langkah 2'));
      await tester.tap(find.text('Lanjut Langkah 2'));
      await tester.pumpAndSettle();

      expect(find.text('Pilih Klaster Layanan Utama (DIY)'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), 'Nadia Putri');
      await tester.tap(find.text('Kota Yogyakarta'));
      await tester.pump();

      await tester.ensureVisible(find.text('Buat Akun & Mulai'));
      await tester.tap(find.text('Buat Akun & Mulai'));
      await tester.pumpAndSettle();

      expect(find.byType(CustomerHomeScreen), findsOneWidget);
      expect(
        AuthService().resolveSignInIdentifierToEmail('081234567890'),
        equals('nadia.jogja@mail.com'),
      );
    });

    testWidgets('GoPartner self-registration enters Pending KYC before Admin ACC',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: CustomerAuthScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Daftar Mitra'));
      await tester.pumpAndSettle();
      expect(find.text('Bergabung sebagai Mitra Profesional'), findsOneWidget);

      final pStep1Fields = find.byType(TextField);
      await tester.enterText(pStep1Fields.at(0), 'Rudi Hartono');
      await tester.enterText(pStep1Fields.at(1), '81398765432');
      await tester.enterText(pStep1Fields.at(2), 'rudi.mitra@mail.com');
      await tester.enterText(pStep1Fields.at(3), 'Depok / Seturan');
      await tester.enterText(pStep1Fields.at(5), 'MitraPass99');
      await tester.pump();

      await tester.ensureVisible(find.text('Lanjut Berkas KYC (Tahap 2/2)'));
      await tester.tap(find.text('Lanjut Berkas KYC (Tahap 2/2)'));
      await tester.pumpAndSettle();

      final pStep2Fields = find.byType(TextField);
      await tester.enterText(pStep2Fields.at(0), '3404012345678901');
      await tester.enterText(pStep2Fields.at(1), 'BCA 8810112233 a.n. Rudi');
      await tester.pump();

      await tester.ensureVisible(find.text('Kirim Pendaftaran Mitra'));
      await tester.tap(find.text('Kirim Pendaftaran Mitra'));
      await tester.pumpAndSettle();

      expect(find.byType(CleanerPartnerModeScreen), findsOneWidget);
      expect(find.text('Menunggu ACC Verifikasi KYC Admin'), findsOneWidget);

      final applicant = repo.findCleanerByEmail('rudi.mitra@mail.com')!;
      expect(applicant.verificationStatus, equals(CleanerVerificationStatus.pending));
      expect(applicant.isOnDuty, isFalse);

      // Admin ACC KYC unlocks partner dashboard
      repo.updateCleanerVerification(
        applicant.profile.id,
        CleanerVerificationStatus.verified,
        skck: true,
        health: true,
      );
      await tester.pumpAndSettle();

      expect(find.text('Menunggu ACC Verifikasi KYC Admin'), findsNothing);
      expect(
        repo.findCleanerByEmail('rudi.mitra@mail.com')!.verificationStatus,
        equals(CleanerVerificationStatus.verified),
      );
    });

    test('AdminRepository realtime sync server bridge pushes & pulls 3-portal state cleanly',
        () async {
      addTearDown(() => repo.stopRealtimeSync());

      final serverState = <String, dynamic>{
        'version': 2,
        'cleaners': [
          {
            'profile': {
              'id': 'partner-sync-1',
              'name': 'Dina Mitra Web',
              'role': 'Mitra General & Deep Clean',
              'rating': 4.9,
              'totalJobs': 3,
              'experienceYears': 2,
              'isVerifiedPoliceRecord': true,
              'isHealthCheckPassed': true,
              'avatarInitials': 'DM',
            },
            'email': 'dina.mitra@mail.com',
            'phoneNumber': '+6281299998888',
            'zoneDetail': 'Pogung, Sleman',
            'subCluster': 'sleman',
            'isOnDuty': true,
            'verificationStatus': 'verified',
            'completionRate': 100.0,
            'walletBalance': 170000,
            'bankAccount': 'BCA 8800112233',
          },
        ],
        'orders': [],
        'services': [
          {
            'id': 'srv-1',
            'title': 'Cuci Kasur & Tungau',
            'category': 'Deep Clean',
            'basePrice': 90000,
            'priceUnit': 'per unit',
            'estimatedHours': 2.0,
            'isActive': true,
          },
        ],
        'vouchers': [],
        'rewards': [],
        'aqiConfig': {
          'isEnabled': false,
          'zoneLabel': '',
          'aqiScore': 0,
          'humidityPct': 0,
          'recommendedService': '',
          'headline': '',
        },
        'payouts': [],
        'bulkOrders': [],
        'incidents': [],
        'customers': [],
        'tickets': [],
        'auditLogs': [],
      };

      var pushCount = 0;
      final mockClient = MockClient((request) async {
        if (request.method == 'GET' && request.url.path == '/api/state') {
          return http.Response(jsonEncode(serverState), 200);
        }
        if (request.method == 'PUT' && request.url.path == '/api/state') {
          pushCount++;
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          serverState.addAll(body);
          serverState['version'] = (serverState['version'] as int) + 1;
          return http.Response(
            jsonEncode({'ok': true, 'version': serverState['version']}),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      await repo.startRealtimeSync(
        baseUrl: 'http://localhost:4100',
        client: mockClient,
      );

      expect(repo.isRealtimeSyncActive, isTrue);
      expect(repo.remoteSyncVersion, equals(2));
      expect(repo.findCleanerByEmail('dina.mitra@mail.com')?.walletBalance, equals(170000));
      expect(repo.services.single.title, equals('Cuci Kasur & Tungau'));

      // Local customer booking triggers PUT /api/state to sync server
      await bookingService.createBooking(
        ActiveBooking(
          orderId: 'JCC-BRIDGE-1',
          serviceTitle: 'Cuci Kasur & Tungau',
          propertyLabel: '1 Springbed',
          scheduleTime: 'Hari ini, 19:00 WIB',
          address: 'Pogung, Sleman',
          cleaner: AdminRepository.unassignedCleanerPlaceholder,
          status: BookingStatus.confirmed,
          totalPrice: 90000,
          userId: 'cust_sync_1',
          createdAt: DateTime.now(),
          paymentMethod: 'QRIS Real-Time',
        ),
      );
      repo.syncFromBookingService();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(pushCount, greaterThanOrEqualTo(1));
      expect((serverState['orders'] as List).length, equals(1));

      // Simulated remote worker update from Web Mitra (:5174) bumps version
      final remoteOrders = serverState['orders'] as List;
      (remoteOrders.first as Map<String, dynamic>)['isAssigned'] = true;
      ((remoteOrders.first as Map<String, dynamic>)['booking'] as Map<String, dynamic>)['status'] =
          'onTheWay';
      serverState['version'] = 99;

      await repo.pullFromSyncServer();
      expect(repo.remoteSyncVersion, equals(99));
      expect(
        (await bookingService.streamBookingById('JCC-BRIDGE-1').first)?.status,
        equals(BookingStatus.onTheWay),
      );
    });

    testWidgets('2-way Grab/Gojek Order Chat Room syncs Customer <-> Mitra on Flutter portals',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final sari = repo.registerCleaner(
        name: 'Sari Mitra',
        email: 'sari.chat@mail.com',
        role: 'Mitra Kebersihan',
        phone: '081255556666',
        subCluster: DiyZone.sleman,
        zoneDetail: 'Pogung',
        bankAccount: 'BCA 998877',
        experienceYears: 2,
        hasSkck: true,
        hasHealth: true,
      );

      final booking = ActiveBooking(
        orderId: 'JCC-CHAT-88',
        serviceTitle: 'Deep Clean Kamar',
        propertyLabel: '1 Kamar Kos',
        scheduleTime: 'Hari ini, 16:00 WIB',
        address: 'Jl. Kaliurang KM 5',
        cleaner: AdminRepository.unassignedCleanerPlaceholder,
        status: BookingStatus.confirmed,
        totalPrice: 75000,
        userId: 'cust_chat_1',
        createdAt: DateTime.now(),
        paymentMethod: 'QRIS Real-Time',
      );
      await repo.ingestCustomerBooking(
        booking,
        customerName: 'Rama Pratama',
        customerEmail: 'rama@mail.com',
        customerPhone: '+6281200009999',
        explicitZone: DiyZone.sleman,
      );
      await repo.acceptCleanerJob('JCC-CHAT-88', sari);

      // 1. Customer opens OrderTrackingScreen -> taps Chat Mitra -> sends quick message
      await tester.pumpWidget(
        MaterialApp(
          home: OrderTrackingScreen(booking: booking),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Chat Mitra'));
      await tester.tap(find.text('Chat Mitra'));
      await tester.pumpAndSettle();

      expect(find.byType(LiveChatScreen), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Mas sudah dekat lokasi?');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(repo.orderChatMessages('JCC-CHAT-88').length, equals(1));
      expect(repo.orderChatMessages('JCC-CHAT-88').first.sender, equals('customer'));

      // 2. Worker opens CleanerPartnerModeScreen -> sees Chat Customer (1) -> replies
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: const CleanerPartnerModeScreen(
            currentUserEmailOverride: 'sari.chat@mail.com',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Chat Customer (1)'));
      await tester.tap(find.text('Chat Customer (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Mas sudah dekat lokasi?'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Saya sudah di depan pagar ya kak');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      final msgs = repo.orderChatMessages('JCC-CHAT-88');
      expect(msgs.length, equals(2));
      expect(msgs.last.sender, equals('cleaner'));
      expect(msgs.last.senderName, equals('Sari Mitra'));
      expect(find.text('Saya sudah di depan pagar ya kak'), findsOneWidget);
    });
  });
}
