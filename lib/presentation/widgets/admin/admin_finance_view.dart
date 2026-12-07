import 'package:flutter/material.dart';
import '../../../models/admin_models.dart';
import '../../../services/admin_repository.dart';
import 'admin_shared_widgets.dart';

class AdminFinanceView extends StatefulWidget {
  final AdminRepository repo;
  final String searchQuery;

  const AdminFinanceView({
    super.key,
    required this.repo,
    required this.searchQuery,
  });

  @override
  State<AdminFinanceView> createState() => _AdminFinanceViewState();
}

class _AdminFinanceViewState extends State<AdminFinanceView> {
  AdminPaymentStatus? _payFilter;

  AdminTone _payTone(AdminPaymentStatus status) {
    switch (status) {
      case AdminPaymentStatus.paid:
        return AdminTone.emerald;
      case AdminPaymentStatus.pending:
        return AdminTone.amber;
      case AdminPaymentStatus.refunded:
        return AdminTone.rose;
    }
  }

  AdminTone _payoutTone(PayoutStatus status) {
    switch (status) {
      case PayoutStatus.pending:
        return AdminTone.amber;
      case PayoutStatus.approved:
        return AdminTone.emerald;
      case PayoutStatus.rejected:
        return AdminTone.rose;
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = widget.repo.orders;
    final payouts = widget.repo.payouts;
    final q = widget.searchQuery.trim().toLowerCase();

    final filteredOrders = orders.where((o) {
      if (_payFilter != null && o.paymentStatus != _payFilter) return false;
      if (q.isEmpty) return true;
      return o.booking.orderId.toLowerCase().contains(q) ||
          o.customerName.toLowerCase().contains(q) ||
          o.xenditRef.toLowerCase().contains(q) ||
          (o.booking.paymentMethod?.toLowerCase().contains(q) ?? false);
    }).toList();

    final settled = orders
        .where((o) => o.paymentStatus == AdminPaymentStatus.paid)
        .fold<int>(0, (s, o) => s + o.booking.totalPrice);
    final commission = (settled * AdminRepository.platformFeeRate).round();
    final pendingPayoutTotal = payouts
        .where((p) => p.status == PayoutStatus.pending)
        .fold<int>(0, (s, p) => s + p.netAmount);
    final refundedTotal = orders
        .where((o) => o.paymentStatus == AdminPaymentStatus.refunded)
        .fold<int>(0, (s, o) => s + o.booking.totalPrice);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminTelemetryStrip(
          items: [
            AdminMetricItem(
              label: 'Dana masuk Xendit (Settled)',
              value: formatCompactRupiah(settled),
              detail:
                  '${orders.where((o) => o.paymentStatus == AdminPaymentStatus.paid).length} transaksi terkonfirmasi',
              tone: AdminTone.pine,
              icon: Icons.account_balance_outlined,
            ),
            AdminMetricItem(
              label: 'Komisi bersih platform (15%)',
              value: formatCompactRupiah(commission),
              detail: 'Margin operasional JoCleanCare',
              tone: AdminTone.emerald,
              icon: Icons.savings_outlined,
            ),
            AdminMetricItem(
              label: 'Antrean pencairan mitra',
              value: formatCompactRupiah(pendingPayoutTotal),
              detail:
                  '${payouts.where((p) => p.status == PayoutStatus.pending).length} pengajuan menunggu transfer',
              tone: pendingPayoutTotal > 0 ? AdminTone.amber : AdminTone.neutral,
              icon: Icons.schedule_send_outlined,
            ),
            AdminMetricItem(
              label: 'Total dana refund',
              value: formatCompactRupiah(refundedTotal),
              detail: 'Pembatalan & klaim garansi layanan',
              tone: refundedTotal > 0 ? AdminTone.rose : AdminTone.neutral,
              icon: Icons.assignment_return_outlined,
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Payout Queue
        AdminSurfacePanel(
          title: 'Antrean pencairan dompet mitra (Withdraw)',
          subtitle: 'Sinkron dengan menu Tarik Saldo di Portal Pekerja (biaya transfer Rp 0)',
          child: payouts.isEmpty
              ? const AdminEmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Belum ada pengajuan pencairan saldo pekerja.',
                  hint: 'Pengajuan pencairan upah dari Portal Pekerja akan muncul di sini untuk disetujui Admin.',
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: payouts.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: AdminPalette.lineSubtle),
                  itemBuilder: (context, idx) => _buildPayoutRow(context, payouts[idx]),
                ),
        ),
        const SizedBox(height: 14),

        // Xendit Transactions Ledger
        AdminSurfacePanel(
          title: 'Buku besar transaksi pembayaran (Xendit & Tunai)',
          subtitle: 'QRIS Real-Time, GoPay E-Wallet, BCA Virtual Account, dan Mandiri Virtual Account',
          trailing: Wrap(
            spacing: 6,
            children: [
              AdminFilterChipButton(
                label: 'Semua',
                isSelected: _payFilter == null,
                onTap: () => setState(() => _payFilter = null),
              ),
              AdminFilterChipButton(
                label: 'Lunas',
                isSelected: _payFilter == AdminPaymentStatus.paid,
                onTap: () => setState(() => _payFilter = AdminPaymentStatus.paid),
              ),
              AdminFilterChipButton(
                label: 'Menunggu',
                isSelected: _payFilter == AdminPaymentStatus.pending,
                onTap: () => setState(() => _payFilter = AdminPaymentStatus.pending),
              ),
              AdminFilterChipButton(
                label: 'Refunded',
                isSelected: _payFilter == AdminPaymentStatus.refunded,
                onTap: () => setState(() => _payFilter = AdminPaymentStatus.refunded),
              ),
            ],
          ),
          child: filteredOrders.isEmpty
              ? const AdminEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'Belum ada transaksi pembayaran yang sesuai filter.',
                  hint: 'Riwayat pembayaran QRIS, Virtual Account, dan E-Wallet dari pesanan masuk akan tercatat otomatis.',
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredOrders.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: AdminPalette.lineSubtle),
                  itemBuilder: (context, idx) =>
                      _buildTransactionRow(context, filteredOrders[idx]),
                ),
        ),
      ],
    );
  }

  Widget _buildPayoutRow(BuildContext context, AdminPayoutRequest p) {
    final feeAmount = p.grossAmount - p.netAmount;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: isWide
              ? Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.id,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AdminPalette.pine,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text(
                            p.requestedAt,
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
                            p.cleanerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            p.destination,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontFeatures: [FontFeature.tabularFigures()],
                              color: AdminPalette.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: Text(
                        formatRupiah(p.grossAmount),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AdminPalette.inkMuted,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: Text(
                        '-${formatRupiah(feeAmount)}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFB45309),
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: Text(
                        formatRupiah(p.netAmount),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: AdminStatusPill(
                          label: p.status.label,
                          tone: _payoutTone(p.status),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 165,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: p.status == PayoutStatus.pending
                            ? Wrap(
                                spacing: 6,
                                children: [
                                  ElevatedButton(
                                    onPressed: () {
                                      widget.repo.decidePayout(p.id, PayoutStatus.approved);
                                      showAdminFeedback(
                                        context,
                                        'Transfer ${formatRupiah(p.netAmount)} ke ${p.cleanerName} disetujui.',
                                      );
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AdminPalette.pine,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      minimumSize: Size.zero,
                                    ),
                                    child: const Text(
                                      'Setujui',
                                      style: TextStyle(fontSize: 11),
                                    ),
                                  ),
                                  OutlinedButton(
                                    onPressed: () {
                                      widget.repo.decidePayout(p.id, PayoutStatus.rejected);
                                      showAdminFeedback(
                                        context,
                                        'Pencairan ${p.id} ditolak.',
                                        isWarning: true,
                                      );
                                    },
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 6,
                                      ),
                                      minimumSize: Size.zero,
                                      side: const BorderSide(color: Color(0xFFFECACA)),
                                      foregroundColor: const Color(0xFFB91C1C),
                                    ),
                                    child: const Text('Tolak', style: TextStyle(fontSize: 11)),
                                  ),
                                ],
                              )
                            : const Text(
                                'Selesai diproses',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AdminPalette.inkMuted,
                                ),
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
                            '${p.id} • ${p.cleanerName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: AdminStatusPill(
                            label: p.status.label,
                            tone: _payoutTone(p.status),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${p.destination} • Bersih ${formatRupiah(p.netAmount)}',
                      style: const TextStyle(fontSize: 11.5, color: AdminPalette.inkMuted),
                    ),
                    if (p.status == PayoutStatus.pending) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ElevatedButton(
                            onPressed: () {
                              widget.repo.decidePayout(p.id, PayoutStatus.approved);
                              showAdminFeedback(
                                context,
                                'Transfer ${formatRupiah(p.netAmount)} disetujui.',
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AdminPalette.pine,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              minimumSize: Size.zero,
                            ),
                            child: const Text('Setujui transfer', style: TextStyle(fontSize: 11)),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () {
                              widget.repo.decidePayout(p.id, PayoutStatus.rejected);
                              showAdminFeedback(
                                context,
                                'Pencairan ${p.id} ditolak.',
                                isWarning: true,
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              minimumSize: Size.zero,
                              foregroundColor: const Color(0xFFB91C1C),
                            ),
                            child: const Text('Tolak', style: TextStyle(fontSize: 11)),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
        );
      },
    );
  }

  Widget _buildTransactionRow(BuildContext context, AdminOrderRecord o) {
    final commission =
        o.paymentStatus == AdminPaymentStatus.refunded
            ? 0
            : (o.booking.totalPrice * AdminRepository.platformFeeRate).round();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 680;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: isWide
              ? Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            o.xenditRef,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text(
                            '${o.booking.orderId} • ${o.customerName}',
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
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: Text(
                        o.booking.paymentMethod ?? 'Xendit QRIS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatRupiah(o.booking.totalPrice),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text(
                            'Fee ${formatRupiah(commission)}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AdminPalette.pine,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    AdminStatusPill(
                      label: o.paymentStatus.label,
                      tone: _payTone(o.paymentStatus),
                    ),
                    const SizedBox(width: 10),
                    if (o.paymentStatus == AdminPaymentStatus.paid)
                      OutlinedButton(
                        onPressed: () {
                          widget.repo.refundOrderPayment(o.booking.orderId);
                          showAdminFeedback(
                            context,
                            'Refund untuk ${o.booking.orderId} diproses.',
                            isWarning: true,
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          minimumSize: Size.zero,
                          side: const BorderSide(color: Color(0xFFFECACA)),
                          foregroundColor: const Color(0xFFB91C1C),
                        ),
                        child: const Text('Refund', style: TextStyle(fontSize: 11)),
                      )
                    else
                      const SizedBox(
                        width: 56,
                        child: Text(
                          '—',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AdminPalette.inkMuted),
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
                            o.xenditRef,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AdminStatusPill(
                          label: o.paymentStatus.label,
                          tone: _payTone(o.paymentStatus),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${o.booking.orderId} • ${o.customerName} (${o.booking.paymentMethod ?? "QRIS"})',
                      style: const TextStyle(fontSize: 11.5, color: AdminPalette.inkMuted),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${formatRupiah(o.booking.totalPrice)} (Fee ${formatRupiah(commission)})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (o.paymentStatus == AdminPaymentStatus.paid)
                          OutlinedButton(
                            onPressed: () {
                              widget.repo.refundOrderPayment(o.booking.orderId);
                              showAdminFeedback(
                                context,
                                'Refund untuk ${o.booking.orderId} diproses.',
                                isWarning: true,
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              minimumSize: Size.zero,
                              side: const BorderSide(color: Color(0xFFFECACA)),
                              foregroundColor: const Color(0xFFB91C1C),
                            ),
                            child: const Text('Refund', style: TextStyle(fontSize: 11)),
                          ),
                      ],
                    ),
                  ],
                ),
        );
      },
    );
  }
}
