import 'package:flutter/material.dart';
import '../../../models/admin_models.dart';
import '../../../services/admin_repository.dart';
import 'admin_shared_widgets.dart';

class AdminAuditView extends StatefulWidget {
  final AdminRepository repo;
  final String searchQuery;

  const AdminAuditView({
    super.key,
    required this.repo,
    required this.searchQuery,
  });

  @override
  State<AdminAuditView> createState() => _AdminAuditViewState();
}

class _AdminAuditViewState extends State<AdminAuditView> {
  AuditLevel? _levelFilter;
  String _segment = 'Mahasiswa Kos Sleman (UGM/UNY)';
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  AdminTone _levelTone(AuditLevel level) {
    switch (level) {
      case AuditLevel.info:
        return AdminTone.pine;
      case AuditLevel.warning:
        return AdminTone.amber;
      case AuditLevel.security:
        return AdminTone.rose;
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.searchQuery.trim().toLowerCase();
    final logs = widget.repo.auditLogs.where((l) {
      if (_levelFilter != null && l.level != _levelFilter) return false;
      if (q.isEmpty) return true;
      return l.action.toLowerCase().contains(q) ||
          l.targetId.toLowerCase().contains(q) ||
          l.details.toLowerCase().contains(q) ||
          l.adminName.toLowerCase().contains(q);
    }).toList();

    final isWide = MediaQuery.sizeOf(context).width >= 820;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // FCM Broadcast Composer
        AdminSurfacePanel(
          title: 'Kirim broadcast push notification (FCM)',
          subtitle: 'Setiap pengiriman tercatat otomatis di log audit untuk mencegah spam promo',
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          initialValue: _segment,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Target segmen',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          style: const TextStyle(fontSize: 12, color: AdminPalette.ink),
                          items: const [
                            DropdownMenuItem(
                              value: 'Mahasiswa Kos Sleman (UGM/UNY)',
                              child: Text('Mahasiswa Kos Sleman'),
                            ),
                            DropdownMenuItem(
                              value: 'Pelanggan Rumah Tangga DIY',
                              child: Text('Rumah Tangga DIY'),
                            ),
                            DropdownMenuItem(
                              value: 'Juragan Kos B2B',
                              child: Text('Juragan Kos B2B'),
                            ),
                            DropdownMenuItem(
                              value: 'Seluruh Mitra Cleaner Siaga',
                              child: Text('Mitra Cleaner Siaga'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _segment = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: _titleCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Judul notifikasi',
                            hintText: 'Kelembaban Jogja Tinggi!',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 4,
                        child: TextField(
                          controller: _bodyCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Isi pesan singkat',
                            hintText: 'Pakai kode JOCLEANKOS hemat 35% hari ini.',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: _submitBroadcast,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AdminPalette.pine,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                        ),
                        icon: const Icon(Icons.send, size: 15),
                        label: const Text('Kirim notif', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _segment,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Target segmen',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Mahasiswa Kos Sleman (UGM/UNY)',
                            child: Text('Mahasiswa Kos Sleman'),
                          ),
                          DropdownMenuItem(
                            value: 'Pelanggan Rumah Tangga DIY',
                            child: Text('Rumah Tangga DIY'),
                          ),
                          DropdownMenuItem(
                            value: 'Juragan Kos B2B',
                            child: Text('Juragan Kos B2B'),
                          ),
                          DropdownMenuItem(
                            value: 'Seluruh Mitra Cleaner Siaga',
                            child: Text('Mitra Cleaner Siaga'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _segment = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _titleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Judul notifikasi',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _bodyCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Isi pesan singkat',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        onPressed: _submitBroadcast,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AdminPalette.pine,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.send, size: 15),
                        label: const Text('Kirim notifikasi'),
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 14),

        // Audit Trail Ledger
        AdminSurfacePanel(
          title: 'Catatan audit intervensi sistem (${logs.length})',
          subtitle: 'Urutan kronologis terbaru setiap mutasi status, tarif, KYC, dan pencairan dana',
          trailing: Wrap(
            spacing: 6,
            children: [
              AdminFilterChipButton(
                label: 'Semua',
                isSelected: _levelFilter == null,
                onTap: () => setState(() => _levelFilter = null),
              ),
              AdminFilterChipButton(
                label: 'Operasional',
                isSelected: _levelFilter == AuditLevel.info,
                onTap: () => setState(() => _levelFilter = AuditLevel.info),
              ),
              AdminFilterChipButton(
                label: 'Peringatan',
                isSelected: _levelFilter == AuditLevel.warning,
                onTap: () => setState(() => _levelFilter = AuditLevel.warning),
              ),
              AdminFilterChipButton(
                label: 'Keamanan & Dana',
                isSelected: _levelFilter == AuditLevel.security,
                onTap: () => setState(() => _levelFilter = AuditLevel.security),
              ),
            ],
          ),
          child: logs.isEmpty
              ? const AdminEmptyState(
                  icon: Icons.policy_outlined,
                  title: 'Tidak ada log audit yang sesuai filter.',
                  hint: 'Setiap aktivitas pendaftaran pekerja, perubahan tarif, penugasan, atau pencairan dana terekam di sini.',
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: logs.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: AdminPalette.lineSubtle),
                  itemBuilder: (context, idx) {
                    final log = logs[idx];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    AdminStatusPill(
                                      label: log.action,
                                      tone: _levelTone(log.level),
                                    ),
                                    Text(
                                      log.targetId,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: [FontFeature.tabularFigures()],
                                      ),
                                    ),
                                    Text(
                                      'oleh ${log.adminName}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AdminPalette.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  log.details,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AdminPalette.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            log.timestamp,
                            style: const TextStyle(
                              fontSize: 11,
                              fontFeatures: [FontFeature.tabularFigures()],
                              color: AdminPalette.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _submitBroadcast() {
    final title = _titleCtrl.text.trim();
    final body = _bodyCtrl.text.trim();
    if (title.isEmpty || body.isEmpty) return;
    widget.repo.sendBroadcast(segment: _segment, title: title, body: body);
    _titleCtrl.clear();
    _bodyCtrl.clear();
    showAdminFeedback(context, 'Broadcast dikirim ke $_segment.');
  }
}
