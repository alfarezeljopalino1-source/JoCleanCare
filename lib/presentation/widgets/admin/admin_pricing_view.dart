import 'package:flutter/material.dart';
import '../../../models/admin_models.dart';
import '../../../services/admin_repository.dart';
import 'admin_shared_widgets.dart';

class AdminPricingView extends StatefulWidget {
  final AdminRepository repo;
  final String searchQuery;

  const AdminPricingView({
    super.key,
    required this.repo,
    required this.searchQuery,
  });

  @override
  State<AdminPricingView> createState() => _AdminPricingViewState();
}

class _AdminPricingViewState extends State<AdminPricingView> {
  String? _editingServiceId;
  final TextEditingController _priceEditCtrl = TextEditingController();

  late TextEditingController _zoneCtrl;
  late TextEditingController _aqiScoreCtrl;
  late TextEditingController _humidityCtrl;
  late TextEditingController _recServiceCtrl;
  late TextEditingController _headlineCtrl;

  @override
  void initState() {
    super.initState();
    final aqi = widget.repo.aqiConfig;
    _zoneCtrl = TextEditingController(text: aqi.zoneLabel);
    _aqiScoreCtrl = TextEditingController(text: '${aqi.aqiScore}');
    _humidityCtrl = TextEditingController(text: '${aqi.humidityPct}');
    _recServiceCtrl = TextEditingController(text: aqi.recommendedService);
    _headlineCtrl = TextEditingController(text: aqi.headline);
  }

  @override
  void dispose() {
    _priceEditCtrl.dispose();
    _zoneCtrl.dispose();
    _aqiScoreCtrl.dispose();
    _humidityCtrl.dispose();
    _recServiceCtrl.dispose();
    _headlineCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.searchQuery.trim().toLowerCase();
    final services = widget.repo.services
        .where(
          (s) =>
              q.isEmpty ||
              s.title.toLowerCase().contains(q) ||
              s.category.toLowerCase().contains(q),
        )
        .toList();
    final vouchers = widget.repo.vouchers
        .where(
          (v) =>
              q.isEmpty ||
              v.code.toLowerCase().contains(q) ||
              v.title.toLowerCase().contains(q) ||
              v.targetSegment.toLowerCase().contains(q),
        )
        .toList();
    final rewards = widget.repo.rewards;
    final aqi = widget.repo.aqiConfig;
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Vouchers Panel
        AdminSurfacePanel(
          title: 'Kode promo terpusat (Customer & Admin)',
          subtitle: 'Kupon aktif otomatis terbaca saat pelanggan checkout',
          trailing: ElevatedButton.icon(
            onPressed: () => _openCreateVoucherDialog(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminPalette.pine,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
              textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            icon: const Icon(Icons.add, size: 15),
            label: const Text('Buat kupon baru'),
          ),
          child: vouchers.isEmpty
              ? const AdminEmptyState(
                  icon: Icons.confirmation_number_outlined,
                  title: 'Belum ada kode promo. Klik "Buat kupon baru" untuk menambahkan.',
                  hint: 'Promo aktif akan langsung muncul di Beranda & menu voucher Portal Customer.',
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: vouchers.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: AdminPalette.lineSubtle),
                  itemBuilder: (context, idx) => _buildVoucherRow(context, vouchers[idx]),
                ),
        ),
        const SizedBox(height: 14),

        // Services Pricing Panel
        AdminSurfacePanel(
          title: 'Katalog tarif pokok layanan',
          subtitle: 'Layanan aktif di sini otomatis tampil di Portal Customer',
          trailing: ElevatedButton.icon(
            onPressed: () => _openCreateServiceDialog(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminPalette.pine,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
              textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            icon: const Icon(Icons.add, size: 15),
            label: const Text('Tambah layanan'),
          ),
          child: services.isEmpty
              ? const AdminEmptyState(
                  icon: Icons.cleaning_services_outlined,
                  title: 'Katalog layanan masih kosong. Klik "Tambah layanan" untuk memulai.',
                  hint: 'Setiap layanan yang diaktifkan Admin langsung dapat dipesan di Portal Customer.',
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: services.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: AdminPalette.lineSubtle),
                  itemBuilder: (context, idx) => _buildServiceRow(context, services[idx]),
                ),
        ),
        const SizedBox(height: 14),

        // Rewards & AQI Split
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildRewardsPanel(rewards)),
              const SizedBox(width: 14),
              Expanded(child: _buildAqiPanel(aqi)),
            ],
          )
        else ...[
          _buildRewardsPanel(rewards),
          const SizedBox(height: 14),
          _buildAqiPanel(aqi),
        ],
      ],
    );
  }

  Widget _buildVoucherRow(BuildContext context, AdminVoucher v) {
    final pct = (v.usageCount / (v.usageLimit == 0 ? 1 : v.usageLimit)).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AdminPalette.pineSoft,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AdminPalette.pineBorder),
            ),
            child: Text(
              v.code,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AdminPalette.pine,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          SizedBox(
            width: 240,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  v.title,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                Text(
                  v.isPersonal
                      ? 'Khusus ${v.targetCustomerEmail} • Min ${formatRupiah(v.minOrder)}'
                      : '${v.targetSegment} • Min ${formatRupiah(v.minOrder)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: v.isPersonal ? AdminPalette.pine : AdminPalette.inkMuted,
                    fontWeight: v.isPersonal ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 110,
            child: Text(
              v.isPercentage ? '${v.discountValue}%' : formatRupiah(v.discountValue),
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          SizedBox(
            width: 130,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${v.usageCount}/${v.usageLimit}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontFeatures: [FontFeature.tabularFigures()],
                        color: AdminPalette.inkMuted,
                      ),
                    ),
                    Text(
                      '${(pct * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AdminPalette.inkMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: pct,
                  minHeight: 5,
                  backgroundColor: AdminPalette.lineSubtle,
                  color: AdminPalette.pine,
                ),
              ],
            ),
          ),
          Text(
            'Exp ${v.expiresAt}',
            style: const TextStyle(
              fontSize: 11,
              fontFeatures: [FontFeature.tabularFigures()],
              color: AdminPalette.inkMuted,
            ),
          ),
          InkWell(
            onTap: () => widget.repo.toggleVoucher(v.id),
            child: AdminStatusPill(
              label: v.isActive ? 'Aktif' : 'Nonaktif',
              tone: v.isActive ? AdminTone.emerald : AdminTone.neutral,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceRow(BuildContext context, AdminServicePricing s) {
    final isEditing = _editingServiceId == s.id;
    final priceOrEditor = isEditing
        ? SizedBox(
            width: 140,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _priceEditCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      border: OutlineInputBorder(),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.check, size: 18, color: AdminPalette.pine),
                  onPressed: () {
                    final parsed = int.tryParse(_priceEditCtrl.text.trim());
                    if (parsed != null && parsed >= 10000) {
                      widget.repo.updateServicePricing(s.id, basePrice: parsed);
                      showAdminFeedback(context, 'Tarif ${s.title} disimpan.');
                    }
                    setState(() => _editingServiceId = null);
                  },
                ),
              ],
            ),
          )
        : Text(
            formatRupiah(s.basePrice),
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          );

    final statusPill = InkWell(
      onTap: () => widget.repo.updateServicePricing(s.id, isActive: !s.isActive),
      child: AdminStatusPill(
        label: s.isActive ? 'Tersedia' : 'Nonaktif',
        tone: s.isActive ? AdminTone.emerald : AdminTone.neutral,
      ),
    );

    final editBtn = OutlinedButton(
      onPressed: () {
        setState(() {
          _editingServiceId = s.id;
          _priceEditCtrl.text = '${s.basePrice}';
        });
      },
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        minimumSize: Size.zero,
        side: const BorderSide(color: AdminPalette.line),
      ),
      child: const Text(
        'Ubah',
        style: TextStyle(fontSize: 11, color: AdminPalette.ink),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 560;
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
                            s.title,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${s.category} • ~${s.estimatedHours} jam (${s.priceUnit})',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AdminPalette.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    priceOrEditor,
                    const SizedBox(width: 12),
                    statusPill,
                    const SizedBox(width: 8),
                    editBtn,
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.title,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${s.category} • ~${s.estimatedHours} jam (${s.priceUnit})',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AdminPalette.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [priceOrEditor, statusPill, editBtn],
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildRewardsPanel(List<AdminRewardItem> rewards) {
    return AdminSurfacePanel(
      title: 'Katalog reward JoCoins',
      subtitle: 'Terhubung ke Clean Streak Rewards di portal customer',
      trailing: ElevatedButton.icon(
        onPressed: () => _openCreateRewardDialog(context),
        style: ElevatedButton.styleFrom(
          backgroundColor: AdminPalette.pine,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
          textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
        ),
        icon: const Icon(Icons.add, size: 14),
        label: const Text('Tambah reward'),
      ),
      child: rewards.isEmpty
          ? const AdminEmptyState(
              icon: Icons.card_giftcard_outlined,
              title: 'Belum ada katalog reward JoCoins.',
              hint: 'Tambahkan item penukaran poin bila program loyalitas ingin diaktifkan.',
            )
          : ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: rewards.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: AdminPalette.lineSubtle),
              itemBuilder: (context, idx) {
          final r = rewards[idx];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.title,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${r.category} • Ditukar ${r.redeemedCount}x',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AdminPalette.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${r.coinCost} koin',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AdminPalette.pine,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 10),
                InkWell(
                  onTap: () => widget.repo.toggleReward(r.id),
                  child: AdminStatusPill(
                    label: r.isActive ? 'Aktif' : 'Pause',
                    tone: r.isActive ? AdminTone.emerald : AdminTone.neutral,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAqiPanel(AdminAqiConfig aqi) {
    return AdminSurfacePanel(
      title: 'Kontrol banner cuaca & AQI Sleman',
      subtitle: 'Mengatur pesan kampanye kontekstual di beranda customer',
      trailing: InkWell(
        onTap: () => widget.repo.updateAqiConfig(
          aqi.copyWith(isEnabled: !aqi.isEnabled),
        ),
        child: AdminStatusPill(
          label: aqi.isEnabled ? 'Tampil' : 'Disembunyikan',
          tone: aqi.isEnabled ? AdminTone.emerald : AdminTone.neutral,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _zoneCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Label zona',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 80,
                  child: TextField(
                    controller: _aqiScoreCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'AQI',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 90,
                  child: TextField(
                    controller: _humidityCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Lembap %',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _recServiceCtrl,
              decoration: const InputDecoration(
                labelText: 'Layanan yang didorong',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _headlineCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Pesan banner',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: () {
                  widget.repo.updateAqiConfig(
                    aqi.copyWith(
                      zoneLabel: _zoneCtrl.text.trim(),
                      aqiScore: int.tryParse(_aqiScoreCtrl.text) ?? aqi.aqiScore,
                      humidityPct:
                          int.tryParse(_humidityCtrl.text) ?? aqi.humidityPct,
                      recommendedService: _recServiceCtrl.text.trim(),
                      headline: _headlineCtrl.text.trim(),
                    ),
                  );
                  showAdminFeedback(context, 'Pengaturan banner AQI Sleman disimpan.');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminPalette.pine,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                child: const Text('Simpan pengaturan banner', style: TextStyle(fontSize: 12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openCreateVoucherDialog(BuildContext context) {
    final codeCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final segmentCtrl = TextEditingController(text: 'Semua Pengguna');
    final targetEmailCtrl = TextEditingController();
    final valCtrl = TextEditingController(text: '20');
    final minCtrl = TextEditingController(text: '80000');
    final limitCtrl = TextEditingController(text: '200');
    bool isPercentage = true;
    final registeredCustomers = widget.repo.customers;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            backgroundColor: AdminPalette.surface,
            surfaceTintColor: Colors.transparent,
            title: const Text(
              'Terbitkan kode promo baru',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            content: SizedBox(
              width: 400,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: codeCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Kode kupon (tanpa spasi)',
                        hintText: 'SAINSDATA25',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama kampanye',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: segmentCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Segmen target',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: targetEmailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email customer khusus (opsional)',
                        hintText: 'Kosongkan untuk promo umum',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (registeredCustomers.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'Pilih cepat dari daftar customer',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('Semua pelanggan (promo umum)'),
                          ),
                          ...registeredCustomers.map(
                            (c) => DropdownMenuItem(
                              value: c.email,
                              child: Text('${c.fullName} (${c.email})'),
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          if (val == null) return;
                          setDialogState(() {
                            targetEmailCtrl.text = val;
                            if (val.isNotEmpty) {
                              final matched = registeredCustomers
                                  .where((c) => c.email == val)
                                  .firstOrNull;
                              if (matched != null) {
                                segmentCtrl.text = 'Khusus: ${matched.fullName}';
                                limitCtrl.text = '1';
                              }
                            } else {
                              segmentCtrl.text = 'Semua Pengguna';
                            }
                          });
                        },
                      ),
                    ],
                    const SizedBox(height: 10),
                    DropdownButtonFormField<bool>(
                      initialValue: isPercentage,
                      decoration: const InputDecoration(
                        labelText: 'Tipe diskon',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: true, child: Text('Persentase (%)')),
                        DropdownMenuItem(value: false, child: Text('Nominal tetap (Rp)')),
                      ],
                      onChanged: (v) {
                        if (v != null) setDialogState(() => isPercentage = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: valCtrl,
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
                            controller: minCtrl,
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
                    TextField(
                      controller: limitCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Batas kuota pemakaian',
                        isDense: true,
                        border: OutlineInputBorder(),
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
                  if (codeCtrl.text.trim().isEmpty) return;
                  widget.repo.createVoucher(
                    code: codeCtrl.text,
                    title: titleCtrl.text,
                    isPercentage: isPercentage,
                    discountValue: int.tryParse(valCtrl.text) ?? 20,
                    minOrder: int.tryParse(minCtrl.text) ?? 80000,
                    usageLimit: int.tryParse(limitCtrl.text) ?? 200,
                    expiresAt: '2026-12-31',
                    targetSegment: segmentCtrl.text.trim(),
                    targetCustomerEmail: targetEmailCtrl.text.trim(),
                  );
                  Navigator.of(ctx).pop();
                  showAdminFeedback(
                    context,
                    'Kupon ${codeCtrl.text.trim().toUpperCase()} diaktifkan.',
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminPalette.pine,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Aktifkan kupon'),
              ),
            ],
          );
        },
      ),
    ).then((_) {
      codeCtrl.dispose();
      titleCtrl.dispose();
      segmentCtrl.dispose();
      targetEmailCtrl.dispose();
      valCtrl.dispose();
      minCtrl.dispose();
      limitCtrl.dispose();
    });
  }

  void _openCreateServiceDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final categoryCtrl = TextEditingController(text: 'Harian / Rutin');
    final priceCtrl = TextEditingController(text: '50000');
    final unitCtrl = TextEditingController(text: 'per paket');
    final hoursCtrl = TextEditingController(text: '2.0');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminPalette.surface,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Tambah layanan baru',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama layanan',
                    hintText: 'Pembersihan Kamar Kos',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: categoryCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Kategori',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Harga dasar (Rp)',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: hoursCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Estimasi (jam)',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: unitCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Satuan harga',
                    hintText: 'per kamar / per paket',
                    isDense: true,
                    border: OutlineInputBorder(),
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
              final title = titleCtrl.text.trim();
              final price = int.tryParse(priceCtrl.text.trim()) ?? 0;
              if (title.isEmpty || price < 1000) return;
              widget.repo.addServicePricing(
                title: title,
                category: categoryCtrl.text,
                basePrice: price,
                priceUnit: unitCtrl.text,
                estimatedHours: double.tryParse(hoursCtrl.text.trim()) ?? 2.0,
              );
              Navigator.of(ctx).pop();
              showAdminFeedback(context, 'Layanan "$title" ditambahkan ke katalog.');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminPalette.pine,
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan layanan'),
          ),
        ],
      ),
    );
  }

  void _openCreateRewardDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final categoryCtrl = TextEditingController(text: 'Voucher Layanan');
    final coinCtrl = TextEditingController(text: '2000');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminPalette.surface,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Tambah item reward JoCoins',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama hadiah / reward',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: categoryCtrl,
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: coinCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Harga tukar (JoCoins)',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final title = titleCtrl.text.trim();
              final coins = int.tryParse(coinCtrl.text.trim()) ?? 0;
              if (title.isEmpty || coins <= 0) return;
              widget.repo.addRewardItem(
                title: title,
                category: categoryCtrl.text,
                coinCost: coins,
              );
              Navigator.of(ctx).pop();
              showAdminFeedback(context, 'Reward "$title" berhasil ditambahkan.');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminPalette.pine,
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan reward'),
          ),
        ],
      ),
    );
  }
}
