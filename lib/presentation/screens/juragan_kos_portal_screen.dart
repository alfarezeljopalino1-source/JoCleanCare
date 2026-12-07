import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../models/admin_models.dart';
import '../../services/admin_repository.dart';
import '../../services/auth_service.dart';

class JuraganKosPortalScreen extends StatefulWidget {
  const JuraganKosPortalScreen({super.key});

  @override
  State<JuraganKosPortalScreen> createState() => _JuraganKosPortalScreenState();
}

class _JuraganKosPortalScreenState extends State<JuraganKosPortalScreen> with SingleTickerProviderStateMixin {
  final AdminRepository _repo = AdminRepository();
  final AuthService _authService = AuthService();
  late TabController _tabController;
  int _bulkRoomCount = 10;
  DiyZone _selectedZone = DiyZone.sleman;
  final TextEditingController _propertyCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  DateTime _turnoverDate = DateTime.now().add(const Duration(days: 3));

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _propertyCtrl.dispose();
    _phoneCtrl.dispose();
    _tabController.dispose();
    super.dispose();
  }

  int get _bulkPriceTotal {
    // Normal price: Rp 45.000 / room
    int normal = _bulkRoomCount * 45000;
    // Bulk discount: 20% for 5-9 rooms, 25% for >= 10 rooms
    double discountRate = _bulkRoomCount >= 10 ? 0.25 : 0.20;
    return (normal * (1.0 - discountRate)).round();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: const Text(
          'Portal B2B Juragan Kos',
          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: AppColors.slate900),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.slate900),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF0F766E),
          unselectedLabelColor: AppColors.slate500,
          indicatorColor: const Color(0xFF0F766E),
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          tabs: const [
            Tab(text: 'Booking Massal'),
            Tab(text: 'Laporan Kerusakan'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildBulkBookingTab(),
          _buildMaintenanceTab(),
        ],
      ),
    );
  }

  Widget _buildBulkBookingTab() {
    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final bulkOrders = _repo.bulkOrders;
        final discountPct = _bulkRoomCount >= 10 ? 25 : 20;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          // Banner B2B
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F766E), Color(0xFF134E4A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.apartment_rounded, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Solusi Bersih Massal Kosan',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14.5),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Pembersihan serempak menjelang pergantian semester maba dengan armada resmi.',
                        style: TextStyle(color: Color(0xFFCCFBF1), fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Properti Aktif
          const Text('Nama Properti Kos / Asrama:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.slate800)),
          const SizedBox(height: 8),
          TextField(
            controller: _propertyCtrl,
            decoration: InputDecoration(
              hintText: 'Contoh: Kos Putra Sleman (12 Kamar)',
              prefixIcon: const Icon(Icons.business_rounded, color: Color(0xFF0F766E), size: 20),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.slate200),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<DiyZone>(
                  initialValue: _selectedZone,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Klaster Wilayah',
                    filled: true,
                    fillColor: Colors.white,
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.slate200),
                    ),
                  ),
                  items: DiyZone.values
                      .map((z) => DropdownMenuItem(value: z, child: Text(z.label)))
                      .toList(),
                  onChanged: (z) {
                    if (z != null) setState(() => _selectedZone = z);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'No. HP / WhatsApp',
                    hintText: '0812...',
                    filled: true,
                    fillColor: Colors.white,
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.slate200),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Pilih Jumlah Kamar Kos
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Jumlah Kamar Dibersihkan:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.slate800)),
              Text(
                '$_bulkRoomCount Kamar',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F766E)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [5, 10, 15, 20].map((count) {
              final isSelected = _bulkRoomCount == count;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: OutlinedButton(
                    onPressed: () => setState(() => _bulkRoomCount = count),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: isSelected ? const Color(0xFF0F766E) : Colors.white,
                      foregroundColor: isSelected ? Colors.white : AppColors.slate700,
                      side: BorderSide(color: isSelected ? const Color(0xFF0F766E) : AppColors.slate200),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    child: Text('$count Kamar', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),

          // Jadwal Turnover
          const Text('Tanggal Target Serah Terima:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.slate800)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.slate200),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded, size: 18, color: Color(0xFF0F766E)),
                    const SizedBox(width: 10),
                    Text(
                      '${_turnoverDate.day} ${_getMonthName(_turnoverDate.month)} ${_turnoverDate.year}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate900),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _turnoverDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 90)),
                    );
                    if (picked != null) setState(() => _turnoverDate = picked);
                  },
                  child: const Text('Ganti Tanggal', style: TextStyle(fontSize: 12, color: Color(0xFF0F766E))),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Ringkasan Harga B2B
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF86EFAC)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Tarif Normal ($_bulkRoomCount x Rp 45.000):', style: const TextStyle(fontSize: 12, color: AppColors.slate600)),
                    Text(
                      'Rp ${(_bulkRoomCount * 45000).toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}',
                      style: const TextStyle(fontSize: 12, color: AppColors.slate600, decoration: TextDecoration.lineThrough),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Diskon Korporasi / Juragan Kos ($discountPct%):', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF16A34A))),
                    Text(
                      '- Rp ${((_bulkRoomCount * 45000) - _bulkPriceTotal).toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF16A34A)),
                    ),
                  ],
                ),
                const Divider(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Pembayaran Massal:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                    Text(
                      'Rp ${_bulkPriceTotal.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF0F766E)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Tombol Ajukan Booking Massal
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                final propName = _propertyCtrl.text.trim();
                if (propName.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Masukkan nama properti kos terlebih dahulu.'),
                      backgroundColor: Color(0xFFDC2626),
                    ),
                  );
                  return;
                }
                final owner = _authService.currentUser?.displayName ?? 'Pemilik Properti';
                final dateStr =
                    '${_turnoverDate.year}-${_turnoverDate.month.toString().padLeft(2, '0')}-${_turnoverDate.day.toString().padLeft(2, '0')}';
                _repo.createBulkOrder(
                  propertyName: propName,
                  ownerName: owner,
                  ownerPhone: _phoneCtrl.text.trim().isEmpty ? '-' : _phoneCtrl.text.trim(),
                  zone: _selectedZone,
                  roomCount: _bulkRoomCount,
                  turnoverDate: dateStr,
                );
                _propertyCtrl.clear();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Pemesanan Massal $_bulkRoomCount Kamar untuk $propName diteruskan ke Admin!'),
                    backgroundColor: const Color(0xFF0F766E),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: const Text('Ajukan Booking Massal Sekarang', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            ),
          ),
          if (bulkOrders.isNotEmpty) ...[
            const SizedBox(height: 24),
            const Text(
              'Status Antrean Booking Massal Anda',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.slate800),
            ),
            const SizedBox(height: 10),
            for (final b in bulkOrders)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.slate200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${b.propertyName} (${b.roomCount} Kamar)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.slate900),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE6F4F1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            b.status.label,
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF0F766E)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${b.id} • ${b.zone.label} • Target: ${b.turnoverDate}',
                      style: const TextStyle(fontSize: 11, color: AppColors.slate500),
                    ),
                    if (b.assignedCleaners > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Alokasi Admin: ${b.assignedCleaners} Mitra Kebersihan',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF0F766E)),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ],
      ),
    );
      },
    );
  }

  Widget _buildMaintenanceTab() {
    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final incidents = _repo.incidents;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Insiden & Kerusakan Terdeteksi:',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.slate800),
                ),
                ElevatedButton.icon(
                  onPressed: () => _openReportIncidentDialog(context),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Lapor Baru', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (incidents.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.slate200),
                ),
                child: const Text(
                  'Belum ada laporan kerusakan fasilitas kamar kos. Klik "Lapor Baru" untuk mengirim laporan ke Admin.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.slate500),
                ),
              )
            else
              ...incidents.map((report) {
                final isUrgent = report.priority == 'Tinggi';

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.slate200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${report.propertyName} • ${report.room}',
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.slate900),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isUrgent ? const Color(0xFFFEE2E2) : const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Prioritas: ${report.priority}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: isUrgent ? const Color(0xFFDC2626) : const Color(0xFFD97706),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        report.issue,
                        style: const TextStyle(fontSize: 12.5, color: AppColors.slate700, height: 1.3),
                      ),
                      const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            report.reportedBy,
                            style: const TextStyle(fontSize: 11, color: AppColors.slate500),
                          ),
                          Text(
                            report.status.label,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF0F766E)),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  void _openReportIncidentDialog(BuildContext context) {
    final propCtrl = TextEditingController(text: _propertyCtrl.text.trim());
    final roomCtrl = TextEditingController();
    final issueCtrl = TextEditingController();
    String priority = 'Sedang';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Lapor Kerusakan Fasilitas', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: propCtrl,
                  decoration: const InputDecoration(labelText: 'Nama properti kos', isDense: true, border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: roomCtrl,
                  decoration: const InputDecoration(labelText: 'Nomor / nama kamar', isDense: true, border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: issueCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Deskripsi kerusakan', isDense: true, border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: priority,
                  decoration: const InputDecoration(labelText: 'Prioritas', isDense: true, border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'Normal', child: Text('Normal')),
                    DropdownMenuItem(value: 'Sedang', child: Text('Sedang')),
                    DropdownMenuItem(value: 'Tinggi', child: Text('Tinggi')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => priority = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () {
                if (propCtrl.text.trim().isEmpty || roomCtrl.text.trim().isEmpty || issueCtrl.text.trim().isEmpty) {
                  return;
                }
                _repo.createIncident(
                  propertyName: propCtrl.text.trim(),
                  room: roomCtrl.text.trim(),
                  issue: issueCtrl.text.trim(),
                  reportedBy: _authService.currentUser?.displayName ?? 'Pemilik Kos',
                  priority: priority,
                );
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Laporan kerusakan diteruskan ke Admin.'),
                    backgroundColor: Color(0xFF0F766E),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F766E), foregroundColor: Colors.white),
              child: const Text('Kirim Laporan'),
            ),
          ],
        ),
      ),
    );
  }

  String _getMonthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return months[(month - 1).clamp(0, 11)];
  }
}
