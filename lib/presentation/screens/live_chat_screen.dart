import 'package:flutter/material.dart';
import '../../models/admin_models.dart';
import '../../services/admin_repository.dart';
import '../../services/auth_service.dart';

class LiveChatScreen extends StatefulWidget {
  final String interlocutorName;
  final String orderId;
  final String? customerEmail;
  final String? customerName;
  final bool isCleanerSender;
  final String? cleanerName;

  const LiveChatScreen({
    super.key,
    required this.interlocutorName,
    required this.orderId,
    this.customerEmail,
    this.customerName,
    this.isCleanerSender = false,
    this.cleanerName,
  });

  @override
  State<LiveChatScreen> createState() => _LiveChatScreenState();
}

class _LiveChatScreenState extends State<LiveChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AdminRepository _repo = AdminRepository();

  bool get _isCsSupport => widget.orderId == 'CS-SUPPORT-24H';

  String get _effectiveEmail =>
      widget.customerEmail ?? AuthService().currentUserEmail ?? '';

  String get _effectiveCustomerName {
    if ((widget.customerName ?? '').trim().isNotEmpty) {
      return widget.customerName!.trim();
    }
    final rec = _repo.orders
        .where((o) => o.booking.orderId == widget.orderId)
        .firstOrNull;
    if (rec != null && rec.customerName.trim().isNotEmpty) {
      return rec.customerName.trim();
    }
    return AuthService().currentUser?.displayName ?? 'Pelanggan JoClean';
  }

  List<String> get _quickTemplates {
    if (_isCsSupport) {
      return const [
        'Mohon info penugasan mitra pesanan saya',
        'Saya ingin menjadwalkan ulang waktu kunjungan',
        'Ada kendala promo/voucher saat checkout',
        'Butuh bantuan pengajuan garansi 24 jam',
      ];
    }
    if (widget.isCleanerSender) {
      return const [
        'Halo kak, saya sedang bersiap berangkat ke lokasi',
        'Saya sudah tiba di depan lokasi ya kak',
        'Mohon info patokan rumah atau nomor kamar kosnya',
        'Pembersihan selesai, silakan dicek hasilnya ya kak',
      ];
    }
    return const [
      'Saya sudah di lokasi, silakan langsung masuk ya',
      'Gerbang tidak dikunci, kamar ada di lantai 2',
      'Sudah sampai mana ya Mas/Mba?',
      'Tolong bawa cairan pembersih kerak ekstra ya',
    ];
  }

  void _sendMessage(String text) {
    final clean = text.trim();
    if (clean.isEmpty) return;

    if (_isCsSupport) {
      _repo.createOrAppendSupportTicket(
        customerEmail: _effectiveEmail,
        customerName: _effectiveCustomerName,
        topic: 'Pesan Bantuan & CS Pelanggan',
        message: clean,
      );
    } else {
      final senderRole = widget.isCleanerSender ? 'cleaner' : 'customer';
      final senderDisplay = widget.isCleanerSender
          ? (widget.cleanerName?.trim().isNotEmpty == true
              ? widget.cleanerName!.trim()
              : widget.interlocutorName)
          : _effectiveCustomerName;
      _repo.sendOrderChatMessage(
        orderId: widget.orderId,
        sender: senderRole,
        senderName: senderDisplay,
        text: clean,
      );
    }

    _messageController.clear();
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted && _scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final orderRecord = _isCsSupport
            ? null
            : _repo.orders
                .where((o) => o.booking.orderId == widget.orderId)
                .firstOrNull;
        final hasLivePartner = orderRecord != null &&
            orderRecord.isAssigned &&
            orderRecord.booking.cleaner.id != 'cleaner_default';
        final headerTitle = _isCsSupport
            ? widget.interlocutorName
            : widget.isCleanerSender
                ? (orderRecord?.customerName ?? widget.interlocutorName)
                : (hasLivePartner
                    ? orderRecord.booking.cleaner.name
                    : 'Menunggu Mitra Kebersihan');
        final headerInitials = headerTitle
            .trim()
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .take(2)
            .map((w) => w[0].toUpperCase())
            .join();
        final headerSubtitle = _isCsSupport
            ? 'Tim Layanan Pelanggan'
            : widget.isCleanerSender
                ? 'Pelanggan • Order ${widget.orderId}'
                : (hasLivePartner
                    ? '${orderRecord.booking.status.label} • Mitra Terverifikasi'
                    : 'Pesan akan langsung terbaca mitra begitu tugas diambil');

        final List<AdminChatMessage> thread;
        if (_isCsSupport) {
          final relatedTickets = _repo.ticketsForCustomer(email: _effectiveEmail);
          final list = <AdminChatMessage>[];
          for (final t in relatedTickets.reversed) {
            if (t.messages.isNotEmpty) {
              list.addAll(t.messages);
            } else {
              list.add(
                AdminChatMessage(
                  sender: 'customer',
                  text: t.lastMessage,
                  time: t.updatedAt,
                ),
              );
              if ((t.adminReply ?? '').isNotEmpty) {
                list.add(
                  AdminChatMessage(
                    sender: 'admin',
                    text: t.adminReply!,
                    time: t.updatedAt,
                  ),
                );
              }
            }
          }
          thread = list;
        } else {
          thread = _repo.orderChatMessages(widget.orderId);
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0.5,
            titleSpacing: 0,
            title: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: const Color(0xFF0F766E),
                  child: Text(
                    headerInitials.isEmpty ? 'JC' : headerInitials,
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        headerTitle,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Row(
                        children: [
                          Icon(
                            Icons.circle,
                            color: hasLivePartner || _isCsSupport || widget.isCleanerSender
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFD97706),
                            size: 8,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              headerSubtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                color: hasLivePartner || _isCsSupport || widget.isCleanerSender
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFFB45309),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.info_outline_rounded, color: Color(0xFF64748B)),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Pesanan #${widget.orderId}')),
                  );
                },
              ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  // Info Banner ID Pesanan & Status
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 16),
                    color: const Color(0xFFF1F5F9),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.shield_outlined, size: 14, color: Color(0xFF0F766E)),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _isCsSupport
                                ? 'Terhubung ke Pusat Bantuan Admin • ${widget.orderId}'
                                : '${orderRecord?.booking.serviceTitle ?? "Order ${widget.orderId}"} • ${orderRecord?.booking.status.label ?? "Aktif"}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Chat Messages List
                  Expanded(
                    child: thread.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFE6F4F1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      _isCsSupport
                                          ? Icons.support_agent_rounded
                                          : Icons.chat_bubble_outline_rounded,
                                      size: 32,
                                      color: const Color(0xFF0F766E),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    _isCsSupport
                                        ? 'Mulai Percakapan dengan Admin CS'
                                        : widget.isCleanerSender
                                            ? 'Chat Langsung dengan Pelanggan'
                                            : 'Chat Langsung dengan Mitra',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _isCsSupport
                                        ? 'Pesan yang Anda kirim masuk ke inbox Admin untuk dibalas secara real-time.'
                                        : widget.isCleanerSender
                                            ? 'Kabar keberangkatan atau konfirmasi lokasi langsung masuk ke aplikasi pelanggan.'
                                            : 'Tanyakan lokasi mitra atau beri patokan alamat agar kedatangan lebih lancar.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            itemCount: thread.length,
                            itemBuilder: (context, index) {
                              final msg = thread[index];
                              final bool isMe = widget.isCleanerSender
                                  ? msg.sender == 'cleaner'
                                  : msg.sender == 'customer';
                              final senderTag = msg.senderName?.isNotEmpty == true
                                  ? msg.senderName!
                                  : (msg.sender == 'cleaner'
                                      ? 'Mitra'
                                      : msg.sender == 'admin'
                                          ? 'Admin'
                                          : 'Pelanggan');
                              final avatarInitials = senderTag
                                  .split(RegExp(r'\s+'))
                                  .where((w) => w.isNotEmpty)
                                  .take(2)
                                  .map((w) => w[0].toUpperCase())
                                  .join();

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Row(
                                  mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (!isMe)
                                      Container(
                                        margin: const EdgeInsets.only(right: 8),
                                        child: CircleAvatar(
                                          radius: 14,
                                          backgroundColor: msg.sender == 'admin'
                                              ? const Color(0xFF1E293B)
                                              : const Color(0xFF0F766E),
                                          child: Text(
                                            avatarInitials.isEmpty ? 'JC' : avatarInitials,
                                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                                          ),
                                        ),
                                      ),
                                    Flexible(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                        decoration: BoxDecoration(
                                          color: isMe ? const Color(0xFF0F766E) : Colors.white,
                                          borderRadius: BorderRadius.only(
                                            topLeft: const Radius.circular(14),
                                            topRight: const Radius.circular(14),
                                            bottomLeft: Radius.circular(isMe ? 14 : 2),
                                            bottomRight: Radius.circular(isMe ? 2 : 14),
                                          ),
                                          border: isMe ? null : Border.all(color: const Color(0xFFE2E8F0)),
                                          boxShadow: const [
                                            BoxShadow(
                                              color: Color(0x06000000),
                                              blurRadius: 4,
                                              offset: Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                          children: [
                                            if (!isMe)
                                              Padding(
                                                padding: const EdgeInsets.only(bottom: 3),
                                                child: Text(
                                                  senderTag,
                                                  style: const TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: Color(0xFF0F766E),
                                                  ),
                                                ),
                                              ),
                                            Text(
                                              msg.text,
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: isMe ? Colors.white : const Color(0xFF0F172A),
                                                height: 1.35,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              msg.time,
                                              style: TextStyle(
                                                fontSize: 9,
                                                color: isMe ? Colors.white70 : const Color(0xFF94A3B8),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),

                  // Quick Reply Chips
                  Container(
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _quickTemplates.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        return ActionChip(
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          label: Text(
                            _quickTemplates[i],
                            style: const TextStyle(fontSize: 11, color: Color(0xFF475569), fontWeight: FontWeight.w600),
                          ),
                          onPressed: () => _sendMessage(_quickTemplates[i]),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Input Bar
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: TextField(
                              controller: _messageController,
                              onSubmitted: _sendMessage,
                              style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A)),
                              decoration: InputDecoration(
                                hintText: _isCsSupport
                                    ? 'Tulis pesan ke Admin & CS...'
                                    : widget.isCleanerSender
                                        ? 'Ketik balasan ke pelanggan...'
                                        : 'Ketik pesan untuk mitra...',
                                hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => _sendMessage(_messageController.text),
                          borderRadius: BorderRadius.circular(24),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: const BoxDecoration(
                              color: Color(0xFF0F766E),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
