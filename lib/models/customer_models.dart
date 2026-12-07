import 'package:flutter/material.dart';

class CustomizerUnitOption {
  final String id;
  final String label;
  final String description;
  final int price;

  const CustomizerUnitOption({
    required this.id,
    required this.label,
    required this.description,
    required this.price,
  });
}

class CustomizerAddonOption {
  final String id;
  final String name;
  final String desc;
  final int price;

  const CustomizerAddonOption({
    required this.id,
    required this.name,
    required this.desc,
    required this.price,
  });
}

class CleaningServiceItem {
  final String id;
  final String title;
  final String category;
  final String durationLabel;
  final int basePrice;
  final String shortDesc;
  final List<String> inclusionList;
  final IconData icon;

  const CleaningServiceItem({
    required this.id,
    required this.title,
    required this.category,
    required this.durationLabel,
    required this.basePrice,
    required this.shortDesc,
    required this.inclusionList,
    required this.icon,
  });
}

class ServiceAddon {
  final String id;
  final String name;
  final String desc;
  final int price;

  const ServiceAddon({
    required this.id,
    required this.name,
    required this.desc,
    required this.price,
  });
}

class CleanerProfile {
  final String id;
  final String name;
  final String role;
  final double rating;
  final int totalJobs;
  final int experienceYears;
  final bool isVerifiedPoliceRecord; // SKCK
  final bool isHealthCheckPassed;
  final String avatarInitials;

  const CleanerProfile({
    required this.id,
    required this.name,
    required this.role,
    required this.rating,
    required this.totalJobs,
    required this.experienceYears,
    required this.isVerifiedPoliceRecord,
    required this.isHealthCheckPassed,
    required this.avatarInitials,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'role': role,
      'rating': rating,
      'totalJobs': totalJobs,
      'experienceYears': experienceYears,
      'isVerifiedPoliceRecord': isVerifiedPoliceRecord,
      'isHealthCheckPassed': isHealthCheckPassed,
      'avatarInitials': avatarInitials,
    };
  }

  factory CleanerProfile.fromMap(Map<String, dynamic> map) {
    return CleanerProfile(
      id: map['id']?.toString() ?? 'cleaner_default',
      name: map['name']?.toString() ?? 'Menunggu Penugasan',
      role: map['role']?.toString() ?? 'Mitra Kebersihan',
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
      totalJobs: (map['totalJobs'] as num?)?.toInt() ?? 0,
      experienceYears: (map['experienceYears'] as num?)?.toInt() ?? 0,
      isVerifiedPoliceRecord: map['isVerifiedPoliceRecord'] as bool? ?? false,
      isHealthCheckPassed: map['isHealthCheckPassed'] as bool? ?? false,
      avatarInitials: map['avatarInitials']?.toString() ?? 'JC',
    );
  }
}

enum BookingStatus {
  confirmed('Terkonfirmasi'),
  onTheWay('Menuju Lokasi'),
  inProgress('Pembersihan Berjalan'),
  completed('Selesai');

  final String label;
  const BookingStatus(this.label);
}

class ActiveBooking {
  final String orderId;
  final String serviceTitle;
  final String propertyLabel;
  final String scheduleTime;
  final String address;
  final CleanerProfile cleaner;
  final BookingStatus status;
  final int totalPrice;
  final String? userId;
  final DateTime? createdAt;
  final String? paymentMethod;
  final double? userRating;
  final String? userReview;

  const ActiveBooking({
    required this.orderId,
    required this.serviceTitle,
    required this.propertyLabel,
    required this.scheduleTime,
    required this.address,
    required this.cleaner,
    required this.status,
    required this.totalPrice,
    this.userId,
    this.createdAt,
    this.paymentMethod,
    this.userRating,
    this.userReview,
  });

  ActiveBooking copyWith({
    String? orderId,
    String? serviceTitle,
    String? propertyLabel,
    String? scheduleTime,
    String? address,
    CleanerProfile? cleaner,
    BookingStatus? status,
    int? totalPrice,
    String? userId,
    DateTime? createdAt,
    String? paymentMethod,
    double? userRating,
    String? userReview,
  }) {
    return ActiveBooking(
      orderId: orderId ?? this.orderId,
      serviceTitle: serviceTitle ?? this.serviceTitle,
      propertyLabel: propertyLabel ?? this.propertyLabel,
      scheduleTime: scheduleTime ?? this.scheduleTime,
      address: address ?? this.address,
      cleaner: cleaner ?? this.cleaner,
      status: status ?? this.status,
      totalPrice: totalPrice ?? this.totalPrice,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      userRating: userRating ?? this.userRating,
      userReview: userReview ?? this.userReview,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'orderId': orderId,
      'serviceTitle': serviceTitle,
      'propertyLabel': propertyLabel,
      'scheduleTime': scheduleTime,
      'address': address,
      'cleaner': cleaner.toMap(),
      'status': status.name,
      'totalPrice': totalPrice,
      'userId': userId,
      'createdAt': createdAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
      'paymentMethod': paymentMethod ?? 'QRIS',
      'userRating': userRating,
      'userReview': userReview,
    };
  }

  factory ActiveBooking.fromMap(Map<String, dynamic> map) {
    BookingStatus parseStatus(String? name) {
      if (name == null) return BookingStatus.confirmed;
      for (final s in BookingStatus.values) {
        if (s.name == name || s.label == name) return s;
      }
      return BookingStatus.confirmed;
    }

    DateTime? parsedCreatedAt;
    if (map['createdAt'] != null) {
      try {
        parsedCreatedAt = DateTime.parse(map['createdAt'].toString());
      } catch (_) {}
    }

    return ActiveBooking(
      orderId: map['orderId']?.toString() ?? 'JCC-0000',
      serviceTitle: map['serviceTitle']?.toString() ?? 'Layanan Kebersihan',
      propertyLabel: map['propertyLabel']?.toString() ?? 'Unit Properti',
      scheduleTime: map['scheduleTime']?.toString() ?? 'Hari ini',
      address: map['address']?.toString() ?? 'Alamat Pemesan',
      cleaner: map['cleaner'] is Map
          ? CleanerProfile.fromMap(Map<String, dynamic>.from(map['cleaner'] as Map))
          : const CleanerProfile(
              id: 'cleaner_default',
              name: 'Menunggu Penugasan',
              role: 'Menunggu konfirmasi Admin',
              rating: 0.0,
              totalJobs: 0,
              experienceYears: 0,
              isVerifiedPoliceRecord: false,
              isHealthCheckPassed: false,
              avatarInitials: 'JC',
            ),
      status: parseStatus(map['status']?.toString()),
      totalPrice: (map['totalPrice'] as num?)?.toInt() ?? 0,
      userId: map['userId']?.toString(),
      createdAt: parsedCreatedAt,
      paymentMethod: map['paymentMethod']?.toString(),
      userRating: (map['userRating'] as num?)?.toDouble(),
      userReview: map['userReview']?.toString(),
    );
  }
}

class CartItem {
  final String id;
  final String serviceTitle;
  final CustomizerUnitOption unit;
  final List<CustomizerAddonOption> addons;
  final int totalPrice;

  const CartItem({
    required this.id,
    required this.serviceTitle,
    required this.unit,
    required this.addons,
    required this.totalPrice,
  });
}
