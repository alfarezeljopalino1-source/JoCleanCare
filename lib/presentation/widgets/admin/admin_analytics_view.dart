import 'dart:math';
import 'package:flutter/material.dart';
import '../../../models/admin_models.dart';
import '../../../models/customer_models.dart';
import '../../../services/admin_repository.dart';
import 'admin_shared_widgets.dart';

class AdminAnalyticsView extends StatefulWidget {
  final AdminRepository repo;

  const AdminAnalyticsView({super.key, required this.repo});

  @override
  State<AdminAnalyticsView> createState() => _AdminAnalyticsViewState();
}

class _AdminAnalyticsViewState extends State<AdminAnalyticsView> {
  int _selectedPointIdx = 7;

  static const _clusterFocus = {
    DiyZone.sleman: 'Klaster Sleman (Pogung, Jakal, Depok & Seturan)',
    DiyZone.kotaJogja: 'Gondokusuman, Kotabaru, kafe & ruko perkantoran',
    DiyZone.bantul: 'Sewon, Kasihan & perumahan keluarga',
    DiyZone.kulonProgo: 'Koridor Wates & bandara YIA',
  };

  @override
  Widget build(BuildContext context) {
    final orders = widget.repo.orders;
    final cleaners = widget.repo.cleaners;
    final bulkOrders = widget.repo.bulkOrders;
    final customers = widget.repo.customers;

    final validOrders = orders.where((o) => !o.isCancelled).toList();
    final retailGmv =
        validOrders.fold<int>(0, (s, o) => s + o.booking.totalPrice);
    final b2bGmv = bulkOrders.fold<int>(0, (s, b) => s + b.netTotal);
    final liveGmv = retailGmv + b2bGmv;
    final commission = (liveGmv * AdminRepository.platformFeeRate).round();
    final aov = validOrders.isEmpty ? 0 : (retailGmv / validOrders.length).round();

    final rated = validOrders
        .where((o) => o.booking.userRating != null)
        .toList();
    final avgRating = rated.isEmpty
        ? 0.0
        : rated.fold<double>(0, (s, o) => s + o.booking.userRating!) /
            rated.length;

    final series = _buildDailySeries(validOrders);
    final safeIdx = _selectedPointIdx.clamp(0, series.length - 1);
    final activePoint = series[safeIdx];
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminTelemetryStrip(
          items: [
            AdminMetricItem(
              label: 'GMV gabungan (Ritel + B2B)',
              value: formatCompactRupiah(liveGmv),
              detail: 'Terhitung otomatis dari order & kontrak kos aktif',
              tone: AdminTone.pine,
              icon: Icons.analytics_outlined,
            ),
            AdminMetricItem(
              label: 'Pendapatan komisi bersih (15%)',
              value: formatCompactRupiah(commission),
              detail: 'Take-rate platform sebelum subsidi promo',
              tone: AdminTone.emerald,
              icon: Icons.pie_chart_outline_rounded,
            ),
            AdminMetricItem(
              label: 'Average Order Value (AOV)',
              value: formatRupiah(aov),
              detail: 'Rata-rata nilai transaksi ritel',
              tone: AdminTone.sky,
              icon: Icons.receipt_outlined,
            ),
            AdminMetricItem(
              label: 'Skor kepuasan ulasan',
              value: '${avgRating.toStringAsFixed(2)} / 5.0',
              detail: 'Dari ${rated.length} ulasan terverifikasi',
              icon: Icons.star_outline_rounded,
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Interactive 14-day GMV Chart
        AdminSurfacePanel(
          title: 'Run-rate GMV & volume pemesanan (14 hari terakhir)',
          subtitle: 'Ketuk titik tanggal di bawah grafik untuk membaca detail realisasi harian',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AdminPalette.canvas,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AdminPalette.line),
            ),
            child: Text(
              '${activePoint.day}  •  ${formatRupiah(activePoint.gmv)}  •  ${activePoint.orders} order',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AdminPalette.pine,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                SizedBox(
                  height: 170,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _GmvLineChartPainter(
                      points: series.map((e) => e.gmv.toDouble()).toList(),
                      selectedIndex: safeIdx,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (int i = 0; i < series.length; i++)
                      AdminFilterChipButton(
                        label: series[i].day,
                        isSelected: safeIdx == i,
                        onTap: () => setState(() => _selectedPointIdx = i),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 7, child: _buildClusterPanel(validOrders, cleaners)),
              const SizedBox(width: 14),
              Expanded(flex: 5, child: _buildCohortPanel(validOrders, customers)),
            ],
          )
        else ...[
          _buildClusterPanel(validOrders, cleaners),
          const SizedBox(height: 14),
          _buildCohortPanel(validOrders, customers),
        ],
      ],
    );
  }

  List<({String day, int gmv, int orders})> _buildDailySeries(
    List<AdminOrderRecord> validOrders,
  ) {
    final now = DateTime.now();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final List<({String day, int gmv, int orders})> list = [];
    for (int offset = 6; offset >= 0; offset--) {
      final target = DateTime(now.year, now.month, now.day).subtract(
        Duration(days: offset),
      );
      final dayOrders = validOrders.where((o) {
        final c = o.booking.createdAt;
        if (c == null) return offset == 0;
        return c.year == target.year &&
            c.month == target.month &&
            c.day == target.day;
      }).toList();
      final dayGmv = dayOrders.fold<int>(0, (s, o) => s + o.booking.totalPrice);
      final label = offset == 0
          ? 'Hari ini'
          : '${target.day.toString().padLeft(2, '0')} ${months[target.month - 1]}';
      list.add((day: label, gmv: dayGmv, orders: dayOrders.length));
    }
    return list;
  }

  Widget _buildClusterPanel(
    List<AdminOrderRecord> orders,
    List<AdminCleanerAccount> cleaners,
  ) {
    final totalOrders = orders.length;
    return AdminSurfacePanel(
      title: 'Matriks suplai armada vs permintaan klaster DIY',
      subtitle: 'Mendeteksi wilayah yang membutuhkan rekrutmen atau pergeseran mitra siaga',
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: DiyZone.values.length,
        separatorBuilder: (_, __) =>
            const Divider(height: 1, color: AdminPalette.lineSubtle),
        itemBuilder: (context, idx) {
          final zone = DiyZone.values[idx];
          final focus = _clusterFocus[zone] ?? zone.label;
          final liveOrders = orders.where((o) => o.zone == zone).length;
          final share = totalOrders == 0
              ? 0
              : ((liveOrders / totalOrders) * 100).round();
          final onDuty = cleaners
              .where(
                (c) =>
                    c.subCluster == zone &&
                    c.verificationStatus == CleanerVerificationStatus.verified &&
                    c.isOnDuty,
              )
              .length;
          final totalZoneCleaners =
              cleaners.where((c) => c.subCluster == zone).length;
          final ratio = onDuty == 0
              ? liveOrders.toDouble()
              : double.parse((liveOrders / onDuty).toStringAsFixed(1));
          final supplyGap =
              liveOrders > onDuty * 2 || (liveOrders > 0 && onDuty == 0);

          return LayoutBuilder(
            builder: (context, constraints) {
              final isWideRow = constraints.maxWidth >= 520;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: isWideRow
                    ? Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  zone.label,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  focus,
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
                                '$share% porsi',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              Text(
                                '$liveOrders order • $onDuty/$totalZoneCleaners mitra',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AdminPalette.inkMuted,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          AdminStatusPill(
                            label: supplyGap
                                ? 'Rasio ${ratio}x (Padat)'
                                : 'Seimbang',
                            tone: supplyGap ? AdminTone.amber : AdminTone.emerald,
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            zone.label,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            focus,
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
                                  '$share% • $liveOrders order • $onDuty/$totalZoneCleaners mitra',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AdminPalette.inkMuted,
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: AdminStatusPill(
                                  label: supplyGap
                                      ? 'Rasio ${ratio}x'
                                      : 'Seimbang',
                                  tone: supplyGap
                                      ? AdminTone.amber
                                      : AdminTone.emerald,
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

  Widget _buildCohortPanel(
    List<AdminOrderRecord> validOrders,
    List<CustomerDirectoryEntry> customers,
  ) {
    final completedCount = validOrders
        .where((o) => o.booking.status == BookingStatus.completed)
        .length;
    final completionPct = validOrders.isEmpty
        ? 0
        : ((completedCount / validOrders.length) * 100).round();
    final repeatCustomers =
        customers.where((c) => c.totalOrders > 1).length;
    final repeatPct = customers.isEmpty
        ? 0
        : ((repeatCustomers / customers.length) * 100).round();
    final ratedCount = validOrders
        .where((o) => o.booking.userRating != null)
        .length;
    final ratedPct = completedCount == 0
        ? 0
        : ((ratedCount / completedCount) * 100).round();

    final cohorts = [
      (label: 'Tingkat penyelesaian order', pct: completionPct, target: '90%'),
      (label: 'Pelanggan order ulang', pct: repeatPct, target: '70%'),
      (label: 'Order selesai ber-ulasan', pct: ratedPct, target: '60%'),
    ];

    return AdminSurfacePanel(
      title: 'Retensi kohort & rekomendasi aksi',
      subtitle: 'Dihitung langsung dari transaksi & akun terdaftar saat ini',
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final c in cohorts) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      c.label,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${c.pct}% (target ${c.target})',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AdminPalette.pine,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              LinearProgressIndicator(
                value: c.pct / 100,
                minHeight: 7,
                backgroundColor: AdminPalette.lineSubtle,
                color: AdminPalette.pine,
              ),
              const SizedBox(height: 12),
            ],
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: AdminPalette.canvas,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AdminPalette.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ringkasan data aktual:',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    validOrders.isEmpty
                        ? 'Belum ada transaksi masuk. Metrik GMV, klaster wilayah, dan retensi akan terisi otomatis begitu order pertama masuk.'
                        : 'Tercatat ${validOrders.length} transaksi aktif/selesai dari ${customers.length} akun pelanggan terdaftar.',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AdminPalette.inkMuted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GmvLineChartPainter extends CustomPainter {
  final List<double> points;
  final int selectedIndex;

  _GmvLineChartPainter({required this.points, required this.selectedIndex});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    const double padLeft = 42;
    const double padRight = 18;
    const double padTop = 14;
    const double padBottom = 16;

    final usableW = size.width - padLeft - padRight;
    final usableH = size.height - padTop - padBottom;
    final maxVal = points.reduce(max).clamp(1.0, double.infinity);

    final gridPaint = Paint()
      ..color = AdminPalette.lineSubtle
      ..strokeWidth = 1;

    for (final step in [0.25, 0.5, 0.75, 1.0]) {
      final y = padTop + usableH * (1 - step);
      canvas.drawLine(
        Offset(padLeft, y),
        Offset(size.width - padRight, y),
        gridPaint,
      );

      final label = '${((maxVal * step) / 1000000).toStringAsFixed(1)}jt';
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            fontSize: 9.5,
            color: AdminPalette.inkMuted,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(padLeft - tp.width - 6, y - tp.height / 2));
    }

    final offsets = <Offset>[];
    for (int i = 0; i < points.length; i++) {
      final x = padLeft + (i / max(points.length - 1, 1)) * usableW;
      final y = padTop + usableH * (1 - points[i] / maxVal);
      offsets.add(Offset(x, y));
    }

    final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (int i = 1; i < offsets.length; i++) {
      path.lineTo(offsets[i].dx, offsets[i].dy);
    }

    final linePaint = Paint()
      ..color = AdminPalette.pine
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);

    // Highlight vertical guide for selected point
    final selectedOffset = offsets[selectedIndex.clamp(0, offsets.length - 1)];
    final guidePaint = Paint()
      ..color = AdminPalette.pineBorder
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(selectedOffset.dx, padTop),
      Offset(selectedOffset.dx, padTop + usableH),
      guidePaint,
    );

    final fillPaint = Paint()..color = AdminPalette.surface;
    final strokePaint = Paint()
      ..color = AdminPalette.pine
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final activePaint = Paint()..color = AdminPalette.pine;

    for (int i = 0; i < offsets.length; i++) {
      final isSel = i == selectedIndex;
      canvas.drawCircle(
        offsets[i],
        isSel ? 5.2 : 3.6,
        isSel ? activePaint : fillPaint,
      );
      canvas.drawCircle(offsets[i], isSel ? 5.2 : 3.6, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GmvLineChartPainter oldDelegate) {
    return oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.points != points;
  }
}
