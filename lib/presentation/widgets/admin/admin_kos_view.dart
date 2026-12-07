import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../models/admin_models.dart';
import '../../../services/admin_repository.dart';
import 'admin_shared_widgets.dart';

class AdminKosView extends StatefulWidget {
  final AdminRepository repo;
  final String searchQuery;

  const AdminKosView({
    super.key,
    required this.repo,
    required this.searchQuery,
  });

  @override
  State<AdminKosView> createState() => _AdminKosViewState();
}

class _AdminKosViewState extends State<AdminKosView> {
  bool _showIncidents = false;

  AdminTone _bulkTone(KosBulkStatus status) {
    switch (status) {
      case KosBulkStatus.pending:
        return AdminTone.amber;
      case KosBulkStatus.scheduled:
        return AdminTone.sky;
      case KosBulkStatus.inProgress:
        return AdminTone.pine;
      case KosBulkStatus.completed:
        return AdminTone.emerald;
    }
  }

  AdminTone _incidentTone(KosIncidentStatus status) {
    switch (status) {
      case KosIncidentStatus.waiting:
        return AdminTone.amber;
      case KosIncidentStatus.fixing:
        return AdminTone.sky;
      case KosIncidentStatus.done:
        return AdminTone.emerald;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bulkOrders = widget.repo.bulkOrders;
    final incidents = widget.repo.incidents;
    final q = widget.searchQuery.trim().toLowerCase();

    final filteredBulk = bulkOrders
        .where(
          (b) =>
              q.isEmpty ||
              b.id.toLowerCase().includes(q) ||
              b.propertyName.toLowerCase().includes(q) ||
              b.ownerName.toLowerCase().includes(q),
        )
        .toList();

    final filteredIncidents = incidents
        .where(
          (i) =>
              q.isEmpty ||
              i.id.toLowerCase().includes(q) ||
              i.propertyName.toLowerCase().includes(q) ||
              i.room.toLowerCase().includes(q) ||
              i.issue.toLowerCase().includes(q),
        )
        .toList();

    final queuedRooms = bulkOrders
        .where((b) => b.status != KosBulkStatus.completed)
        .fold<int>(0, (sum, b) => sum + b.roomCount);
    final totalB2b = bulkOrders.fold<int>(0, (sum, b) => sum + b.netTotal);
    final openInc =
        incidents.where((i) => i.status != KosIncidentStatus.done).length;
    final avgRooms = (bulkOrders.fold<int>(0, (s, b) => s + b.roomCount) /
            (bulkOrders.isEmpty ? 1 : bulkOrders.length))
        .round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminTelemetryStrip(
          items: [
            AdminMetricItem(
              label: 'Order massal kos aktif',
              value:
                  '${bulkOrders.where((b) => b.status != KosBulkStatus.completed).length}',
              detail: '$queuedRooms kamar kos dalam antrean pembersihan serentak',
              tone: AdminTone.pine,
              icon: Icons.apartment_rounded,
            ),
            AdminMetricItem(
              label: 'Total kontrak B2B',
              value: formatCompactRupiah(totalB2b),
              detail: 'Diskon bertingkat 20% (5-9 kmr) & 25% (>=10 kmr)',
              icon: Icons.handshake_outlined,
            ),
            AdminMetricItem(
              label: 'Tiket kerusakan terbuka',
              value: '$openInc',
              detail: openInc > 0
                  ? 'Laporan dari mitra cleaner saat di kamar kos'
                  : 'Semua kerusakan kamar tertangani',
              tone: openInc > 0 ? AdminTone.rose : AdminTone.neutral,
              icon: Icons.report_problem_outlined,
            ),
            AdminMetricItem(
              label: 'Rata-rata skala kontrak',
              value: '$avgRooms kamar',
              detail: 'Klaster utama Pogung, Samirono & Seturan',
              tone: AdminTone.sky,
              icon: Icons.meeting_room_outlined,
            ),
          ],
        ),
        const SizedBox(height: 16),

        AdminToolbarPanel(
          filters: [
            AdminFilterChipButton(
              label: 'Booking massal kos (${filteredBulk.length})',
              isSelected: !_showIncidents,
              onTap: () => setState(() => _showIncidents = false),
            ),
            AdminFilterChipButton(
              label: 'Laporan kerusakan (${filteredIncidents.length})',
              isSelected: _showIncidents,
              onTap: () => setState(() => _showIncidents = true),
            ),
          ],
          actions: [
            if (!_showIncidents)
              ElevatedButton.icon(
                onPressed: () => _openAddBulkDialog(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminPalette.pine,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(7),
                  ),
                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                icon: const Icon(Icons.add, size: 15),
                label: const Text('Catat kontrak massal'),
              ),
          ],
        ),
        const SizedBox(height: 16),

        if (!_showIncidents)
          AdminSurfacePanel(
            title: 'Antrean booking massal Juragan Kos',
            subtitle: 'Sinkron dengan Portal B2B Juragan Kos di aplikasi Flutter',
            child: filteredBulk.isEmpty
                ? const AdminEmptyState(
                    icon: Icons.apartment_outlined,
                    title: 'Belum ada antrean booking massal kos.',
                    hint: 'Kontrak pembersihan dari pemilik kos B2B atau pencatatan manual akan tampil di sini.',
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredBulk.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: AdminPalette.lineSubtle),
                    itemBuilder: (context, index) => _buildBulkRow(context, filteredBulk[index]),
                  ),
          )
        else
          AdminSurfacePanel(
            title: 'Laporan kerusakan fasilitas kamar kos',
            subtitle: 'Temuan kerusakan yang dikirim dari properti kos',
            child: filteredIncidents.isEmpty
                ? const AdminEmptyState(
                    icon: Icons.check_circle_outline_rounded,
                    title: 'Belum ada laporan kerusakan kamar kos.',
                    hint: 'Seluruh unit kamar properti Juragan Kos dalam kondisi terawat tanpa kendala.',
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredIncidents.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: AdminPalette.lineSubtle),
                    itemBuilder: (context, index) =>
                        _buildIncidentRow(context, filteredIncidents[index]),
                  ),
          ),
      ],
    );
  }

  Widget _buildBulkRow(BuildContext context, KosBulkOrder b) {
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
                      child: Text(
                        b.id,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AdminPalette.pine,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            b.propertyName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  b.ownerName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AdminPalette.inkMuted,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () {
                                  final digits =
                                      b.ownerPhone.replaceAll(RegExp(r'[^0-9]'), '');
                                  launchUrl(
                                    Uri.parse('https://wa.me/$digits'),
                                    mode: LaunchMode.externalApplication,
                                  );
                                },
                                child: const Text(
                                  'WhatsApp',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AdminPalette.pine,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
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
                            b.turnoverDate,
                            style: const TextStyle(
                              fontSize: 12,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text(
                            b.zone.label,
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
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${b.roomCount} kamar',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text(
                            'Diskon ${b.discountPct}% • ${b.assignedCleaners} mitra',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AdminPalette.pine,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: Text(
                        formatRupiah(b.netTotal),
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
                          label: b.status.label,
                          tone: _bulkTone(b.status),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 132,
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<KosBulkStatus>(
                          value: b.status,
                          isDense: true,
                          isExpanded: true,
                          style: const TextStyle(fontSize: 11.5, color: AdminPalette.ink),
                          items: KosBulkStatus.values
                              .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                              .toList(),
                          onChanged: (next) {
                            if (next != null) {
                              widget.repo.updateBulkOrderStatus(b.id, next);
                              showAdminFeedback(
                                context,
                                'Status kontrak ${b.id} diubah ke ${next.label}.',
                              );
                            }
                          },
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
                            b.id,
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
                            label: b.status.label,
                            tone: _bulkTone(b.status),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      b.propertyName,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${b.ownerName} • ${b.roomCount} kamar (Diskon ${b.discountPct}%) • ${formatRupiah(b.netTotal)}',
                      style: const TextStyle(fontSize: 11.5, color: AdminPalette.inkMuted),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildIncidentRow(BuildContext context, KosIncident inc) {
    final priorityTone = inc.priority == 'Tinggi'
        ? AdminTone.rose
        : inc.priority == 'Sedang'
            ? AdminTone.amber
            : AdminTone.neutral;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: isWide
              ? Row(
                  children: [
                    SizedBox(
                      width: 82,
                      child: Text(
                        inc.id,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AdminPalette.pine,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            inc.propertyName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            inc.room,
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
                            inc.issue,
                            style: const TextStyle(fontSize: 12, color: AdminPalette.ink),
                          ),
                          if (inc.assignedTechnician != null)
                            Text(
                              'Teknisi: ${inc.assignedTechnician!}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AdminPalette.pine,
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
                            inc.reportedBy,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            inc.reportedAt,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AdminPalette.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AdminStatusPill(label: inc.priority, tone: priorityTone),
                    const SizedBox(width: 8),
                    AdminStatusPill(
                      label: inc.status.label,
                      tone: _incidentTone(inc.status),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 136,
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<KosIncidentStatus>(
                          value: inc.status,
                          isDense: true,
                          isExpanded: true,
                          style: const TextStyle(fontSize: 11.5, color: AdminPalette.ink),
                          items: KosIncidentStatus.values
                              .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                              .toList(),
                          onChanged: (next) {
                            if (next != null) {
                              widget.repo.updateIncidentStatus(inc.id, next);
                              showAdminFeedback(
                                context,
                                'Tiket ${inc.id}: ${next.label}.',
                              );
                            }
                          },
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
                            '${inc.id} • ${inc.room}',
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
                            label: inc.status.label,
                            tone: _incidentTone(inc.status),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(inc.issue, style: const TextStyle(fontSize: 12.5)),
                    const SizedBox(height: 4),
                    Text(
                      'Pelapor: ${inc.reportedBy} • ${inc.reportedAt}',
                      style: const TextStyle(fontSize: 11, color: AdminPalette.inkMuted),
                    ),
                  ],
                ),
        );
      },
    );
  }

  void _openAddBulkDialog(BuildContext context) {
    final propertyCtrl = TextEditingController();
    final ownerCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    DiyZone zone = DiyZone.sleman;
    int rooms = 10;
    const turnover = '2026-12-08';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final discountPct = rooms >= 10 ? 25 : (rooms >= 5 ? 20 : 0);
          final previewNet = (rooms * 45000 * (1 - discountPct / 100)).round();

          return AlertDialog(
            backgroundColor: AdminPalette.surface,
            surfaceTintColor: Colors.transparent,
            title: const Text(
              'Catat booking massal Juragan Kos',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: propertyCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama properti kos',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: ownerCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Pemilik / pengelola',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: phoneCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nomor WhatsApp',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<DiyZone>(
                      initialValue: zone,
                      decoration: const InputDecoration(
                        labelText: 'Wilayah DIY',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: DiyZone.values
                          .map((z) => DropdownMenuItem(value: z, child: Text(z.label)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => zone = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Jumlah kamar: $rooms'),
                        Row(
                          children: [
                            IconButton(
                              onPressed: rooms > 1
                                  ? () => setDialogState(() => rooms--)
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            IconButton(
                              onPressed: () => setDialogState(() => rooms++),
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: AdminPalette.pineSoft,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AdminPalette.pineBorder),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Estimasi (Diskon $discountPct%)',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AdminPalette.pine,
                            ),
                          ),
                          Text(
                            formatRupiah(previewNet),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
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
                  if (propertyCtrl.text.trim().isEmpty ||
                      ownerCtrl.text.trim().isEmpty) {
                    return;
                  }
                  widget.repo.createBulkOrder(
                    propertyName: propertyCtrl.text.trim(),
                    ownerName: ownerCtrl.text.trim(),
                    ownerPhone: phoneCtrl.text.trim(),
                    zone: zone,
                    roomCount: rooms,
                    turnoverDate: turnover,
                  );
                  Navigator.of(ctx).pop();
                  showAdminFeedback(context, 'Kontrak massal berhasil dijadwalkan.');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminPalette.pine,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Simpan kontrak'),
              ),
            ],
          );
        },
      ),
    );
  }
}

extension _KosStringHelper on String {
  bool includes(String query) => contains(query);
}
