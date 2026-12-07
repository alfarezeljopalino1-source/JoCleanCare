import 'package:flutter/material.dart';
import '../../../models/admin_models.dart';
import '../../../services/admin_repository.dart';
import 'admin_shared_widgets.dart';

class AdminCustomersView extends StatefulWidget {
  final AdminRepository repo;
  final String searchQuery;

  const AdminCustomersView({
    super.key,
    required this.repo,
    required this.searchQuery,
  });

  @override
  State<AdminCustomersView> createState() => _AdminCustomersViewState();
}

class _AdminCustomersViewState extends State<AdminCustomersView> {
  String _segmentFilter = 'all';
  final Map<String, TextEditingController> _replyCtrls = {};

  @override
  void dispose() {
    for (final c in _replyCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _ctrlFor(String id) {
    return _replyCtrls.putIfAbsent(id, () => TextEditingController());
  }

  @override
  Widget build(BuildContext context) {
    final customers = widget.repo.customers;
    final tickets = widget.repo.tickets;
    final q = widget.searchQuery.trim().toLowerCase();

    final filteredCust = customers.where((c) {
      if (_segmentFilter != 'all' && c.segment != _segmentFilter) return false;
      if (q.isEmpty) return true;
      return c.fullName.toLowerCase().contains(q) ||
          c.email.toLowerCase().contains(q) ||
          c.cityArea.toLowerCase().contains(q);
    }).toList();

    final filteredTickets = tickets
        .where(
          (t) =>
              q.isEmpty ||
              t.id.toLowerCase().contains(q) ||
              t.customerName.toLowerCase().contains(q) ||
              t.topic.toLowerCase().contains(q),
        )
        .toList();

    final totalSpent = customers.fold<int>(0, (s, c) => s + c.totalSpent);
    final openTickets =
        tickets.where((t) => t.status != TicketStatus.resolved).length;
    final isWide = MediaQuery.sizeOf(context).width >= 960;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminTelemetryStrip(
          items: [
            AdminMetricItem(
              label: 'Akun pelanggan terdata',
              value: '${customers.length}',
              detail:
                  '${customers.where((c) => c.segment == "Mahasiswa Kos").length} segmen mahasiswa kos',
              tone: AdminTone.pine,
              icon: Icons.people_outline_rounded,
            ),
            AdminMetricItem(
              label: 'Rata-rata belanja (LTV)',
              value: formatCompactRupiah(
                totalSpent / (customers.isEmpty ? 1 : customers.length),
              ),
              detail: 'Akumulasi nilai order per akun',
              icon: Icons.trending_up_rounded,
            ),
            AdminMetricItem(
              label: 'Total order pelanggan',
              value: '${customers.fold<int>(0, (s, c) => s + c.totalOrders)}',
              detail: 'Transaksi order tercatat di seluruh akun',
              icon: Icons.shopping_bag_outlined,
            ),
            AdminMetricItem(
              label: 'Tiket chat terbuka',
              value: '$openTickets',
              detail: openTickets > 0
                  ? 'Menunggu balasan atau penyelesaian admin'
                  : 'Semua tiket selesai',
              tone: openTickets > 0 ? AdminTone.amber : AdminTone.neutral,
              icon: Icons.forum_outlined,
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 7, child: _buildCustomersPanel(filteredCust)),
              const SizedBox(width: 14),
              Expanded(flex: 5, child: _buildTicketsPanel(filteredTickets)),
            ],
          )
        else ...[
          _buildCustomersPanel(filteredCust),
          const SizedBox(height: 14),
          _buildTicketsPanel(filteredTickets),
        ],
      ],
    );
  }

  Widget _buildCustomersPanel(List<CustomerDirectoryEntry> items) {
    return AdminSurfacePanel(
      title: 'Direktori akun pelanggan',
      subtitle: 'Sinkron dengan pendaftaran Customer & riwayat order',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: AdminPalette.canvas,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AdminPalette.line),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: _segmentFilter,
            isDense: true,
            style: const TextStyle(fontSize: 11.5, color: AdminPalette.ink),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('Semua segmen')),
              DropdownMenuItem(value: 'Pelanggan', child: Text('Pelanggan')),
              DropdownMenuItem(value: 'Mahasiswa Kos', child: Text('Mahasiswa Kos')),
              DropdownMenuItem(value: 'Rumah Tangga', child: Text('Rumah Tangga')),
              DropdownMenuItem(value: 'Juragan Kos B2B', child: Text('Juragan Kos B2B')),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _segmentFilter = v);
            },
          ),
        ),
      ),
      child: items.isEmpty
          ? const AdminEmptyState(
              icon: Icons.people_outline_rounded,
              title: 'Belum ada akun pelanggan terdaftar.',
              hint: 'Pelanggan yang mendaftar atau masuk lewat Portal Customer akan otomatis terdata di sini.',
            )
          : ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
        separatorBuilder: (_, __) =>
            const Divider(height: 1, color: AdminPalette.lineSubtle),
        itemBuilder: (context, idx) {
          final c = items[idx];
          final activePersonalCount = widget.repo.vouchers
              .where(
                (v) =>
                    v.isPersonal &&
                    v.isEligibleForCustomer(c.email) &&
                    v.isActive &&
                    v.usageCount < v.usageLimit,
              )
              .length;
          return LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 660;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: isWide
                    ? Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      c.fullName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (activePersonalCount > 0)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AdminPalette.pineSoft,
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(
                                            color: AdminPalette.pineBorder,
                                          ),
                                        ),
                                        child: Text(
                                          '$activePersonalCount kupon',
                                          style: const TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w700,
                                            color: AdminPalette.pine,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                Text(
                                  '${c.email} • ${c.cityArea}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AdminPalette.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${c.totalOrders} order',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AdminPalette.pine,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              Text(
                                c.segment,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AdminPalette.inkMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                formatRupiah(c.totalSpent),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              Text(
                                '${c.totalOrders} order',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AdminPalette.inkMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: () => _openGrantDiscountDialog(context, c),
                            icon: const Icon(
                              Icons.local_offer_outlined,
                              size: 13,
                              color: AdminPalette.pine,
                            ),
                            label: const Text(
                              'Beri Diskon',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AdminPalette.pine,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              minimumSize: Size.zero,
                              backgroundColor: AdminPalette.pineSoft,
                              side: const BorderSide(color: AdminPalette.pineBorder),
                            ),
                          ),
                          const SizedBox(width: 6),
                          OutlinedButton(
                            onPressed: () {
                              widget.repo.toggleCustomerStatus(c.uid);
                              showAdminFeedback(
                                context,
                                'Status akun ${c.fullName} diperbarui.',
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              minimumSize: Size.zero,
                              backgroundColor: c.isActive
                                  ? const Color(0xFFECFDF3)
                                  : const Color(0xFFFEF2F2),
                              side: BorderSide(
                                color: c.isActive
                                    ? const Color(0xFFBBF7D0)
                                    : const Color(0xFFFECACA),
                              ),
                            ),
                            child: Text(
                              c.isActive ? 'Aktif' : 'Dibatasi',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: c.isActive
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFFB91C1C),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  c.fullName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              OutlinedButton(
                                onPressed: () => _openGrantDiscountDialog(context, c),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  backgroundColor: AdminPalette.pineSoft,
                                  side: const BorderSide(color: AdminPalette.pineBorder),
                                ),
                                child: const Text(
                                  'Beri Diskon',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AdminPalette.pine,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              OutlinedButton(
                                onPressed: () {
                                  widget.repo.toggleCustomerStatus(c.uid);
                                  showAdminFeedback(
                                    context,
                                    'Status akun ${c.fullName} diperbarui.',
                                  );
                                },
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  backgroundColor: c.isActive
                                      ? const Color(0xFFECFDF3)
                                      : const Color(0xFFFEF2F2),
                                  side: BorderSide(
                                    color: c.isActive
                                        ? const Color(0xFFBBF7D0)
                                        : const Color(0xFFFECACA),
                                  ),
                                ),
                                child: Text(
                                  c.isActive ? 'Aktif' : 'Dibatasi',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: c.isActive
                                        ? const Color(0xFF15803D)
                                        : const Color(0xFFB91C1C),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            activePersonalCount > 0
                                ? '${c.segment} • ${c.cityArea} • $activePersonalCount kupon'
                                : '${c.segment} • ${c.cityArea}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AdminPalette.inkMuted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${c.totalOrders} order • ${c.segment}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AdminPalette.pine,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                formatRupiah(c.totalSpent),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildTicketsPanel(List<AdminSupportTicket> items) {
    return AdminSurfacePanel(
      title: 'Inbox bantuan & sengketa',
      subtitle: 'Terhubung ke notifikasi chat di aplikasi customer',
      child: items.isEmpty
          ? const AdminEmptyState(
              icon: Icons.mark_chat_read_outlined,
              title: 'Belum ada tiket chat atau sengketa terbuka.',
              hint: 'Pesan kendala atau pertanyaan pelanggan akan masuk ke inbox ini untuk ditindaklanjuti.',
            )
          : ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
        separatorBuilder: (_, __) =>
            const Divider(height: 1, color: AdminPalette.lineSubtle),
        itemBuilder: (context, idx) {
          final t = items[idx];
          final tone = t.status == TicketStatus.resolved
              ? AdminTone.emerald
              : t.status == TicketStatus.replied
                  ? AdminTone.sky
                  : AdminTone.rose;
          final ctrl = _ctrlFor(t.id);

          return Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.orderId != null ? '${t.id} (${t.orderId})' : t.id,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AdminPalette.pine,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: AdminStatusPill(label: t.status.label, tone: tone),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  t.topic,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                Text(
                  '${t.customerName} • ${t.updatedAt}',
                  style: const TextStyle(fontSize: 11, color: AdminPalette.inkMuted),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AdminPalette.canvas,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: AdminPalette.line),
                  ),
                  child: Text(
                    '"${t.lastMessage}"',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                if (t.adminReply != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AdminPalette.pineSoft,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AdminPalette.pineBorder),
                    ),
                    child: Text(
                      'Balasan admin: ${t.adminReply!}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AdminPalette.pine,
                      ),
                    ),
                  ),
                ],
                if (t.status != TicketStatus.resolved) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: ctrl,
                          decoration: const InputDecoration(
                            hintText: 'Tulis balasan cepat...',
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(),
                          ),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 6),
                      ElevatedButton(
                        onPressed: () {
                          final text = ctrl.text.trim();
                          if (text.isEmpty) return;
                          widget.repo.replySupportTicket(t.id, text, resolve: false);
                          ctrl.clear();
                          showAdminFeedback(context, 'Balasan dikirim ke ${t.id}.');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AdminPalette.pine,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          minimumSize: Size.zero,
                        ),
                        child: const Text('Kirim', style: TextStyle(fontSize: 11)),
                      ),
                      const SizedBox(width: 6),
                      OutlinedButton(
                        onPressed: () {
                          final text = ctrl.text.trim();
                          widget.repo.replySupportTicket(
                            t.id,
                            text.isEmpty
                                ? 'Kasus diselesaikan oleh tim admin.'
                                : text,
                            resolve: true,
                          );
                          ctrl.clear();
                          showAdminFeedback(context, 'Tiket ${t.id} diselesaikan.');
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          minimumSize: Size.zero,
                          side: const BorderSide(color: AdminPalette.line),
                        ),
                        child: const Text(
                          'Selesai',
                          style: TextStyle(fontSize: 11, color: AdminPalette.ink),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  void _openGrantDiscountDialog(
    BuildContext context,
    CustomerDirectoryEntry customer,
  ) {
    final firstWord = customer.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .first
        .replaceAll(RegExp(r'[^A-Za-z0-9]'), '')
        .toUpperCase();
    final suffix = (DateTime.now().millisecondsSinceEpoch % 900 + 100).toString();
    final shortTag = firstWord.isEmpty
        ? 'JOC'
        : firstWord.substring(0, firstWord.length > 5 ? 5 : firstWord.length);
    final codeCtrl = TextEditingController(text: 'VIP-$shortTag$suffix');
    final titleCtrl = TextEditingController(
      text: 'Diskon Khusus ${customer.fullName.split(' ').first}',
    );
    final valueCtrl = TextEditingController(text: '20');
    final minOrderCtrl = TextEditingController(text: '50000');
    final limitCtrl = TextEditingController(text: '1');
    final expiresCtrl = TextEditingController(text: '2026-12-31');
    bool isPercentage = true;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AdminPalette.surface,
          surfaceTintColor: Colors.transparent,
          title: const Text(
            'Beri Diskon Khusus Pelanggan',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AdminPalette.pineSoft,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AdminPalette.pineBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          customer.fullName,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AdminPalette.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${customer.email} • Kupon eksklusif hanya untuk akun ini',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AdminPalette.pine,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: codeCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Kode kupon personal',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Judul promo di aplikasi customer',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<bool>(
                    initialValue: isPercentage,
                    decoration: const InputDecoration(
                      labelText: 'Jenis potongan',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: true, child: Text('Persentase (%)')),
                      DropdownMenuItem(value: false, child: Text('Nominal tetap (Rp)')),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setDialogState(() {
                        isPercentage = v;
                        valueCtrl.text = v ? '20' : '25000';
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: valueCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: isPercentage ? 'Diskon (%)' : 'Potongan (Rp)',
                            isDense: true,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: minOrderCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Min. order (Rp)',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: limitCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Batas pakai (kali)',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: expiresCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Berlaku s/d',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                final cleanCode =
                    codeCtrl.text.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
                final parsedVal = int.tryParse(valueCtrl.text.trim()) ?? 0;
                if (cleanCode.isEmpty || parsedVal <= 0) return;
                final safeVal = isPercentage ? parsedVal.clamp(1, 90) : parsedVal;
                final minOrder =
                    (int.tryParse(minOrderCtrl.text.trim()) ?? 0).clamp(0, 10000000);
                final limit = (int.tryParse(limitCtrl.text.trim()) ?? 1).clamp(1, 100);
                final voucher = widget.repo.grantCustomerDiscount(
                  customer: customer,
                  code: cleanCode,
                  title: titleCtrl.text,
                  isPercentage: isPercentage,
                  discountValue: safeVal,
                  minOrder: minOrder,
                  usageLimit: limit,
                  expiresAt: expiresCtrl.text.trim().isEmpty
                      ? '2026-12-31'
                      : expiresCtrl.text.trim(),
                );
                Navigator.of(ctx).pop();
                showAdminFeedback(
                  context,
                  'Kupon ${voucher.code} dikirim ke ${customer.fullName}.',
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminPalette.pine,
                foregroundColor: Colors.white,
              ),
              child: const Text('Kirim Diskon'),
            ),
          ],
        ),
      ),
    ).then((_) {
      codeCtrl.dispose();
      titleCtrl.dispose();
      valueCtrl.dispose();
      minOrderCtrl.dispose();
      limitCtrl.dispose();
      expiresCtrl.dispose();
    });
  }
}
