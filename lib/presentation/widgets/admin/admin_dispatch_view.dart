import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../models/admin_models.dart';
import '../../../models/customer_models.dart';
import '../../../services/admin_repository.dart';
import 'admin_shared_widgets.dart';

class AdminDispatchView extends StatefulWidget {
  final AdminRepository repo;
  final String searchQuery;

  const AdminDispatchView({
    super.key,
    required this.repo,
    required this.searchQuery,
  });

  @override
  State<AdminDispatchView> createState() => _AdminDispatchViewState();
}

class _AdminDispatchViewState extends State<AdminDispatchView> {
  String _statusFilter = 'all';
  DiyZone? _zoneFilter;

  AdminTone _statusTone(AdminOrderRecord rec) {
    if (rec.isCancelled) return AdminTone.rose;
    switch (rec.booking.status) {
      case BookingStatus.confirmed:
        return AdminTone.amber;
      case BookingStatus.onTheWay:
        return AdminTone.sky;
      case BookingStatus.inProgress:
        return AdminTone.pine;
      case BookingStatus.completed:
        return AdminTone.emerald;
    }
  }

  String _statusLabel(AdminOrderRecord rec) {
    if (rec.isCancelled) return 'Dibatalkan';
    return rec.booking.status.label;
  }

  @override
  Widget build(BuildContext context) {
    final orders = widget.repo.orders;
    final verifiedCleaners = widget.repo.cleaners
        .where((c) => c.verificationStatus == CleanerVerificationStatus.verified)
        .toList();

    final q = widget.searchQuery.trim().toLowerCase();
    final filtered = orders.where((rec) {
      if (_statusFilter == 'warranty') {
        if (rec.warrantyStatus != WarrantyClaimStatus.claimed) return false;
      } else if (_statusFilter == 'cancelled') {
        if (!rec.isCancelled) return false;
      } else if (_statusFilter != 'all') {
        if (rec.isCancelled || rec.booking.status.name != _statusFilter) {
          return false;
        }
      }
      if (_zoneFilter != null && rec.zone != _zoneFilter) return false;
      if (q.isEmpty) return true;
      return rec.booking.orderId.toLowerCase().includes(q) ||
          rec.customerName.toLowerCase().includes(q) ||
          rec.booking.address.toLowerCase().includes(q) ||
          rec.booking.serviceTitle.toLowerCase().includes(q) ||
          rec.booking.cleaner.name.toLowerCase().includes(q);
    }).toList();

    final activeOrders = orders
        .where((o) => !o.isCancelled && o.booking.status != BookingStatus.completed)
        .toList();
    final unassignedCount = activeOrders.where((o) => !o.isAssigned).length;
    final warrantyCount = orders
        .where((o) => o.warrantyStatus == WarrantyClaimStatus.claimed)
        .length;
    final gmv = orders
        .where((o) => !o.isCancelled)
        .fold<int>(0, (sum, o) => sum + o.booking.totalPrice);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminTelemetryStrip(
          items: [
            AdminMetricItem(
              label: 'Order aktif di lapangan',
              value: '${activeOrders.length}',
              detail:
                  '${activeOrders.where((o) => o.booking.status == BookingStatus.inProgress).length} sedang dibersihkan sekarang',
              tone: AdminTone.pine,
              icon: Icons.sensors_rounded,
            ),
            AdminMetricItem(
              label: 'Belum dapat mitra',
              value: '$unassignedCount',
              detail: unassignedCount > 0
                  ? 'Perlu penugasan mitra segera'
                  : 'Seluruh order aktif sudah bertuan',
              tone: unassignedCount > 0 ? AdminTone.amber : AdminTone.neutral,
              icon: Icons.assignment_ind_outlined,
            ),
            AdminMetricItem(
              label: 'Klaim garansi 24 jam',
              value: '$warrantyCount',
              detail: warrantyCount > 0
                  ? 'Perlu penjadwalan re-clean atau refund'
                  : 'Tidak ada klaim terbuka',
              tone: warrantyCount > 0 ? AdminTone.rose : AdminTone.neutral,
              icon: Icons.verified_outlined,
            ),
            AdminMetricItem(
              label: 'Total nilai transaksi',
              value: formatCompactRupiah(gmv),
              detail:
                  '${orders.where((o) => o.paymentStatus == AdminPaymentStatus.paid).length} dari ${orders.length} order berstatus lunas',
              tone: AdminTone.emerald,
              icon: Icons.payments_outlined,
            ),
          ],
        ),
        const SizedBox(height: 16),

        AdminToolbarPanel(
          filters: [
            AdminFilterChipButton(
              label: 'Semua (${orders.length})',
              isSelected: _statusFilter == 'all',
              onTap: () => setState(() => _statusFilter = 'all'),
            ),
            AdminFilterChipButton(
              label: 'Menunggu',
              isSelected: _statusFilter == 'confirmed',
              onTap: () => setState(() => _statusFilter = 'confirmed'),
            ),
            AdminFilterChipButton(
              label: 'OTW',
              isSelected: _statusFilter == 'onTheWay',
              onTap: () => setState(() => _statusFilter = 'onTheWay'),
            ),
            AdminFilterChipButton(
              label: 'Berjalan',
              isSelected: _statusFilter == 'inProgress',
              onTap: () => setState(() => _statusFilter = 'inProgress'),
            ),
            AdminFilterChipButton(
              label: 'Selesai',
              isSelected: _statusFilter == 'completed',
              onTap: () => setState(() => _statusFilter = 'completed'),
            ),
            AdminFilterChipButton(
              label: 'Garansi ($warrantyCount)',
              isSelected: _statusFilter == 'warranty',
              onTap: () => setState(() => _statusFilter = 'warranty'),
            ),
          ],
          actions: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: AdminPalette.canvas,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AdminPalette.line),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<DiyZone?>(
                  value: _zoneFilter,
                  isDense: true,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AdminPalette.ink,
                  ),
                  items: [
                    const DropdownMenuItem<DiyZone?>(
                      value: null,
                      child: Text('Semua wilayah DIY'),
                    ),
                    ...DiyZone.values.map(
                      (z) => DropdownMenuItem<DiyZone?>(
                        value: z,
                        child: Text(z.label),
                      ),
                    ),
                  ],
                  onChanged: (val) => setState(() => _zoneFilter = val),
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => _openCreateOrderDialog(context, verifiedCleaners),
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminPalette.pine,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(7),
                ),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              icon: const Icon(Icons.add, size: 15),
              label: const Text('Buat order instan'),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Ledger
        AdminSurfacePanel(
          title: 'Daftar order operasional (${filtered.length})',
          subtitle: 'Ketuk baris order untuk membuka panel inspeksi, status, dan garansi',
          child: filtered.isEmpty
              ? const AdminEmptyState(
                  icon: Icons.sensors_off_outlined,
                  title: 'Tidak ada order yang cocok dengan filter saat ini.',
                  hint: 'Pesanan dari Portal Customer atau tombol "Buat order instan" akan muncul secara real-time di sini.',
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: AdminPalette.lineSubtle),
                  itemBuilder: (context, index) {
                    final rec = filtered[index];
                    return _buildOrderRow(context, rec, verifiedCleaners);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildOrderRow(
    BuildContext context,
    AdminOrderRecord rec,
    List<AdminCleanerAccount> verifiedCleaners,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;

        return InkWell(
          onTap: () => _openOrderInspector(context, rec.booking.orderId),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rec.booking.orderId,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AdminPalette.pine,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              rec.booking.scheduleTime,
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
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rec.customerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AdminPalette.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${rec.zone.label} • ${rec.booking.address}',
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
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rec.booking.serviceTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AdminPalette.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              rec.booking.propertyLabel,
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
                      Expanded(
                        flex: 2,
                        child: rec.isAssigned
                            ? Row(
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: AdminPalette.pineSoft,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: AdminPalette.pineBorder),
                                    ),
                                    child: Text(
                                      rec.booking.cleaner.avatarInitials,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: AdminPalette.pine,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      rec.booking.cleaner.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: AdminPalette.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF7EC),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: const Color(0xFFFDE68A)),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: null,
                                    isDense: true,
                                    isExpanded: true,
                                    hint: const Text(
                                      'Tugaskan mitra...',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFB45309),
                                      ),
                                    ),
                                    items: verifiedCleaners
                                        .map(
                                          (c) => DropdownMenuItem(
                                            value: c.profile.id,
                                            child: Text(
                                              '${c.profile.name} (${c.subCluster.label})',
                                              style: const TextStyle(fontSize: 11),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (cId) {
                                      if (cId != null) {
                                        widget.repo.assignCleaner(rec.booking.orderId, cId);
                                        showAdminFeedback(
                                          context,
                                          'Mitra ditugaskan ke ${rec.booking.orderId}.',
                                        );
                                      }
                                    },
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              formatRupiah(rec.booking.totalPrice),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                fontFeatures: [FontFeature.tabularFigures()],
                                color: AdminPalette.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${rec.booking.paymentMethod ?? 'QRIS'} • ${rec.paymentStatus.label}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: AdminPalette.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AdminStatusPill(
                              label: _statusLabel(rec),
                              tone: _statusTone(rec),
                            ),
                            if (rec.warrantyStatus == WarrantyClaimStatus.claimed) ...[
                              const SizedBox(height: 4),
                              const AdminStatusPill(
                                label: 'Klaim garansi',
                                tone: AdminTone.rose,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () => _openOrderInspector(context, rec.booking.orderId),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          side: const BorderSide(color: AdminPalette.line),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        child: const Text(
                          'Periksa',
                          style: TextStyle(fontSize: 11, color: AdminPalette.ink),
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
                              rec.booking.orderId,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AdminPalette.pine,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: AdminStatusPill(
                              label: _statusLabel(rec),
                              tone: _statusTone(rec),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${rec.customerName} — ${rec.booking.serviceTitle}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AdminPalette.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${rec.zone.label} • ${rec.booking.address}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AdminPalette.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              rec.isAssigned
                                  ? 'Mitra: ${rec.booking.cleaner.name}'
                                  : 'Belum ada mitra',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: rec.isAssigned
                                    ? AdminPalette.ink
                                    : const Color(0xFFB45309),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formatRupiah(rec.booking.totalPrice),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                              color: AdminPalette.ink,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  void _openOrderInspector(BuildContext context, String orderId) {
    final initial =
        widget.repo.orders.where((o) => o.booking.orderId == orderId).firstOrNull;
    if (initial == null) return;

    showAdminInspectorSheet(
      context: context,
      title: 'Order $orderId',
      subtitle: 'Wilayah ${initial.zone.label} • ${initial.booking.scheduleTime}',
      badge: AdminStatusPill(
        label: _statusLabel(initial),
        tone: _statusTone(initial),
      ),
      bodyBuilder: (ctx) {
        return ListenableBuilder(
          listenable: widget.repo,
          builder: (context, _) {
            final rec = widget.repo.orders
                .where((o) => o.booking.orderId == orderId)
                .firstOrNull;
            if (rec == null) return const SizedBox.shrink();

            final verified = widget.repo.cleaners
                .where((c) => c.verificationStatus == CleanerVerificationStatus.verified)
                .toList();
            final commission =
                (rec.booking.totalPrice * AdminRepository.platformFeeRate).round();
            final cleanerShare = rec.booking.totalPrice - commission;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Transisi status pembersihan (sinkron ke layar tracking user)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AdminPalette.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: BookingStatus.values.map((st) {
                    final active = !rec.isCancelled && rec.booking.status == st;
                    return InkWell(
                      onTap: () {
                        widget.repo.updateOrderStatus(orderId, st);
                        showAdminFeedback(
                          ctx,
                          'Status $orderId diubah ke ${st.label}.',
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: active ? AdminPalette.pineSoft : AdminPalette.canvas,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: active ? AdminPalette.pine : AdminPalette.line,
                          ),
                        ),
                        child: Text(
                          st.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: active ? AdminPalette.pine : AdminPalette.inkMuted,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                if (rec.warrantyStatus != WarrantyClaimStatus.none) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rec.warrantyStatus == WarrantyClaimStatus.claimed
                              ? 'Klaim garansi kepuasan 24 jam aktif'
                              : 'Status garansi: ${rec.warrantyStatus.label}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB91C1C),
                          ),
                        ),
                        if (rec.notes != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            rec.notes!,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF7F1D1D),
                            ),
                          ),
                        ],
                        if (rec.warrantyStatus == WarrantyClaimStatus.claimed) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ElevatedButton(
                                onPressed: () {
                                  widget.repo.resolveWarranty(
                                    orderId,
                                    WarrantyClaimStatus.reclean,
                                  );
                                  showAdminFeedback(
                                    ctx,
                                    'Re-clean gratis dijadwalkan untuk $orderId.',
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AdminPalette.pine,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  textStyle: const TextStyle(fontSize: 11),
                                ),
                                child: const Text('Jadwalkan re-clean gratis'),
                              ),
                              OutlinedButton(
                                onPressed: () {
                                  widget.repo.resolveWarranty(
                                    orderId,
                                    WarrantyClaimStatus.refunded,
                                  );
                                  showAdminFeedback(
                                    ctx,
                                    'Refund penuh diproses untuk $orderId.',
                                    isWarning: true,
                                  );
                                },
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Color(0xFFFECACA)),
                                  foregroundColor: const Color(0xFFB91C1C),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  textStyle: const TextStyle(fontSize: 11),
                                ),
                                child: const Text('Proses refund penuh'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                const Divider(height: 1, color: AdminPalette.line),
                const SizedBox(height: 14),

                const Text(
                  'Penugasan mitra terverifikasi',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AdminPalette.ink,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: verified
                          .any((c) => c.profile.id == rec.booking.cleaner.id)
                      ? rec.booking.cleaner.id
                      : null,
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: AdminPalette.canvas,
                  ),
                  style: const TextStyle(fontSize: 12, color: AdminPalette.ink),
                  items: verified
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.profile.id,
                          child: Text(
                            '${c.profile.name} (${c.profile.rating}★ • ${c.subCluster.label})',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (cId) {
                    if (cId != null) {
                      widget.repo.assignCleaner(orderId, cId);
                      showAdminFeedback(ctx, 'Mitra untuk $orderId diperbarui.');
                    }
                  },
                ),

                const SizedBox(height: 16),
                const Divider(height: 1, color: AdminPalette.line),
                const SizedBox(height: 14),

                const Text(
                  'Pemesan, lokasi & bukti inspeksi',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AdminPalette.ink,
                  ),
                ),
                const SizedBox(height: 8),
                _detailRow('Pemesan', rec.customerName),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'WhatsApp',
                      style: TextStyle(fontSize: 11.5, color: AdminPalette.inkMuted),
                    ),
                    InkWell(
                      onTap: () {
                        final digits = rec.customerPhone.replaceAll(RegExp(r'[^0-9]'), '');
                        launchUrl(
                          Uri.parse('https://wa.me/$digits'),
                          mode: LaunchMode.externalApplication,
                        );
                      },
                      child: Text(
                        rec.customerPhone,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AdminPalette.pine,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  rec.booking.address,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AdminPalette.ink,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AdminPalette.canvas,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AdminPalette.line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Inspeksi 8 poin',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              rec.inspectionPassed
                                  ? 'Lolos 100%'
                                  : 'Menunggu selesai',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AdminPalette.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AdminPalette.canvas,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AdminPalette.line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Foto before-after',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${rec.photosCount} berkas terunggah',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AdminPalette.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                const Divider(height: 1, color: AdminPalette.line),
                const SizedBox(height: 14),

                const Text(
                  'Rincian transaksi Xendit',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AdminPalette.ink,
                  ),
                ),
                const SizedBox(height: 8),
                _detailRow('Hak bersih mitra (85%)', formatRupiah(cleanerShare)),
                const SizedBox(height: 4),
                _detailRow('Komisi platform (15%)', formatRupiah(commission)),
                if (rec.discountCode != null) ...[
                  const SizedBox(height: 4),
                  _detailRow('Kode promo terpakai', rec.discountCode!),
                ],
                const SizedBox(height: 6),
                const Divider(height: 1, color: AdminPalette.line),
                const SizedBox(height: 6),
                _detailRow(
                  'Total ditagihkan',
                  formatRupiah(rec.booking.totalPrice),
                  bold: true,
                ),
                const SizedBox(height: 4),
                _detailRow(
                  '${rec.booking.paymentMethod ?? 'QRIS'} (${rec.xenditRef})',
                  rec.paymentStatus.label,
                ),

                if (rec.booking.userRating != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF3),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rating pelanggan: ${rec.booking.userRating!.toStringAsFixed(1)} / 5.0 ★',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF15803D),
                          ),
                        ),
                        if (rec.booking.userReview != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            '"${rec.booking.userReview!}"',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF14532D),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],

                if (!rec.isCancelled &&
                    rec.booking.status != BookingStatus.completed) ...[
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () {
                      widget.repo.cancelOrder(orderId);
                      Navigator.of(ctx).pop();
                      showAdminFeedback(
                        context,
                        'Order $orderId dibatalkan.',
                        isWarning: true,
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFFECACA)),
                      foregroundColor: const Color(0xFFB91C1C),
                    ),
                    child: const Text('Batalkan order'),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }

  Widget _detailRow(String left, String right, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            left,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              color: bold ? AdminPalette.ink : AdminPalette.inkMuted,
            ),
          ),
        ),
        Text(
          right,
          style: TextStyle(
            fontSize: bold ? 13 : 11.5,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: AdminPalette.ink,
          ),
        ),
      ],
    );
  }

  void _openCreateOrderDialog(
    BuildContext context,
    List<AdminCleanerAccount> verifiedCleaners,
  ) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final customServiceCtrl = TextEditingController();
    final customPriceCtrl = TextEditingController(text: '50000');
    final services = widget.repo.services;
    String selectedService = services.isNotEmpty ? services.first.title : '';
    int price = services.isNotEmpty ? services.first.basePrice : 50000;
    DiyZone selectedZone = DiyZone.sleman;
    String? cleanerId;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            backgroundColor: AdminPalette.surface,
            surfaceTintColor: Colors.transparent,
            title: const Text(
              'Buat order baru (WhatsApp / telepon)',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama pelanggan',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: phoneCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nomor WhatsApp',
                        hintText: '+62 812-xxxx-xxxx',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (services.isNotEmpty)
                      DropdownButtonFormField<String>(
                        initialValue: selectedService,
                        decoration: const InputDecoration(
                          labelText: 'Paket layanan',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        items: services
                            .map(
                              (s) => DropdownMenuItem(
                                value: s.title,
                                child: Text(s.title, style: const TextStyle(fontSize: 12)),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val == null) return;
                          final found = services.where((s) => s.title == val).firstOrNull;
                          setDialogState(() {
                            selectedService = val;
                            if (found != null) price = found.basePrice;
                          });
                        },
                      )
                    else ...[
                      TextField(
                        controller: customServiceCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama paket layanan',
                          hintText: 'Masukkan nama layanan',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: customPriceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Tarif transaksi (Rp)',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    DropdownButtonFormField<DiyZone>(
                      initialValue: selectedZone,
                      decoration: const InputDecoration(
                        labelText: 'Wilayah DIY',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: DiyZone.values
                          .map((z) => DropdownMenuItem(value: z, child: Text(z.label)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => selectedZone = val);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: addressCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Alamat lengkap',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String?>(
                      initialValue: cleanerId,
                      decoration: const InputDecoration(
                        labelText: 'Tugaskan mitra',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Tetapkan nanti'),
                        ),
                        ...verifiedCleaners.map(
                          (c) => DropdownMenuItem<String?>(
                            value: c.profile.id,
                            child: Text(c.profile.name),
                          ),
                        ),
                      ],
                      onChanged: (val) => setDialogState(() => cleanerId = val),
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
                onPressed: () async {
                  final effectiveTitle = services.isNotEmpty
                      ? selectedService
                      : customServiceCtrl.text.trim();
                  final effectivePrice = services.isNotEmpty
                      ? price
                      : (int.tryParse(customPriceCtrl.text.trim()) ?? 0);
                  if (nameCtrl.text.trim().isEmpty ||
                      addressCtrl.text.trim().isEmpty ||
                      effectiveTitle.isEmpty ||
                      effectivePrice <= 0) {
                    return;
                  }
                  final createdId = await widget.repo.createManualOrder(
                    customerName: nameCtrl.text.trim(),
                    customerPhone: phoneCtrl.text.trim(),
                    serviceTitle: effectiveTitle,
                    address: addressCtrl.text.trim(),
                    zone: selectedZone,
                    totalPrice: effectivePrice,
                    cleanerId: cleanerId,
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (context.mounted) {
                    showAdminFeedback(context, 'Order $createdId diterbitkan.');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminPalette.pine,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Terbitkan order'),
              ),
            ],
          );
        },
      ),
    );
  }
}

extension _StringContainsHelper on String {
  bool includes(String query) => contains(query);
}
