import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/customer_models.dart';

class BookingService {
  // Singleton pattern
  static final BookingService _instance = BookingService._internal();
  factory BookingService() => _instance;
  BookingService._internal();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  bool get _isFirebaseAvailable => Firebase.apps.isNotEmpty;

  // In-memory cache fallback untuk mode offline / widget tests
  final List<ActiveBooking> _inMemoryCache = [];
  final StreamController<void> _cacheChangeController =
      StreamController<void>.broadcast();

  void _notifyCacheChanged() {
    if (!_cacheChangeController.isClosed) {
      _cacheChangeController.add(null);
    }
  }

  Stream<T> _watchLocalCache<T>(T Function() builder) {
    return Stream<T>.multi((controller) {
      controller.add(builder());
      final sub = _cacheChangeController.stream.listen((_) {
        if (!controller.isClosed) {
          controller.add(builder());
        }
      });
      controller.onCancel = sub.cancel;
    });
  }

  /// 1. SIMPAN PESANAN BARU KE CLOUD FIRESTORE
  Future<void> createBooking(ActiveBooking booking) async {
    // Selalu simpan ke memory cache terlebih dahulu agar instan
    final existingIndex = _inMemoryCache.indexWhere((b) => b.orderId == booking.orderId);
    if (existingIndex >= 0) {
      _inMemoryCache[existingIndex] = booking;
    } else {
      _inMemoryCache.insert(0, booking);
    }
    _notifyCacheChanged();

    if (!_isFirebaseAvailable) {
      debugPrint('[BookingService] Firebase belum aktif. Disimpan di cache lokal: ${booking.orderId}');
      return;
    }

    try {
      await _firestore
          .collection('bookings')
          .doc(booking.orderId)
          .set(booking.toMap(), SetOptions(merge: true));
      debugPrint('[BookingService] Sukses menyimpan booking ke Firestore: ${booking.orderId}');
    } catch (e) {
      debugPrint('[BookingService] Gagal simpan booking ke Firestore: $e');
    }
  }

  /// 2. STREAM REAL-TIME PESANAN MILIK USER
  Stream<List<ActiveBooking>> streamUserBookings(String? userId) {
    if (!_isFirebaseAvailable || userId == null || userId.isEmpty) {
      return _watchLocalCache(
        () => List.unmodifiable(
          userId == null || userId.isEmpty
              ? _inMemoryCache
              : _inMemoryCache.where((b) => b.userId == userId || b.userId == null),
        ),
      );
    }

    try {
      return _firestore
          .collection('bookings')
          .where('userId', isEqualTo: userId)
          .snapshots()
          .map((snapshot) {
        final list = snapshot.docs.map((doc) {
          final data = doc.data();
          return ActiveBooking.fromMap(data);
        }).toList();

        // Urutkan dari yang paling baru
        list.sort((a, b) {
          final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bTime.compareTo(aTime);
        });

        // Sinkronkan ke in-memory cache
        for (final item in list) {
          final idx = _inMemoryCache.indexWhere((b) => b.orderId == item.orderId);
          if (idx >= 0) {
            _inMemoryCache[idx] = item;
          } else {
            _inMemoryCache.add(item);
          }
        }

        return list;
      }).handleError((error) {
        debugPrint('[BookingService] Stream error: $error');
        return _inMemoryCache;
      });
    } catch (e) {
      debugPrint('[BookingService] Gagal inisialisasi stream: $e');
      return _watchLocalCache(() => List.unmodifiable(_inMemoryCache));
    }
  }

  /// 3. STREAM REAL-TIME STATUS SATU PESANAN SPESIFIK
  Stream<ActiveBooking?> streamBookingById(String orderId) {
    if (!_isFirebaseAvailable) {
      return _watchLocalCache(
        () => _inMemoryCache.where((b) => b.orderId == orderId).firstOrNull,
      );
    }

    try {
      return _firestore
          .collection('bookings')
          .doc(orderId)
          .snapshots()
          .map((snapshot) {
        if (!snapshot.exists || snapshot.data() == null) {
          return _inMemoryCache.where((b) => b.orderId == orderId).firstOrNull;
        }
        final booking = ActiveBooking.fromMap(snapshot.data()!);
        // Update cache
        final idx = _inMemoryCache.indexWhere((b) => b.orderId == orderId);
        if (idx >= 0) {
          _inMemoryCache[idx] = booking;
        } else {
          _inMemoryCache.add(booking);
        }
        return booking;
      }).handleError((_) {
        return _inMemoryCache.where((b) => b.orderId == orderId).firstOrNull;
      });
    } catch (_) {
      return _watchLocalCache(
        () => _inMemoryCache.where((b) => b.orderId == orderId).firstOrNull,
      );
    }
  }

  /// 4. UPDATE STATUS PESANAN (Terkonfirmasi -> Menuju Lokasi -> Sedang Dibersihkan -> Selesai)
  Future<void> updateBookingStatus(String orderId, BookingStatus newStatus) async {
    final idx = _inMemoryCache.indexWhere((b) => b.orderId == orderId);
    if (idx >= 0) {
      _inMemoryCache[idx] = _inMemoryCache[idx].copyWith(status: newStatus);
      _notifyCacheChanged();
    }

    if (!_isFirebaseAvailable) return;

    try {
      await _firestore.collection('bookings').doc(orderId).update({
        'status': newStatus.name,
      });
      debugPrint('[BookingService] Sukses update status pesanan $orderId -> ${newStatus.label}');
    } catch (e) {
      debugPrint('[BookingService] Gagal update status di Firestore: $e');
    }
  }

  /// 5. BERI ULASAN & RATING BINTANG
  Future<void> submitRatingAndReview({
    required String orderId,
    required double rating,
    required String reviewText,
  }) async {
    final idx = _inMemoryCache.indexWhere((b) => b.orderId == orderId);
    if (idx >= 0) {
      _inMemoryCache[idx] = _inMemoryCache[idx].copyWith(
        userRating: rating,
        userReview: reviewText,
      );
      _notifyCacheChanged();
    }

    if (!_isFirebaseAvailable) return;

    try {
      await _firestore.collection('bookings').doc(orderId).update({
        'userRating': rating,
        'userReview': reviewText,
        'reviewedAt': DateTime.now().toIso8601String(),
      });
      debugPrint('[BookingService] Sukses simpan ulasan untuk order $orderId: $rating bintang');
    } catch (e) {
      debugPrint('[BookingService] Gagal simpan ulasan ke Firestore: $e');
    }
  }

  /// Sinkronisasi langsung booking dari Sync Server / portal eksternal ke cache lokal
  void upsertRemoteBookingCache(ActiveBooking booking) {
    final idx = _inMemoryCache.indexWhere((b) => b.orderId == booking.orderId);
    if (idx >= 0) {
      final current = _inMemoryCache[idx];
      if (current.status == booking.status &&
          current.cleaner.id == booking.cleaner.id &&
          current.userRating == booking.userRating) {
        return;
      }
      _inMemoryCache[idx] = booking;
    } else {
      _inMemoryCache.insert(0, booking);
    }
    _notifyCacheChanged();
  }

  /// Mengambil daftar pesanan dari cache saat ini
  List<ActiveBooking> getCachedBookings() => List.unmodifiable(_inMemoryCache);

  /// Mengosongkan cache pesanan lokal di memori
  void clearLocalCache() {
    _inMemoryCache.clear();
    _notifyCacheChanged();
  }

  /// 6. STREAM SELURUH PESANAN UNTUK PORTAL ADMIN
  Stream<List<ActiveBooking>> streamAllBookings() {
    if (!_isFirebaseAvailable) {
      return _watchLocalCache(() => List.unmodifiable(_inMemoryCache));
    }

    try {
      return _firestore.collection('bookings').snapshots().map((snapshot) {
        final list = snapshot.docs
            .map((doc) => ActiveBooking.fromMap(doc.data()))
            .toList();
        list.sort((a, b) {
          final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bTime.compareTo(aTime);
        });
        for (final item in list) {
          final idx = _inMemoryCache.indexWhere((b) => b.orderId == item.orderId);
          if (idx >= 0) {
            _inMemoryCache[idx] = item;
          } else {
            _inMemoryCache.add(item);
          }
        }
        return list;
      }).handleError((error) {
        debugPrint('[BookingService] Admin stream error: $error');
        return List.unmodifiable(_inMemoryCache);
      });
    } catch (_) {
      return _watchLocalCache(() => List.unmodifiable(_inMemoryCache));
    }
  }

  /// 7. TUGASKAN MITRA CLEANER KE PESANAN DARI PORTAL ADMIN
  Future<void> assignCleaner(String orderId, CleanerProfile cleaner) async {
    final idx = _inMemoryCache.indexWhere((b) => b.orderId == orderId);
    if (idx >= 0) {
      _inMemoryCache[idx] = _inMemoryCache[idx].copyWith(cleaner: cleaner);
      _notifyCacheChanged();
    }

    if (!_isFirebaseAvailable) return;

    try {
      await _firestore.collection('bookings').doc(orderId).update({
        'cleaner': cleaner.toMap(),
      });
    } catch (e) {
      debugPrint('[BookingService] Gagal assign cleaner di Firestore: $e');
    }
  }
}
