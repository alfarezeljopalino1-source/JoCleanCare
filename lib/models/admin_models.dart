import 'customer_models.dart';

enum AdminSection {
  dispatch('Live Dispatch', 'Penugasan mitra & garansi 24 jam'),
  fleet('Armada & KYC Mitra', 'Verifikasi SKCK, siaga & dompet'),
  kos('Juragan Kos B2B', 'Booking massal & tiket kerusakan'),
  customers('Pelanggan & Tiket', 'JoCoins, streak & resolusi chat'),
  finance('Keuangan & Payout', 'Rekonsiliasi Xendit & withdraw'),
  pricing('Tarif, Promo & Koin', 'Harga layanan, kupon & banner AQI'),
  analytics('Sains Data & BI', 'GMV, klaster DIY & kohort retensi'),
  audit('Audit & Broadcast', 'Log intervensi & push notif FCM');

  final String title;
  final String subtitle;
  const AdminSection(this.title, this.subtitle);
}

enum DiyZone {
  sleman('Sleman'),
  kotaJogja('Kota Yogyakarta'),
  bantul('Bantul'),
  kulonProgo('Kulon Progo');

  final String label;
  const DiyZone(this.label);
}

enum CleanerVerificationStatus {
  verified('Terverifikasi'),
  pending('Perlu Review KYC'),
  suspended('Ditangguhkan');

  final String label;
  const CleanerVerificationStatus(this.label);
}

enum WarrantyClaimStatus {
  none('Tidak Ada'),
  claimed('Klaim Garansi'),
  reclean('Re-Clean Gratis'),
  refunded('Refund Penuh');

  final String label;
  const WarrantyClaimStatus(this.label);
}

enum AdminPaymentStatus {
  paid('Lunas'),
  pending('Menunggu Bayar'),
  refunded('Refunded');

  final String label;
  const AdminPaymentStatus(this.label);
}

class AdminCleanerAccount {
  final CleanerProfile profile;
  final String email;
  final String phoneNumber;
  final String zoneDetail;
  final DiyZone subCluster;
  final bool isOnDuty;
  final CleanerVerificationStatus verificationStatus;
  final double completionRate;
  final int walletBalance;
  final String bankAccount;

  const AdminCleanerAccount({
    required this.profile,
    this.email = '',
    required this.phoneNumber,
    required this.zoneDetail,
    required this.subCluster,
    required this.isOnDuty,
    required this.verificationStatus,
    required this.completionRate,
    required this.walletBalance,
    required this.bankAccount,
  });

  AdminCleanerAccount copyWith({
    CleanerProfile? profile,
    String? email,
    String? phoneNumber,
    String? zoneDetail,
    DiyZone? subCluster,
    bool? isOnDuty,
    CleanerVerificationStatus? verificationStatus,
    double? completionRate,
    int? walletBalance,
    String? bankAccount,
  }) {
    return AdminCleanerAccount(
      profile: profile ?? this.profile,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      zoneDetail: zoneDetail ?? this.zoneDetail,
      subCluster: subCluster ?? this.subCluster,
      isOnDuty: isOnDuty ?? this.isOnDuty,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      completionRate: completionRate ?? this.completionRate,
      walletBalance: walletBalance ?? this.walletBalance,
      bankAccount: bankAccount ?? this.bankAccount,
    );
  }

  Map<String, dynamic> toMap() => {
        'profile': profile.toMap(),
        'email': email,
        'phoneNumber': phoneNumber,
        'zoneDetail': zoneDetail,
        'subCluster': subCluster.name,
        'isOnDuty': isOnDuty,
        'verificationStatus': verificationStatus.name,
        'completionRate': completionRate,
        'walletBalance': walletBalance,
        'bankAccount': bankAccount,
      };

  factory AdminCleanerAccount.fromMap(Map<String, dynamic> map) {
    return AdminCleanerAccount(
      profile: CleanerProfile.fromMap(
        Map<String, dynamic>.from(map['profile'] as Map? ?? {}),
      ),
      email: map['email']?.toString() ?? '',
      phoneNumber: map['phoneNumber']?.toString() ?? '',
      zoneDetail: map['zoneDetail']?.toString() ?? '',
      subCluster: DiyZone.values.firstWhere(
        (z) => z.name == map['subCluster'],
        orElse: () => DiyZone.sleman,
      ),
      isOnDuty: map['isOnDuty'] as bool? ?? false,
      verificationStatus: CleanerVerificationStatus.values.firstWhere(
        (v) => v.name == map['verificationStatus'],
        orElse: () => CleanerVerificationStatus.pending,
      ),
      completionRate: (map['completionRate'] as num?)?.toDouble() ?? 100.0,
      walletBalance: (map['walletBalance'] as num?)?.toInt() ?? 0,
      bankAccount: map['bankAccount']?.toString() ?? '',
    );
  }
}

class AdminOrderRecord {
  final ActiveBooking booking;
  final String customerName;
  final String customerPhone;
  final DiyZone zone;
  final bool isAssigned;
  final bool isCancelled;
  final AdminPaymentStatus paymentStatus;
  final String xenditRef;
  final WarrantyClaimStatus warrantyStatus;
  final bool inspectionPassed;
  final int photosCount;
  final String? discountCode;
  final String? notes;
  final List<AdminChatMessage> chatMessages;

  const AdminOrderRecord({
    required this.booking,
    required this.customerName,
    required this.customerPhone,
    required this.zone,
    this.isAssigned = true,
    this.isCancelled = false,
    this.paymentStatus = AdminPaymentStatus.paid,
    required this.xenditRef,
    this.warrantyStatus = WarrantyClaimStatus.none,
    this.inspectionPassed = false,
    this.photosCount = 0,
    this.discountCode,
    this.notes,
    this.chatMessages = const [],
  });

  AdminOrderRecord copyWith({
    ActiveBooking? booking,
    String? customerName,
    String? customerPhone,
    DiyZone? zone,
    bool? isAssigned,
    bool? isCancelled,
    AdminPaymentStatus? paymentStatus,
    String? xenditRef,
    WarrantyClaimStatus? warrantyStatus,
    bool? inspectionPassed,
    int? photosCount,
    String? discountCode,
    String? notes,
    List<AdminChatMessage>? chatMessages,
  }) {
    return AdminOrderRecord(
      booking: booking ?? this.booking,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      zone: zone ?? this.zone,
      isAssigned: isAssigned ?? this.isAssigned,
      isCancelled: isCancelled ?? this.isCancelled,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      xenditRef: xenditRef ?? this.xenditRef,
      warrantyStatus: warrantyStatus ?? this.warrantyStatus,
      inspectionPassed: inspectionPassed ?? this.inspectionPassed,
      photosCount: photosCount ?? this.photosCount,
      discountCode: discountCode ?? this.discountCode,
      notes: notes ?? this.notes,
      chatMessages: chatMessages ?? this.chatMessages,
    );
  }

  Map<String, dynamic> toMap() => {
        'booking': booking.toMap(),
        'customerName': customerName,
        'customerPhone': customerPhone,
        'zone': zone.name,
        'isAssigned': isAssigned,
        'isCancelled': isCancelled,
        'paymentStatus': paymentStatus.name,
        'xenditRef': xenditRef,
        'warrantyStatus': warrantyStatus.name,
        'inspectionPassed': inspectionPassed,
        'photosCount': photosCount,
        'discountCode': discountCode,
        'notes': notes,
        'chatMessages': chatMessages.map((m) => m.toMap()).toList(),
      };

  factory AdminOrderRecord.fromMap(Map<String, dynamic> map) {
    final rawChat = map['chatMessages'];
    final parsedChat = rawChat is List
        ? rawChat
            .whereType<Map>()
            .map((m) => AdminChatMessage.fromMap(Map<String, dynamic>.from(m)))
            .toList()
        : const <AdminChatMessage>[];
    return AdminOrderRecord(
      booking: ActiveBooking.fromMap(
        Map<String, dynamic>.from(map['booking'] as Map? ?? {}),
      ),
      customerName: map['customerName']?.toString() ?? 'Pelanggan',
      customerPhone: map['customerPhone']?.toString() ?? '',
      zone: DiyZone.values.firstWhere(
        (z) => z.name == map['zone'],
        orElse: () => DiyZone.sleman,
      ),
      isAssigned: map['isAssigned'] as bool? ?? false,
      isCancelled: map['isCancelled'] as bool? ?? false,
      paymentStatus: AdminPaymentStatus.values.firstWhere(
        (p) => p.name == map['paymentStatus'],
        orElse: () => AdminPaymentStatus.paid,
      ),
      xenditRef: map['xenditRef']?.toString() ?? '',
      warrantyStatus: WarrantyClaimStatus.values.firstWhere(
        (w) => w.name == map['warrantyStatus'],
        orElse: () => WarrantyClaimStatus.none,
      ),
      inspectionPassed: map['inspectionPassed'] as bool? ?? false,
      photosCount: (map['photosCount'] as num?)?.toInt() ?? 0,
      discountCode: map['discountCode']?.toString(),
      notes: map['notes']?.toString(),
      chatMessages: parsedChat,
    );
  }
}

class AdminServicePricing {
  final String id;
  final String title;
  final String category;
  final int basePrice;
  final String priceUnit;
  final double estimatedHours;
  final bool isActive;

  const AdminServicePricing({
    required this.id,
    required this.title,
    required this.category,
    required this.basePrice,
    required this.priceUnit,
    required this.estimatedHours,
    required this.isActive,
  });

  AdminServicePricing copyWith({int? basePrice, bool? isActive}) {
    return AdminServicePricing(
      id: id,
      title: title,
      category: category,
      basePrice: basePrice ?? this.basePrice,
      priceUnit: priceUnit,
      estimatedHours: estimatedHours,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'category': category,
        'basePrice': basePrice,
        'priceUnit': priceUnit,
        'estimatedHours': estimatedHours,
        'isActive': isActive,
      };

  factory AdminServicePricing.fromMap(Map<String, dynamic> map) {
    return AdminServicePricing(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      category: map['category']?.toString() ?? 'Umum',
      basePrice: (map['basePrice'] as num?)?.toInt() ?? 0,
      priceUnit: map['priceUnit']?.toString() ?? 'per paket',
      estimatedHours: (map['estimatedHours'] as num?)?.toDouble() ?? 1.5,
      isActive: map['isActive'] as bool? ?? true,
    );
  }
}

class AdminVoucher {
  final String id;
  final String code;
  final String title;
  final bool isPercentage;
  final int discountValue;
  final int minOrder;
  final int usageCount;
  final int usageLimit;
  final bool isActive;
  final String expiresAt;
  final String targetSegment;
  final String? targetCustomerEmail;

  const AdminVoucher({
    required this.id,
    required this.code,
    required this.title,
    required this.isPercentage,
    required this.discountValue,
    required this.minOrder,
    required this.usageCount,
    required this.usageLimit,
    required this.isActive,
    required this.expiresAt,
    required this.targetSegment,
    this.targetCustomerEmail,
  });

  bool get isPersonal => (targetCustomerEmail ?? '').trim().isNotEmpty;

  bool isEligibleForCustomer(String? customerEmail) {
    final target = (targetCustomerEmail ?? '').trim().toLowerCase();
    if (target.isEmpty) return true;
    return (customerEmail ?? '').trim().toLowerCase() == target;
  }

  AdminVoucher copyWith({
    bool? isActive,
    int? usageCount,
    String? targetCustomerEmail,
  }) {
    return AdminVoucher(
      id: id,
      code: code,
      title: title,
      isPercentage: isPercentage,
      discountValue: discountValue,
      minOrder: minOrder,
      usageCount: usageCount ?? this.usageCount,
      usageLimit: usageLimit,
      isActive: isActive ?? this.isActive,
      expiresAt: expiresAt,
      targetSegment: targetSegment,
      targetCustomerEmail: targetCustomerEmail ?? this.targetCustomerEmail,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'code': code,
        'title': title,
        'isPercentage': isPercentage,
        'discountValue': discountValue,
        'minOrder': minOrder,
        'usageCount': usageCount,
        'usageLimit': usageLimit,
        'isActive': isActive,
        'expiresAt': expiresAt,
        'targetSegment': targetSegment,
        if (targetCustomerEmail != null && targetCustomerEmail!.isNotEmpty)
          'targetCustomerEmail': targetCustomerEmail,
      };

  factory AdminVoucher.fromMap(Map<String, dynamic> map) {
    final rawTargetEmail = map['targetCustomerEmail']?.toString().trim().toLowerCase();
    return AdminVoucher(
      id: map['id']?.toString() ?? '',
      code: map['code']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      isPercentage: map['isPercentage'] as bool? ?? true,
      discountValue: (map['discountValue'] as num?)?.toInt() ?? 0,
      minOrder: (map['minOrder'] as num?)?.toInt() ?? 0,
      usageCount: (map['usageCount'] as num?)?.toInt() ?? 0,
      usageLimit: (map['usageLimit'] as num?)?.toInt() ?? 100,
      isActive: map['isActive'] as bool? ?? true,
      expiresAt: map['expiresAt']?.toString() ?? '2026-12-31',
      targetSegment: map['targetSegment']?.toString() ?? 'Semua Pengguna',
      targetCustomerEmail:
          (rawTargetEmail == null || rawTargetEmail.isEmpty) ? null : rawTargetEmail,
    );
  }
}

class AdminRewardItem {
  final String id;
  final String title;
  final String category;
  final int coinCost;
  final int redeemedCount;
  final bool isActive;

  const AdminRewardItem({
    required this.id,
    required this.title,
    required this.category,
    required this.coinCost,
    required this.redeemedCount,
    required this.isActive,
  });

  AdminRewardItem copyWith({bool? isActive}) {
    return AdminRewardItem(
      id: id,
      title: title,
      category: category,
      coinCost: coinCost,
      redeemedCount: redeemedCount,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'category': category,
        'coinCost': coinCost,
        'redeemedCount': redeemedCount,
        'isActive': isActive,
      };

  factory AdminRewardItem.fromMap(Map<String, dynamic> map) {
    return AdminRewardItem(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      category: map['category']?.toString() ?? 'Voucher Layanan',
      coinCost: (map['coinCost'] as num?)?.toInt() ?? 0,
      redeemedCount: (map['redeemedCount'] as num?)?.toInt() ?? 0,
      isActive: map['isActive'] as bool? ?? true,
    );
  }
}

class AdminAqiConfig {
  final bool isEnabled;
  final String zoneLabel;
  final int aqiScore;
  final int humidityPct;
  final String recommendedService;
  final String headline;

  const AdminAqiConfig({
    required this.isEnabled,
    required this.zoneLabel,
    required this.aqiScore,
    required this.humidityPct,
    required this.recommendedService,
    required this.headline,
  });

  AdminAqiConfig copyWith({
    bool? isEnabled,
    String? zoneLabel,
    int? aqiScore,
    int? humidityPct,
    String? recommendedService,
    String? headline,
  }) {
    return AdminAqiConfig(
      isEnabled: isEnabled ?? this.isEnabled,
      zoneLabel: zoneLabel ?? this.zoneLabel,
      aqiScore: aqiScore ?? this.aqiScore,
      humidityPct: humidityPct ?? this.humidityPct,
      recommendedService: recommendedService ?? this.recommendedService,
      headline: headline ?? this.headline,
    );
  }

  Map<String, dynamic> toMap() => {
        'isEnabled': isEnabled,
        'zoneLabel': zoneLabel,
        'aqiScore': aqiScore,
        'humidityPct': humidityPct,
        'recommendedService': recommendedService,
        'headline': headline,
      };

  factory AdminAqiConfig.fromMap(Map<String, dynamic> map) {
    return AdminAqiConfig(
      isEnabled: map['isEnabled'] as bool? ?? false,
      zoneLabel: map['zoneLabel']?.toString() ?? '',
      aqiScore: (map['aqiScore'] as num?)?.toInt() ?? 0,
      humidityPct: (map['humidityPct'] as num?)?.toInt() ?? 0,
      recommendedService: map['recommendedService']?.toString() ?? '',
      headline: map['headline']?.toString() ?? '',
    );
  }
}

enum PayoutStatus {
  pending('Menunggu Transfer'),
  approved('Sudah Ditransfer'),
  rejected('Ditolak');

  final String label;
  const PayoutStatus(this.label);
}

class AdminPayoutRequest {
  final String id;
  final String cleanerId;
  final String cleanerName;
  final int grossAmount;
  final int platformFeePct;
  final int netAmount;
  final String destination;
  final String requestedAt;
  final PayoutStatus status;

  const AdminPayoutRequest({
    required this.id,
    required this.cleanerId,
    required this.cleanerName,
    required this.grossAmount,
    required this.platformFeePct,
    required this.netAmount,
    required this.destination,
    required this.requestedAt,
    required this.status,
  });

  AdminPayoutRequest copyWith({PayoutStatus? status}) {
    return AdminPayoutRequest(
      id: id,
      cleanerId: cleanerId,
      cleanerName: cleanerName,
      grossAmount: grossAmount,
      platformFeePct: platformFeePct,
      netAmount: netAmount,
      destination: destination,
      requestedAt: requestedAt,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'cleanerId': cleanerId,
        'cleanerName': cleanerName,
        'grossAmount': grossAmount,
        'platformFeePct': platformFeePct,
        'netAmount': netAmount,
        'destination': destination,
        'requestedAt': requestedAt,
        'status': status.name,
      };

  factory AdminPayoutRequest.fromMap(Map<String, dynamic> map) {
    return AdminPayoutRequest(
      id: map['id']?.toString() ?? '',
      cleanerId: map['cleanerId']?.toString() ?? '',
      cleanerName: map['cleanerName']?.toString() ?? '',
      grossAmount: (map['grossAmount'] as num?)?.toInt() ?? 0,
      platformFeePct: (map['platformFeePct'] as num?)?.toInt() ?? 15,
      netAmount: (map['netAmount'] as num?)?.toInt() ?? 0,
      destination: map['destination']?.toString() ?? '',
      requestedAt: map['requestedAt']?.toString() ?? '',
      status: PayoutStatus.values.firstWhere(
        (s) => s.name == map['status'],
        orElse: () => PayoutStatus.pending,
      ),
    );
  }
}

enum KosBulkStatus {
  pending('Menunggu Alokasi'),
  scheduled('Terjadwal'),
  inProgress('Pengerjaan Massal'),
  completed('Selesai');

  final String label;
  const KosBulkStatus(this.label);
}

class KosBulkOrder {
  final String id;
  final String propertyName;
  final String ownerName;
  final String ownerPhone;
  final DiyZone zone;
  final int roomCount;
  final String turnoverDate;
  final int discountPct;
  final int netTotal;
  final int assignedCleaners;
  final KosBulkStatus status;

  const KosBulkOrder({
    required this.id,
    required this.propertyName,
    required this.ownerName,
    required this.ownerPhone,
    required this.zone,
    required this.roomCount,
    required this.turnoverDate,
    required this.discountPct,
    required this.netTotal,
    required this.assignedCleaners,
    required this.status,
  });

  KosBulkOrder copyWith({KosBulkStatus? status, int? assignedCleaners}) {
    return KosBulkOrder(
      id: id,
      propertyName: propertyName,
      ownerName: ownerName,
      ownerPhone: ownerPhone,
      zone: zone,
      roomCount: roomCount,
      turnoverDate: turnoverDate,
      discountPct: discountPct,
      netTotal: netTotal,
      assignedCleaners: assignedCleaners ?? this.assignedCleaners,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'propertyName': propertyName,
        'ownerName': ownerName,
        'ownerPhone': ownerPhone,
        'zone': zone.name,
        'roomCount': roomCount,
        'turnoverDate': turnoverDate,
        'discountPct': discountPct,
        'netTotal': netTotal,
        'assignedCleaners': assignedCleaners,
        'status': status.name,
      };

  factory KosBulkOrder.fromMap(Map<String, dynamic> map) {
    return KosBulkOrder(
      id: map['id']?.toString() ?? '',
      propertyName: map['propertyName']?.toString() ?? '',
      ownerName: map['ownerName']?.toString() ?? '',
      ownerPhone: map['ownerPhone']?.toString() ?? '',
      zone: DiyZone.values.firstWhere(
        (z) => z.name == map['zone'],
        orElse: () => DiyZone.sleman,
      ),
      roomCount: (map['roomCount'] as num?)?.toInt() ?? 0,
      turnoverDate: map['turnoverDate']?.toString() ?? '',
      discountPct: (map['discountPct'] as num?)?.toInt() ?? 0,
      netTotal: (map['netTotal'] as num?)?.toInt() ?? 0,
      assignedCleaners: (map['assignedCleaners'] as num?)?.toInt() ?? 0,
      status: KosBulkStatus.values.firstWhere(
        (s) => s.name == map['status'],
        orElse: () => KosBulkStatus.pending,
      ),
    );
  }
}

enum KosIncidentStatus {
  waiting('Menunggu Teknisi'),
  fixing('Dalam Perbaikan'),
  done('Selesai Diganti');

  final String label;
  const KosIncidentStatus(this.label);
}

class KosIncident {
  final String id;
  final String propertyName;
  final String room;
  final String issue;
  final String reportedBy;
  final String priority;
  final KosIncidentStatus status;
  final String reportedAt;
  final String? assignedTechnician;

  const KosIncident({
    required this.id,
    required this.propertyName,
    required this.room,
    required this.issue,
    required this.reportedBy,
    required this.priority,
    required this.status,
    required this.reportedAt,
    this.assignedTechnician,
  });

  KosIncident copyWith({KosIncidentStatus? status, String? assignedTechnician}) {
    return KosIncident(
      id: id,
      propertyName: propertyName,
      room: room,
      issue: issue,
      reportedBy: reportedBy,
      priority: priority,
      status: status ?? this.status,
      reportedAt: reportedAt,
      assignedTechnician: assignedTechnician ?? this.assignedTechnician,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'propertyName': propertyName,
        'room': room,
        'issue': issue,
        'reportedBy': reportedBy,
        'priority': priority,
        'status': status.name,
        'reportedAt': reportedAt,
        'assignedTechnician': assignedTechnician,
      };

  factory KosIncident.fromMap(Map<String, dynamic> map) {
    return KosIncident(
      id: map['id']?.toString() ?? '',
      propertyName: map['propertyName']?.toString() ?? '',
      room: map['room']?.toString() ?? '',
      issue: map['issue']?.toString() ?? '',
      reportedBy: map['reportedBy']?.toString() ?? '',
      priority: map['priority']?.toString() ?? 'Sedang',
      status: KosIncidentStatus.values.firstWhere(
        (s) => s.name == map['status'],
        orElse: () => KosIncidentStatus.waiting,
      ),
      reportedAt: map['reportedAt']?.toString() ?? '',
      assignedTechnician: map['assignedTechnician']?.toString(),
    );
  }
}

class CustomerDirectoryEntry {
  final String uid;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String segment;
  final String cityArea;
  final int totalOrders;
  final int totalSpent;
  final int joCoins;
  final int cleanStreakWeeks;
  final bool isActive;
  final String lastOrderAt;

  const CustomerDirectoryEntry({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.segment,
    required this.cityArea,
    required this.totalOrders,
    required this.totalSpent,
    required this.joCoins,
    required this.cleanStreakWeeks,
    required this.isActive,
    required this.lastOrderAt,
  });

  CustomerDirectoryEntry copyWith({
    bool? isActive,
    int? totalOrders,
    int? totalSpent,
    String? cityArea,
    String? lastOrderAt,
  }) {
    return CustomerDirectoryEntry(
      uid: uid,
      fullName: fullName,
      email: email,
      phoneNumber: phoneNumber,
      segment: segment,
      cityArea: cityArea ?? this.cityArea,
      totalOrders: totalOrders ?? this.totalOrders,
      totalSpent: totalSpent ?? this.totalSpent,
      joCoins: joCoins,
      cleanStreakWeeks: cleanStreakWeeks,
      isActive: isActive ?? this.isActive,
      lastOrderAt: lastOrderAt ?? this.lastOrderAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'fullName': fullName,
        'email': email,
        'phoneNumber': phoneNumber,
        'segment': segment,
        'cityArea': cityArea,
        'totalOrders': totalOrders,
        'totalSpent': totalSpent,
        'joCoins': joCoins,
        'cleanStreakWeeks': cleanStreakWeeks,
        'isActive': isActive,
        'lastOrderAt': lastOrderAt,
      };

  factory CustomerDirectoryEntry.fromMap(Map<String, dynamic> map) {
    return CustomerDirectoryEntry(
      uid: map['uid']?.toString() ?? '',
      fullName: map['fullName']?.toString() ?? 'Pelanggan',
      email: map['email']?.toString() ?? '',
      phoneNumber: map['phoneNumber']?.toString() ?? '',
      segment: map['segment']?.toString() ?? 'Pelanggan',
      cityArea: map['cityArea']?.toString() ?? '',
      totalOrders: (map['totalOrders'] as num?)?.toInt() ?? 0,
      totalSpent: (map['totalSpent'] as num?)?.toInt() ?? 0,
      joCoins: (map['joCoins'] as num?)?.toInt() ?? 0,
      cleanStreakWeeks: (map['cleanStreakWeeks'] as num?)?.toInt() ?? 0,
      isActive: map['isActive'] as bool? ?? true,
      lastOrderAt: map['lastOrderAt']?.toString() ?? '-',
    );
  }
}

enum TicketStatus {
  open('Perlu Respon'),
  replied('Dibalas'),
  resolved('Selesai');

  final String label;
  const TicketStatus(this.label);
}

class AdminChatMessage {
  final String sender; // 'customer' | 'cleaner' | 'admin'
  final String? senderName;
  final String text;
  final String time;

  const AdminChatMessage({
    required this.sender,
    this.senderName,
    required this.text,
    required this.time,
  });

  Map<String, dynamic> toMap() => {
        'sender': sender,
        if (senderName != null && senderName!.isNotEmpty) 'senderName': senderName,
        'text': text,
        'time': time,
      };

  factory AdminChatMessage.fromMap(Map<String, dynamic> map) {
    final rawName = map['senderName']?.toString().trim();
    return AdminChatMessage(
      sender: map['sender']?.toString() ?? 'customer',
      senderName: (rawName == null || rawName.isEmpty) ? null : rawName,
      text: map['text']?.toString() ?? '',
      time: map['time']?.toString() ?? '',
    );
  }
}

class AdminSupportTicket {
  final String id;
  final String customerName;
  final String customerEmail;
  final String? orderId;
  final String topic;
  final String lastMessage;
  final bool isUrgent;
  final TicketStatus status;
  final String updatedAt;
  final String? adminReply;
  final List<AdminChatMessage> messages;

  const AdminSupportTicket({
    required this.id,
    required this.customerName,
    this.customerEmail = '',
    this.orderId,
    required this.topic,
    required this.lastMessage,
    required this.isUrgent,
    required this.status,
    required this.updatedAt,
    this.adminReply,
    this.messages = const [],
  });

  AdminSupportTicket copyWith({
    TicketStatus? status,
    String? updatedAt,
    String? adminReply,
    bool clearAdminReply = false,
    String? lastMessage,
    List<AdminChatMessage>? messages,
  }) {
    return AdminSupportTicket(
      id: id,
      customerName: customerName,
      customerEmail: customerEmail,
      orderId: orderId,
      topic: topic,
      lastMessage: lastMessage ?? this.lastMessage,
      isUrgent: isUrgent,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
      adminReply: clearAdminReply ? null : (adminReply ?? this.adminReply),
      messages: messages ?? this.messages,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'customerName': customerName,
        'customerEmail': customerEmail,
        'orderId': orderId,
        'topic': topic,
        'lastMessage': lastMessage,
        'isUrgent': isUrgent,
        'status': status.name,
        'updatedAt': updatedAt,
        'adminReply': adminReply,
        'messages': messages.map((m) => m.toMap()).toList(),
      };

  factory AdminSupportTicket.fromMap(Map<String, dynamic> map) {
    final rawMsgs = map['messages'];
    final parsedMsgs = rawMsgs is List
        ? rawMsgs
            .whereType<Map>()
            .map((m) => AdminChatMessage.fromMap(Map<String, dynamic>.from(m)))
            .toList()
        : <AdminChatMessage>[];
    return AdminSupportTicket(
      id: map['id']?.toString() ?? '',
      customerName: map['customerName']?.toString() ?? 'Pelanggan',
      customerEmail: map['customerEmail']?.toString() ?? '',
      orderId: map['orderId']?.toString(),
      topic: map['topic']?.toString() ?? '',
      lastMessage: map['lastMessage']?.toString() ?? '',
      isUrgent: map['isUrgent'] as bool? ?? false,
      status: TicketStatus.values.firstWhere(
        (s) => s.name == map['status'],
        orElse: () => TicketStatus.open,
      ),
      updatedAt: map['updatedAt']?.toString() ?? '',
      adminReply: map['adminReply']?.toString(),
      messages: parsedMsgs,
    );
  }
}

enum AuditLevel {
  info('Operasional'),
  warning('Peringatan'),
  security('Keamanan & Dana');

  final String label;
  const AuditLevel(this.label);
}

class AdminAuditEntry {
  final String id;
  final String timestamp;
  final String adminName;
  final String action;
  final String targetId;
  final String details;
  final AuditLevel level;

  const AdminAuditEntry({
    required this.id,
    required this.timestamp,
    required this.adminName,
    required this.action,
    required this.targetId,
    required this.details,
    required this.level,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'timestamp': timestamp,
        'adminName': adminName,
        'action': action,
        'targetId': targetId,
        'details': details,
        'level': level.name,
      };

  factory AdminAuditEntry.fromMap(Map<String, dynamic> map) {
    return AdminAuditEntry(
      id: map['id']?.toString() ?? '',
      timestamp: map['timestamp']?.toString() ?? '',
      adminName: map['adminName']?.toString() ?? 'Admin',
      action: map['action']?.toString() ?? '',
      targetId: map['targetId']?.toString() ?? '',
      details: map['details']?.toString() ?? '',
      level: AuditLevel.values.firstWhere(
        (l) => l.name == map['level'],
        orElse: () => AuditLevel.info,
      ),
    );
  }
}
