import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../models/admin_models.dart';
import '../../../services/admin_repository.dart';
import '../../../services/auth_service.dart';
import 'admin_shared_widgets.dart';

class AdminFleetView extends StatefulWidget {
  final AdminRepository repo;
  final String searchQuery;

  const AdminFleetView({
    super.key,
    required this.repo,
    required this.searchQuery,
  });

  @override
  State<AdminFleetView> createState() => _AdminFleetViewState();
}

class _AdminFleetViewState extends State<AdminFleetView> {
  CleanerVerificationStatus? _statusFilter;
  DiyZone? _zoneFilter;

  AdminTone _verTone(CleanerVerificationStatus status) {
    switch (status) {
      case CleanerVerificationStatus.verified:
        return AdminTone.emerald;
      case CleanerVerificationStatus.pending:
        return AdminTone.amber;
      case CleanerVerificationStatus.suspended:
        return AdminTone.rose;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cleaners = widget.repo.cleaners;
    final q = widget.searchQuery.trim().toLowerCase();

    final filtered = cleaners.where((c) {
      if (_statusFilter != null && c.verificationStatus != _statusFilter) {
        return false;
      }
      if (_zoneFilter != null && c.subCluster != _zoneFilter) return false;
      if (q.isEmpty) return true;
      return c.profile.name.toLowerCase().contains(q) ||
          c.profile.role.toLowerCase().contains(q) ||
          c.zoneDetail.toLowerCase().contains(q) ||
          c.phoneNumber.toLowerCase().contains(q);
    }).toList();

    final verifiedCount = cleaners
        .where((c) => c.verificationStatus == CleanerVerificationStatus.verified)
        .length;
    final pendingCount = cleaners
        .where((c) => c.verificationStatus == CleanerVerificationStatus.pending)
        .length;
    final totalWallet = cleaners.fold<int>(0, (sum, c) => sum + c.walletBalance);
    final avgRating = cleaners.fold<double>(0, (sum, c) => sum + c.profile.rating) /
        (cleaners.isEmpty ? 1 : cleaners.length);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminTelemetryStrip(
          items: [
            AdminMetricItem(
              label: 'Mitra terverifikasi',
              value: '$verifiedCount / ${cleaners.length}',
              detail: '${widget.repo.activeCleanersCount} mitra sedang siaga menerima order',
              tone: AdminTone.pine,
              icon: Icons.verified_user_outlined,
            ),
            AdminMetricItem(
              label: 'Antrean review KYC',
              value: '$pendingCount',
              detail: pendingCount > 0
                  ? 'Menunggu pengesahan SKCK / surat sehat'
                  : 'Semua berkas mitra bersih',
              tone: pendingCount > 0 ? AdminTone.amber : AdminTone.neutral,
              icon: Icons.fact_check_outlined,
            ),
            AdminMetricItem(
              label: 'Rata-rata rating armada',
              value: '${avgRating.toStringAsFixed(2)} ★',
              detail: 'Ambang batas minimum kelayakan 4.60 ★',
              tone: AdminTone.sky,
              icon: Icons.star_outline_rounded,
            ),
            AdminMetricItem(
              label: 'Total saldo dompet mitra',
              value: formatCompactRupiah(totalWallet),
              detail: 'Hak mitra yang belum dicairkan',
              icon: Icons.account_balance_wallet_outlined,
            ),
          ],
        ),
        const SizedBox(height: 16),

        AdminToolbarPanel(
          filters: [
            AdminFilterChipButton(
              label: 'Semua (${cleaners.length})',
              isSelected: _statusFilter == null,
              onTap: () => setState(() => _statusFilter = null),
            ),
            AdminFilterChipButton(
              label: 'Perlu Review ($pendingCount)',
              isSelected: _statusFilter == CleanerVerificationStatus.pending,
              onTap: () => setState(
                () => _statusFilter = CleanerVerificationStatus.pending,
              ),
            ),
            AdminFilterChipButton(
              label: 'Terverifikasi',
              isSelected: _statusFilter == CleanerVerificationStatus.verified,
              onTap: () => setState(
                () => _statusFilter = CleanerVerificationStatus.verified,
              ),
            ),
            AdminFilterChipButton(
              label: 'Ditangguhkan',
              isSelected: _statusFilter == CleanerVerificationStatus.suspended,
              onTap: () => setState(
                () => _statusFilter = CleanerVerificationStatus.suspended,
              ),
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
                  style: const TextStyle(fontSize: 12, color: AdminPalette.ink),
                  items: [
                    const DropdownMenuItem<DiyZone?>(
                      value: null,
                      child: Text('Semua klaster'),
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
              onPressed: () => _openRegisterDialog(context),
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
              icon: const Icon(Icons.person_add_alt_1, size: 15),
              label: const Text('Daftarkan mitra baru'),
            ),
          ],
        ),
        const SizedBox(height: 16),

        AdminSurfacePanel(
          title: 'Daftar armada & kelengkapan KYC (${filtered.length})',
          subtitle: 'Verifikasi SKCK kepolisian, surat sehat, dan status siaga',
          child: filtered.isEmpty
              ? const AdminEmptyState(
                  icon: Icons.badge_outlined,
                  title: 'Tidak ada mitra yang sesuai filter saat ini.',
                  hint: 'Daftarkan pekerja baru melalui tombol di kanan atas agar mitra bisa masuk ke Portal Pekerja.',
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: AdminPalette.lineSubtle),
                  itemBuilder: (context, index) => _buildCleanerRow(context, filtered[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildCleanerRow(BuildContext context, AdminCleanerAccount c) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;

        return InkWell(
          onTap: () => _openCleanerInspector(context, c.profile.id),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: isWide
                ? Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AdminPalette.pineSoft,
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(color: AdminPalette.pineBorder),
                              ),
                              child: Text(
                                c.profile.avatarInitials,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AdminPalette.pine,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.profile.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AdminPalette.ink,
                                    ),
                                  ),
                                  Text(
                                    c.email.isNotEmpty
                                        ? '${c.profile.role} • ${c.email}'
                                        : c.profile.role,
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
                              c.zoneDetail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AdminPalette.ink,
                              ),
                            ),
                            Text(
                              c.phoneNumber,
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AdminStatusPill(
                              label: c.verificationStatus.label,
                              tone: _verTone(c.verificationStatus),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'SKCK: ${c.profile.isVerifiedPoliceRecord ? "Valid" : "Belum"} / Sehat: ${c.profile.isHealthCheckPassed ? "Lulus" : "Pending"}',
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
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${c.profile.rating.toStringAsFixed(2)} ★ (${c.profile.totalJobs})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                fontFeatures: [FontFeature.tabularFigures()],
                                color: AdminPalette.ink,
                              ),
                            ),
                            Text(
                              'Selesai ${c.completionRate}%',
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
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              formatRupiah(c.walletBalance),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                fontFeatures: [FontFeature.tabularFigures()],
                                color: AdminPalette.ink,
                              ),
                            ),
                            Text(
                              c.bankAccount,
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
                      OutlinedButton(
                        onPressed:
                            c.verificationStatus == CleanerVerificationStatus.verified
                                ? () => widget.repo.toggleCleanerDuty(c.profile.id)
                                : null,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                          minimumSize: Size.zero,
                          backgroundColor: c.isOnDuty
                              ? const Color(0xFFECFDF3)
                              : AdminPalette.canvas,
                          side: BorderSide(
                            color: c.isOnDuty
                                ? const Color(0xFFBBF7D0)
                                : AdminPalette.line,
                          ),
                        ),
                        child: Text(
                          c.isOnDuty ? 'Siaga' : 'Off-duty',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: c.isOnDuty
                                ? const Color(0xFF15803D)
                                : AdminPalette.inkMuted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (c.verificationStatus == CleanerVerificationStatus.pending)
                        ElevatedButton(
                          onPressed: () {
                            widget.repo.updateCleanerVerification(
                              c.profile.id,
                              CleanerVerificationStatus.verified,
                              skck: true,
                              health: true,
                            );
                            showAdminFeedback(
                              context,
                              'SKCK & berkas ${c.profile.name} disahkan.',
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AdminPalette.pine,
                            foregroundColor: Colors.white,
                            padding:
                                const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            minimumSize: Size.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          child: const Text('Sahkan', style: TextStyle(fontSize: 11)),
                        )
                      else
                        OutlinedButton(
                          onPressed: () => _openCleanerInspector(context, c.profile.id),
                          style: OutlinedButton.styleFrom(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            minimumSize: Size.zero,
                            side: const BorderSide(color: AdminPalette.line),
                          ),
                          child: const Text(
                            'Inspeksi',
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
                              c.profile.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: AdminStatusPill(
                              label: c.verificationStatus.label,
                              tone: _verTone(c.verificationStatus),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${c.zoneDetail} • ${c.profile.rating}★ (${c.profile.totalJobs} job)',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AdminPalette.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Dompet: ${formatRupiah(c.walletBalance)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                          if (c.verificationStatus == CleanerVerificationStatus.pending)
                            ElevatedButton(
                              onPressed: () {
                                widget.repo.updateCleanerVerification(
                                  c.profile.id,
                                  CleanerVerificationStatus.verified,
                                  skck: true,
                                  health: true,
                                );
                                showAdminFeedback(
                                  context,
                                  'SKCK & berkas ${c.profile.name} disahkan.',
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
                                'Sahkan SKCK',
                                style: TextStyle(fontSize: 11),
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

  void _openCleanerInspector(BuildContext context, String cleanerId) {
    final initial = widget.repo.cleaners
        .where((c) => c.profile.id == cleanerId)
        .firstOrNull;
    if (initial == null) return;

    showAdminInspectorSheet(
      context: context,
      title: initial.profile.name,
      subtitle: '${initial.profile.role} • ${initial.zoneDetail}',
      badge: AdminStatusPill(
        label: initial.verificationStatus.label,
        tone: _verTone(initial.verificationStatus),
      ),
      bodyBuilder: (ctx) {
        return ListenableBuilder(
          listenable: widget.repo,
          builder: (context, _) {
            final c = widget.repo.cleaners
                .where((item) => item.profile.id == cleanerId)
                .firstOrNull;
            if (c == null) return const SizedBox.shrink();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Checklist kelayakan KYC mitra',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AdminPalette.ink,
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  value: c.profile.isVerifiedPoliceRecord,
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                  tileColor: AdminPalette.canvas,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                    side: const BorderSide(color: AdminPalette.line),
                  ),
                  title: const Text(
                    'SKCK Kepolisian masih berlaku',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Wajib diverifikasi sebelum menerima order di rumah pelanggan',
                    style: TextStyle(fontSize: 11),
                  ),
                  activeColor: AdminPalette.pine,
                  onChanged: (val) {
                    if (val != null) {
                      widget.repo.updateCleanerVerification(
                        cleanerId,
                        c.verificationStatus,
                        skck: val,
                      );
                    }
                  },
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  value: c.profile.isHealthCheckPassed,
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                  tileColor: AdminPalette.canvas,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                    side: const BorderSide(color: AdminPalette.line),
                  ),
                  title: const Text(
                    'Surat keterangan sehat & bebas narkoba',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Pemeriksaan kesehatan berkala mitra lapangan',
                    style: TextStyle(fontSize: 11),
                  ),
                  activeColor: AdminPalette.pine,
                  onChanged: (val) {
                    if (val != null) {
                      widget.repo.updateCleanerVerification(
                        cleanerId,
                        c.verificationStatus,
                        health: val,
                      );
                    }
                  },
                ),
                if (c.verificationStatus != CleanerVerificationStatus.verified) ...[
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () {
                      widget.repo.updateCleanerVerification(
                        cleanerId,
                        CleanerVerificationStatus.verified,
                        skck: true,
                        health: true,
                      );
                      showAdminFeedback(
                        ctx,
                        '${c.profile.name} disahkan sebagai mitra resmi.',
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminPalette.pine,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.verified_user_outlined, size: 16),
                    label: const Text('Sahkan sebagai mitra resmi'),
                  ),
                ],
                const SizedBox(height: 16),
                const Divider(height: 1, color: AdminPalette.line),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'WhatsApp mitra',
                      style: TextStyle(fontSize: 12, color: AdminPalette.inkMuted),
                    ),
                    InkWell(
                      onTap: () {
                        final digits = c.phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
                        launchUrl(
                          Uri.parse('https://wa.me/$digits'),
                          mode: LaunchMode.externalApplication,
                        );
                      },
                      child: Text(
                        c.phoneNumber,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AdminPalette.pine,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Rekening pencairan',
                      style: TextStyle(fontSize: 12, color: AdminPalette.inkMuted),
                    ),
                    Text(
                      c.bankAccount,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Saldo dompet aktif',
                      style: TextStyle(fontSize: 12, color: AdminPalette.inkMuted),
                    ),
                    Text(
                      formatRupiah(c.walletBalance),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (c.verificationStatus != CleanerVerificationStatus.suspended)
                  OutlinedButton(
                    onPressed: () {
                      widget.repo.updateCleanerVerification(
                        cleanerId,
                        CleanerVerificationStatus.suspended,
                      );
                      showAdminFeedback(
                        ctx,
                        'Akun ${c.profile.name} ditangguhkan.',
                        isWarning: true,
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFFECACA)),
                      foregroundColor: const Color(0xFFB91C1C),
                    ),
                    child: const Text('Tangguhkan akun mitra'),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  void _openRegisterDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    final roleCtrl = TextEditingController(text: 'Mitra Kebersihan Profesional');
    final phoneCtrl = TextEditingController();
    final zoneDetailCtrl = TextEditingController(text: 'Sleman');
    final bankCtrl = TextEditingController();
    DiyZone subCluster = DiyZone.sleman;
    bool hasSkck = true;
    bool hasHealth = true;
    String? formError;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            backgroundColor: AdminPalette.surface,
            surfaceTintColor: Colors.transparent,
            title: const Text(
              'Daftarkan akun pekerja baru',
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
                        labelText: 'Nama lengkap pekerja',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email login pekerja (wajib)',
                        hintText: 'pekerja@gmail.com',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: passwordCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Password awal (opsional, min 6 karakter)',
                        hintText: 'Kosongkan jika pekerja login via Google',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: roleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Spesialisasi layanan',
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
                      initialValue: subCluster,
                      decoration: const InputDecoration(
                        labelText: 'Klaster utama',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: DiyZone.values
                          .map((z) => DropdownMenuItem(value: z, child: Text(z.label)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => subCluster = val);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: zoneDetailCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Area domisili',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: bankCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Rekening / DANA pencairan upah',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    CheckboxListTile(
                      value: hasSkck,
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Berkas SKCK Kepolisian valid',
                        style: TextStyle(fontSize: 12),
                      ),
                      onChanged: (v) => setDialogState(() => hasSkck = v ?? false),
                    ),
                    CheckboxListTile(
                      value: hasHealth,
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Surat keterangan sehat valid',
                        style: TextStyle(fontSize: 12),
                      ),
                      onChanged: (v) => setDialogState(() => hasHealth = v ?? false),
                    ),
                    if (formError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        formError!,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFFB91C1C),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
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
                  final cleanEmail = emailCtrl.text.trim().toLowerCase();
                  if (nameCtrl.text.trim().isEmpty ||
                      cleanEmail.isEmpty ||
                      !cleanEmail.contains('@') ||
                      phoneCtrl.text.trim().isEmpty) {
                    setDialogState(
                      () => formError = 'Nama, email valid, dan No. WA wajib diisi.',
                    );
                    return;
                  }
                  if (AuthService.isAdminEmail(cleanEmail)) {
                    setDialogState(
                      () => formError = 'Email Admin utama tidak dapat didaftarkan sebagai Pekerja.',
                    );
                    return;
                  }
                  if (passwordCtrl.text.trim().isNotEmpty &&
                      passwordCtrl.text.trim().length < 6) {
                    setDialogState(
                      () => formError = 'Password awal minimal 6 karakter atau kosongkan.',
                    );
                    return;
                  }

                  widget.repo.registerCleaner(
                    name: nameCtrl.text,
                    email: cleanEmail,
                    role: roleCtrl.text,
                    phone: phoneCtrl.text,
                    subCluster: subCluster,
                    zoneDetail: zoneDetailCtrl.text,
                    bankAccount: bankCtrl.text,
                    experienceYears: 1,
                    hasSkck: hasSkck,
                    hasHealth: hasHealth,
                  );

                  final provisionNote = await AuthService().provisionWorkerAuthAccount(
                    email: cleanEmail,
                    password: passwordCtrl.text,
                    fullName: nameCtrl.text,
                    phoneNumber: phoneCtrl.text,
                    city: zoneDetailCtrl.text,
                  );

                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (context.mounted) {
                    showAdminFeedback(
                      context,
                      provisionNote ??
                          'Pekerja ${nameCtrl.text.trim()} berhasil didaftarkan.',
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminPalette.pine,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Simpan pekerja'),
              ),
            ],
          );
        },
      ),
    );
  }
}
