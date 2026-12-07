import 'package:flutter_test/flutter_test.dart';
import 'package:jocleancare/models/customer_models.dart';
import 'package:jocleancare/services/booking_service.dart';

void main() {
  group('Booking to Rating Flow Test', () {
    final bookingService = BookingService();

    const mockCleaner = CleanerProfile(
      id: 'cleaner-01',
      name: 'Rian Prasetyo',
      role: 'Spesialis Kebersihan Bersertifikat',
      rating: 4.9,
      totalJobs: 152,
      experienceYears: 3,
      isVerifiedPoliceRecord: true,
      isHealthCheckPassed: true,
      avatarInitials: 'RP',
    );
    final testBooking = ActiveBooking(
      orderId: 'JCC-TEST-001',
      serviceTitle: 'Pembersihan Rumah Standar',
      propertyLabel: 'Rumah Tinggal (2 Lantai)',
      scheduleTime: 'Hari ini, 14:00 WIB',
      address: 'Jl. Kaliurang KM 5.5, Sleman',
      cleaner: mockCleaner,
      status: BookingStatus.confirmed,
      totalPrice: 150000,
      userId: 'test_user_jopal',
      createdAt: DateTime.now(),
      paymentMethod: 'Xendit QRIS',
    );

    test('1. Create booking and verify status is confirmed', () async {
      await bookingService.createBooking(testBooking);

      final initialBooking = await bookingService.streamBookingById(testBooking.orderId).first;
      expect(initialBooking, isNotNull);
      expect(initialBooking!.orderId, equals('JCC-TEST-001'));
      expect(initialBooking.status, equals(BookingStatus.confirmed));
      expect(initialBooking.totalPrice, equals(150000));
    });

    test('2. Progress booking status to onTheWay, inProgress, then completed', () async {
      // Step 2a: onTheWay
      await bookingService.updateBookingStatus(testBooking.orderId, BookingStatus.onTheWay);
      var current = await bookingService.streamBookingById(testBooking.orderId).first;
      expect(current?.status, equals(BookingStatus.onTheWay));

      // Step 2b: inProgress
      await bookingService.updateBookingStatus(testBooking.orderId, BookingStatus.inProgress);
      current = await bookingService.streamBookingById(testBooking.orderId).first;
      expect(current?.status, equals(BookingStatus.inProgress));

      // Step 2c: completed
      await bookingService.updateBookingStatus(testBooking.orderId, BookingStatus.completed);
      current = await bookingService.streamBookingById(testBooking.orderId).first;
      expect(current?.status, equals(BookingStatus.completed));
    });

    test('3. Submit rating and review after job completed', () async {
      await bookingService.submitRatingAndReview(
        orderId: testBooking.orderId,
        rating: 5.0,
        reviewText: 'Pelayanan sangat bersih, cepat, dan mitra ramah!',
      );

      final reviewedBooking = await bookingService.streamBookingById(testBooking.orderId).first;
      expect(reviewedBooking, isNotNull);
      expect(reviewedBooking!.userRating, equals(5.0));
      expect(reviewedBooking.userReview, equals('Pelayanan sangat bersih, cepat, dan mitra ramah!'));
    });
  });
}
