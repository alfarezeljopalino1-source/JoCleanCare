import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import '../../core/theme/app_colors.dart';
import '../../models/admin_models.dart';
import '../../models/app_user_model.dart';
import '../../services/auth_service.dart';
import '../widgets/joclean_logo.dart';
import 'admin_portal_screen.dart';
import 'cleaner_partner_mode_screen.dart';
import 'customer_home_screen.dart';

enum _AuthPortalMode { customer, partner }

class CustomerAuthScreen extends StatefulWidget {
  const CustomerAuthScreen({super.key});

  @override
  State<CustomerAuthScreen> createState() => _CustomerAuthScreenState();
}

class _CustomerAuthScreenState extends State<CustomerAuthScreen> {
  // --- Customer Sign-In & 2-Step Register Controllers ---
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _cityDetailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // --- Partner 2-Step Onboarding Controllers (GoPartner style) ---
  final TextEditingController _partnerNameController = TextEditingController();
  final TextEditingController _partnerEmailController = TextEditingController();
  final TextEditingController _partnerPhoneController = TextEditingController();
  final TextEditingController _partnerZoneDetailController = TextEditingController();
  final TextEditingController _partnerExpController = TextEditingController(text: '1');
  final TextEditingController _partnerPasswordController = TextEditingController();
  final TextEditingController _partnerKtpController = TextEditingController();
  final TextEditingController _partnerBankController = TextEditingController();

  final AuthService _authService = AuthService();

  _AuthPortalMode _portalMode = _AuthPortalMode.customer;
  bool _isRegister = false;
  int _customerStep = 0; // 0: Kontak & Keamanan, 1: Profil & Klaster DIY
  DiyZone _customerZone = DiyZone.sleman;
  bool _isPasswordVisible = false;

  int _partnerStep = 0; // 0: Identitas & Klaster, 1: Berkas KYC & Rekening
  DiyZone _partnerZone = DiyZone.sleman;
  String _partnerSpecialization = 'Mitra General & Deep Clean';
  bool _isPartnerPasswordVisible = false;
  bool _hasSkckDoc = true;
  bool _hasHealthDoc = true;
  bool _agreePartnerTerms = true;

  bool _isLoading = false;
  String? _errorMessage;
  String? _infoMessage;
  StreamSubscription<sb.AuthState>? _supabaseAuthSub;
  bool _navigatedByStream = false;

  static const List<String> _partnerSpecializations = [
    'Mitra General & Deep Clean',
    'Spesialis Kamar Mandi & Kerak',
    'Cuci AC, Kasur & Sofa',
    'Beres Kos & Pindahan',
  ];

  @override
  void initState() {
    super.initState();
    _supabaseAuthSub = _authService.supabaseAuthStateChanges.listen((state) async {
      if (_navigatedByStream || _isLoading) return;
      if (state.event == sb.AuthChangeEvent.signedIn && state.session != null) {
        _navigatedByStream = true;
        final user = await _authService.getCurrentAppUser();
        if (!mounted || user == null) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => _destinationForUser(role: user.role, email: user.email),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _supabaseAuthSub?.cancel();
    _identifierController.dispose();
    _phoneController.dispose();
    _fullNameController.dispose();
    _cityDetailController.dispose();
    _passwordController.dispose();
    _partnerNameController.dispose();
    _partnerEmailController.dispose();
    _partnerPhoneController.dispose();
    _partnerZoneDetailController.dispose();
    _partnerExpController.dispose();
    _partnerPasswordController.dispose();
    _partnerKtpController.dispose();
    _partnerBankController.dispose();
    super.dispose();
  }

  void _clearBanners() {
    if (_errorMessage != null || _infoMessage != null) {
      setState(() {
        _errorMessage = null;
        _infoMessage = null;
      });
    }
  }

  void _showError(String message) {
    setState(() {
      _infoMessage = null;
      _errorMessage = message;
    });
  }

  void _showInfo(String message) {
    setState(() {
      _errorMessage = null;
      _infoMessage = message;
    });
  }

  bool _looksLikePhone(String text) {
    final clean = text.trim();
    if (clean.isEmpty || clean.contains('@')) return false;
    return RegExp(r'^[\d\s+\-]+$').hasMatch(clean);
  }

  int _passwordStrength(String pass) {
    if (pass.isEmpty) return 0;
    int score = 0;
    if (pass.length >= 6) score++;
    if (pass.length >= 8 && RegExp(r'\d').hasMatch(pass)) score++;
    if (pass.length >= 8 && RegExp(r'[A-Z!@#\$%^&*(),.?":{}|<>]').hasMatch(pass)) {
      score++;
    }
    return score;
  }

  // --- ACTIONS: CUSTOMER LOGIN & 2-STEP REGISTER ---

  Future<void> _handleCustomerSignIn() async {
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text.trim();
    _clearBanners();

    if (identifier.isEmpty) {
      _showError('Masukkan Nomor HP (+62 / 08) atau Email terdaftar terlebih dahulu.');
      return;
    }
    if (password.isEmpty) {
      _showError('Masukkan kata sandi akun Anda.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final authenticatedUser = await _authService.signInWithIdentifierAndPassword(
        identifier: identifier,
        password: password,
      );
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('has_read_notif_${authenticatedUser.uid}', true);
      } catch (_) {}
      if (!mounted) return;
      final effectiveEmail = authenticatedUser.email.isNotEmpty
          ? authenticatedUser.email
          : identifier;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => _destinationForUser(
            role: authenticatedUser.role,
            email: effectiveEmail,
          ),
        ),
      );
    } catch (e) {
      _handleAuthException(e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _advanceCustomerToStep2() {
    _clearBanners();
    final rawPhone = _phoneController.text.trim();
    final digits = rawPhone.replaceAll(RegExp(r'\D'), '');
    final email = _identifierController.text.trim();
    final password = _passwordController.text.trim();

    if (digits.length < 8) {
      _showError('Masukkan nomor HP / WhatsApp aktif minimal 8 digit (contoh: 81234567890).');
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      _showError('Masukkan alamat email aktif yang valid untuk bukti pembayaran.');
      return;
    }
    if (password.length < 6) {
      _showError('Buat kata sandi minimal 6 karakter demi keamanan akun Anda.');
      return;
    }
    setState(() => _customerStep = 1);
  }

  Future<void> _handleCustomerRegisterSubmit() async {
    _clearBanners();
    final fullName = _fullNameController.text.trim();
    final email = _identifierController.text.trim().toLowerCase();
    final phone = _phoneController.text.trim();
    final detail = _cityDetailController.text.trim();
    final password = _passwordController.text.trim();

    if (fullName.isEmpty) {
      _showError('Masukkan nama lengkap Anda terlebih dahulu.');
      return;
    }

    final cityLabel = detail.isEmpty
        ? _customerZone.label
        : '${_customerZone.label} • $detail';

    setState(() => _isLoading = true);
    try {
      final newUser = await _authService.registerWithEmailAndPassword(
        fullName: fullName,
        email: email,
        phoneNumber: phone,
        city: cityLabel,
        password: password,
      );
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('is_new_user_${newUser.uid}', true);
      } catch (_) {}
      if (!mounted) return;
      final effectiveEmail = newUser.email.isNotEmpty ? newUser.email : email;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => _destinationForUser(
            role: newUser.role,
            email: effectiveEmail,
          ),
        ),
      );
    } catch (e) {
      _handleAuthException(e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleAuth() async {
    _clearBanners();
    setState(() => _isLoading = true);
    try {
      final loggedInUser = await _authService.signInWithGoogle();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => _destinationForUser(
            role: loggedInUser.role,
            email: loggedInUser.email,
          ),
        ),
      );
    } catch (e) {
      final errStr = e.toString();
      if (!errStr.contains('dibatalkan')) {
        _showError('Gagal masuk dengan Google: ${errStr.replaceAll('Exception: ', '')}');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- ACTIONS: PARTNER 2-STEP ONBOARDING (GOPARTNER) ---

  void _advancePartnerToStep2() {
    _clearBanners();
    final name = _partnerNameController.text.trim();
    final email = _partnerEmailController.text.trim().toLowerCase();
    final phoneDigits = _partnerPhoneController.text.replaceAll(RegExp(r'\D'), '');
    final password = _partnerPasswordController.text.trim();

    if (name.length < 3) {
      _showError('Nama lengkap sesuai e-KTP wajib diisi minimal 3 huruf.');
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      _showError('Masukkan email aktif yang akan dipakai masuk ke Portal Pekerja.');
      return;
    }
    if (AuthService.isAdminEmail(email)) {
      _showError('Email Admin Utama tidak dapat digunakan untuk pendaftaran Mitra.');
      return;
    }
    if (phoneDigits.length < 8) {
      _showError('Masukkan nomor WhatsApp aktif minimal 8 digit untuk koordinasi tugas.');
      return;
    }
    if (password.length < 6) {
      _showError('Buat kata sandi Portal Pekerja minimal 6 karakter.');
      return;
    }

    setState(() => _partnerStep = 1);
  }

  Future<void> _handlePartnerSubmit() async {
    _clearBanners();
    final ktpDigits = _partnerKtpController.text.replaceAll(RegExp(r'\D'), '');
    final bank = _partnerBankController.text.trim();
    final exp = int.tryParse(_partnerExpController.text.trim()) ?? 1;

    if (ktpDigits.length < 8) {
      _showError('Masukkan nomor NIK e-KTP yang valid untuk pencocokan KYC Admin.');
      return;
    }
    if (bank.length < 5) {
      _showError('Isi nama bank/e-wallet dan nomor rekening payout penghasilan Anda.');
      return;
    }
    if (!_agreePartnerTerms) {
      _showError('Centang persetujuan SOP layanan dan garansi 24 jam JoCleanCare.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final partner = await _authService.registerPartnerApplicant(
        fullName: _partnerNameController.text.trim(),
        email: _partnerEmailController.text.trim(),
        phoneNumber: _partnerPhoneController.text.trim(),
        subCluster: _partnerZone,
        zoneDetail: _partnerZoneDetailController.text.trim(),
        specialization: _partnerSpecialization,
        bankAccount: bank,
        experienceYears: exp,
        hasSkckDoc: _hasSkckDoc,
        hasHealthDoc: _hasHealthDoc,
        ktpNumber: ktpDigits,
        password: _partnerPasswordController.text.trim(),
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CleanerPartnerModeScreen(
            currentUserEmailOverride:
                !_authService.hasActiveCloudSession ? partner.email : null,
          ),
        ),
      );
    } catch (e) {
      _handleAuthException(e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- ACTIONS: FORGOT PASSWORD ---

  Future<void> _openForgotPasswordDialog() async {
    final resetCtrl = TextEditingController(text: _identifierController.text.trim());
    String? dialogError;
    bool sending = false;

    final sentEmail = await showDialog<String?>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: const Text(
            'Reset Kata Sandi',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Masukkan Email atau Nomor HP terdaftar. Kami akan mengirimkan tautan atur ulang sandi ke email akun Anda.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF475569), height: 1.4),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: resetCtrl,
                  decoration: _fieldDecoration(
                    hint: '0812xxxx atau email@domain.com',
                    prefixIcon: const Icon(Icons.mark_email_read_outlined, size: 18),
                  ),
                ),
                if (dialogError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    dialogError!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFFDC2626),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: sending ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              onPressed: sending
                  ? null
                  : () async {
                      final val = resetCtrl.text.trim();
                      if (val.isEmpty) {
                        setDialogState(
                          () => dialogError = 'Masukkan email atau nomor HP terlebih dahulu.',
                        );
                        return;
                      }
                      setDialogState(() {
                        sending = true;
                        dialogError = null;
                      });
                      try {
                        final target = await _authService.sendPasswordReset(val);
                        if (ctx.mounted) Navigator.of(ctx).pop(target);
                      } catch (e) {
                        setDialogState(() {
                          sending = false;
                          dialogError = e.toString().replaceAll('Exception: ', '');
                        });
                      }
                    },
              child: sending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Kirim Tautan'),
            ),
          ],
        ),
      ),
    );
    resetCtrl.dispose();

    if (sentEmail != null && mounted) {
      _showInfo(
        'Tautan reset kata sandi telah dikirim ke $sentEmail. Cek kotak masuk atau folder spam Anda.',
      );
    }
  }

  void _handleAuthException(dynamic error) {
    final raw = error.toString().replaceAll('Exception: ', '');
    final errStr = raw.toLowerCase();

    if (errStr.contains('user-not-found') ||
        errStr.contains('wrong-password') ||
        errStr.contains('invalid-credential') ||
        errStr.contains('invalid-login-credentials')) {
      _showError('Email / nomor HP atau kata sandi salah. Periksa kembali atau klik Lupa sandi.');
    } else if (errStr.contains('invalid-email')) {
      _showError('Format email tidak valid. Pastikan penulisannya benar (contoh: nama@email.com).');
    } else if (errStr.contains('email-already-in-use')) {
      _showError('Email ini sudah terdaftar sebelumnya. Silakan langsung masuk ke akun Anda.');
    } else if (errStr.contains('weak-password')) {
      _showError('Kata sandi terlalu lemah. Gunakan minimal 6 karakter kombinasi huruf & angka.');
    } else if (errStr.contains('network-request-failed')) {
      _showError('Koneksi internet bermasalah. Periksa jaringan Anda dan coba lagi.');
    } else if (errStr.contains('too-many-requests')) {
      _showError('Terlalu banyak percobaan gagal. Mohon tunggu beberapa saat sebelum mencoba lagi.');
    } else if (raw.isNotEmpty) {
      _showError(raw);
    } else {
      _showError('Terjadi kendala saat memproses akun. Silakan coba beberapa saat lagi.');
    }
  }

  Widget _destinationForUser({
    required UserRole role,
    required String? email,
  }) {
    final offlineEmailOverride = !_authService.hasActiveCloudSession ? email : null;
    if (role == UserRole.admin && AuthService.isAdminEmail(email)) {
      return AdminPortalScreen(currentUserEmailOverride: offlineEmailOverride);
    }
    if (role == UserRole.cleaner) {
      return CleanerPartnerModeScreen(currentUserEmailOverride: offlineEmailOverride);
    }
    return CustomerHomeScreen(currentUserEmailOverride: offlineEmailOverride);
  }

  // --- SHARED FORM HELPERS ---

  InputDecoration _fieldDecoration({
    required String hint,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 13,
        color: Color(0xFF94A3B8),
        fontWeight: FontWeight.w400,
      ),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF0F766E), width: 1.5),
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: Color(0xFF1E293B),
        letterSpacing: -0.2,
      ),
    );
  }

  Widget _buildPhonePrefixField({
    required TextEditingController controller,
    required String hint,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
              borderRadius: BorderRadius.horizontal(left: Radius.circular(7)),
              border: Border(right: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: const Text(
              '🇮🇩 +62',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.phone,
              style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepperBar({
    required int currentStep,
    required String step1Title,
    required String step2Title,
  }) {
    Widget pill(int idx, String title) {
      final isActive = currentStep == idx;
      final isDone = currentStep > idx;
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: isActive
                ? const Color(0xFFF0FDFA)
                : isDone
                    ? const Color(0xFFECFDF5)
                    : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isActive || isDone
                  ? const Color(0xFF0F766E)
                  : const Color(0xFFE2E8F0),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isActive || isDone
                      ? const Color(0xFF0F766E)
                      : const Color(0xFFCBD5E1),
                  shape: BoxShape.circle,
                ),
                child: isDone
                    ? const Icon(Icons.check_rounded, size: 13, color: Colors.white)
                    : Text(
                        '${idx + 1}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isActive || isDone ? FontWeight.w700 : FontWeight.w500,
                    color: isActive || isDone
                        ? const Color(0xFF0F766E)
                        : const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        pill(0, step1Title),
        const SizedBox(width: 8),
        pill(1, step2Title),
      ],
    );
  }

  Widget _buildZoneGrid({
    required DiyZone selected,
    required ValueChanged<DiyZone> onSelect,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: DiyZone.values.map((zone) {
        final isSelected = selected == zone;
        return InkWell(
          onTap: () => onSelect(zone),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFFF0FDFA) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected ? const Color(0xFF0F766E) : const Color(0xFFE2E8F0),
                width: isSelected ? 1.4 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                  size: 14,
                  color: isSelected ? const Color(0xFF0F766E) : const Color(0xFF94A3B8),
                ),
                const SizedBox(width: 6),
                Text(
                  zone.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? const Color(0xFF0F766E) : const Color(0xFF334155),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildGoogleButton(String label) {
    return SizedBox(
      height: 46,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFFCBD5E1)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
        onPressed: _isLoading ? null : _handleGoogleAuth,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: const Text(
                'G',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 768;

    return Scaffold(
      backgroundColor: isDesktop ? const Color(0xFFF1F5F9) : AppColors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? 0 : 20,
              vertical: isDesktop ? 36 : 16,
            ),
            child: Center(
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxWidth: 440),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: isDesktop ? BorderRadius.circular(20) : BorderRadius.zero,
                  border: isDesktop ? Border.all(color: const Color(0xFFE2E8F0)) : null,
                  boxShadow: isDesktop
                      ? const [
                          BoxShadow(
                            color: Color(0x0A0F172A),
                            blurRadius: 24,
                            offset: Offset(0, 10),
                          ),
                        ]
                      : null,
                ),
                padding: EdgeInsets.all(isDesktop ? 30 : 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Brand Header
                    Row(
                      children: [
                        const JoCleanLogo(size: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'JoCleanCare',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              Text(
                                'Platform Kebersihan Hunian & Bisnis Terpercaya',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // Portal Role Switcher: Customer vs Daftar Mitra (ala Gojek / GoPartner)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _portalMode = _AuthPortalMode.customer;
                                  _errorMessage = null;
                                  _infoMessage = null;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 9),
                                decoration: BoxDecoration(
                                  color: _portalMode == _AuthPortalMode.customer
                                      ? Colors.white
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(7),
                                  border: _portalMode == _AuthPortalMode.customer
                                      ? Border.all(color: const Color(0xFFCBD5E1), width: 0.8)
                                      : null,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.home_repair_service_outlined,
                                      size: 15,
                                      color: _portalMode == _AuthPortalMode.customer
                                          ? const Color(0xFF0F766E)
                                          : const Color(0xFF64748B),
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'Pelanggan',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: _portalMode == _AuthPortalMode.customer
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: _portalMode == _AuthPortalMode.customer
                                              ? const Color(0xFF0F172A)
                                              : const Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _portalMode = _AuthPortalMode.partner;
                                  _errorMessage = null;
                                  _infoMessage = null;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 9),
                                decoration: BoxDecoration(
                                  color: _portalMode == _AuthPortalMode.partner
                                      ? Colors.white
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(7),
                                  border: _portalMode == _AuthPortalMode.partner
                                      ? Border.all(color: const Color(0xFFCBD5E1), width: 0.8)
                                      : null,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.badge_outlined,
                                      size: 15,
                                      color: _portalMode == _AuthPortalMode.partner
                                          ? const Color(0xFF0F766E)
                                          : const Color(0xFF64748B),
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'Daftar Mitra',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: _portalMode == _AuthPortalMode.partner
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: _portalMode == _AuthPortalMode.partner
                                              ? const Color(0xFF0F172A)
                                              : const Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    if (_portalMode == _AuthPortalMode.customer)
                      ..._buildCustomerSection()
                    else
                      ..._buildPartnerSection(),

                    const SizedBox(height: 16),

                    // Error & Info Inline Banners
                    if (_errorMessage != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFFCA5A5)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 1),
                              child: Icon(Icons.info_outline_rounded, color: Color(0xFFDC2626), size: 18),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF991B1B),
                                  height: 1.35,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: _clearBanners,
                              child: const Icon(Icons.close_rounded, size: 16, color: Color(0xFF991B1B)),
                            ),
                          ],
                        ),
                      ),

                    if (_infoMessage != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFA7F3D0)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF0F766E), size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _infoMessage!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF065F46),
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Security Footer
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.shield_outlined, size: 16, color: Color(0xFF0F766E)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _portalMode == _AuthPortalMode.partner
                                  ? 'Setiap pendaftar mitra melewati verifikasi identitas dan dokumen resmi demi menjaga keamanan layanan pelanggan.'
                                  : 'Keamanan data dan alamat Anda terjamin. Sistem terenkripsi melindungi privasi informasi di setiap transaksi.',
                              style: TextStyle(
                                fontSize: 11,
                                height: 1.4,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ==================== CUSTOMER 1-PINTU & 2-STEP FLOW ====================

  List<Widget> _buildCustomerSection() {
    return [
      Text(
        _isRegister ? 'Buat Akun JoCleanCare' : 'Selamat Datang Kembali',
        style: const TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
          color: Color(0xFF0F172A),
        ),
      ),
      const SizedBox(height: 4),
      Text(
        _isRegister
            ? 'Daftarkan akun Anda dalam dua langkah singkat untuk memesan layanan kebersihan profesional.'
            : 'Masuk dengan nomor ponsel, email, atau akun Google untuk mengelola pesanan dan jadwal Anda.',
        style: TextStyle(
          fontSize: 12.5,
          height: 1.45,
          color: Colors.grey.shade700,
        ),
      ),
      const SizedBox(height: 16),

      // Masuk / Daftar Mode Switcher
      Row(
        children: [
          _buildSubModeChip(
            label: 'Masuk',
            selected: !_isRegister,
            onTap: () {
              setState(() {
                _isRegister = false;
                _customerStep = 0;
                _clearBanners();
              });
            },
          ),
          const SizedBox(width: 8),
          _buildSubModeChip(
            label: 'Daftar',
            selected: _isRegister,
            onTap: () {
              setState(() {
                _isRegister = true;
                _customerStep = 0;
                _clearBanners();
              });
            },
          ),
        ],
      ),
      const SizedBox(height: 18),

      if (!_isRegister) ..._buildCustomerSignInFields() else ..._buildCustomerRegisterSteps(),
    ];
  }

  Widget _buildSubModeChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF0F766E) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? const Color(0xFF0F766E) : const Color(0xFFE2E8F0),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : const Color(0xFF475569),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildCustomerSignInFields() {
    final looksPhone = _looksLikePhone(_identifierController.text);
    return [
      _fieldLabel('Email atau Nomor Ponsel'),
      const SizedBox(height: 6),
      TextField(
        controller: _identifierController,
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
        decoration: _fieldDecoration(
          hint: 'Contoh: 081234567890 atau nama@email.com',
          prefixIcon: looksPhone
              ? Container(
                  width: 56,
                  alignment: Alignment.center,
                  child: const Text(
                    '🇮🇩 +62',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F766E),
                    ),
                  ),
                )
              : Icon(Icons.alternate_email_rounded, size: 18, color: Colors.grey.shade500),
        ),
      ),
      const SizedBox(height: 14),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _fieldLabel('Kata Sandi'),
          InkWell(
            onTap: _openForgotPasswordDialog,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 2, horizontal: 4),
              child: Text(
                'Lupa sandi?',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F766E),
                ),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      TextField(
        controller: _passwordController,
        obscureText: !_isPasswordVisible,
        style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
        decoration: _fieldDecoration(
          hint: 'Masukkan kata sandi akun',
          prefixIcon: Icon(Icons.key_rounded, size: 18, color: Colors.grey.shade500),
          suffixIcon: IconButton(
            icon: Icon(
              _isPasswordVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              size: 18,
              color: Colors.grey.shade500,
            ),
            onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
          ),
        ),
      ),
      const SizedBox(height: 18),
      SizedBox(
        height: 48,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0F766E),
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: _isLoading ? null : _handleCustomerSignIn,
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Masuk', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        ),
      ),
      const SizedBox(height: 12),
      _buildGoogleButton('Lanjutkan dengan Google'),
    ];
  }

  List<Widget> _buildCustomerRegisterSteps() {
    final strength = _passwordStrength(_passwordController.text);
    final strengthColor = strength >= 3
        ? const Color(0xFF15803D)
        : strength == 2
            ? const Color(0xFF0F766E)
            : const Color(0xFFD97706);

    return [
      _buildStepperBar(
        currentStep: _customerStep,
        step1Title: 'Kontak & Sandi',
        step2Title: 'Profil & Klaster',
      ),
      const SizedBox(height: 18),

      if (_customerStep == 0) ...[
        _fieldLabel('Nomor WhatsApp / HP Aktif'),
        const SizedBox(height: 6),
        _buildPhonePrefixField(
          controller: _phoneController,
          hint: '812-3456-7890',
        ),
        const SizedBox(height: 12),
        _fieldLabel('Alamat Email Aktif'),
        const SizedBox(height: 6),
        TextField(
          controller: _identifierController,
          keyboardType: TextInputType.emailAddress,
          style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
          decoration: _fieldDecoration(
            hint: 'nama@email.com (untuk nota & login 1-pintu)',
            prefixIcon: Icon(Icons.mail_outline_rounded, size: 18, color: Colors.grey.shade500),
          ),
        ),
        const SizedBox(height: 12),
        _fieldLabel('Buat Kata Sandi'),
        const SizedBox(height: 6),
        TextField(
          controller: _passwordController,
          obscureText: !_isPasswordVisible,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
          decoration: _fieldDecoration(
            hint: 'Minimal 6 karakter',
            prefixIcon: Icon(Icons.lock_outline_rounded, size: 18, color: Colors.grey.shade500),
            suffixIcon: IconButton(
              icon: Icon(
                _isPasswordVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                size: 18,
                color: Colors.grey.shade500,
              ),
              onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
            ),
          ),
        ),
        if (_passwordController.text.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              for (int i = 0; i < 3; i++)
                Expanded(
                  child: Container(
                    height: 3.5,
                    margin: EdgeInsets.only(right: i < 2 ? 4 : 0),
                    decoration: BoxDecoration(
                      color: i < strength ? strengthColor : const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              const SizedBox(width: 8),
              Text(
                strength >= 3 ? 'Kuat' : (strength == 2 ? 'Sedang' : 'Min. 6 kar'),
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: strengthColor),
              ),
            ],
          ),
        ],
        const SizedBox(height: 18),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: _isLoading ? null : _advanceCustomerToStep2,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.arrow_forward_rounded, size: 17),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Lanjut Langkah 2',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildGoogleButton('Daftar dengan Google'),
      ] else ...[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDFA),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF99F6E4)),
          ),
          child: Row(
            children: [
              const Icon(Icons.verified_user_outlined, size: 16, color: Color(0xFF0F766E)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${AuthService.formatPhoneE164Id(_phoneController.text)} • ${_identifierController.text.trim()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F766E),
                  ),
                ),
              ),
              InkWell(
                onTap: () => setState(() => _customerStep = 0),
                child: const Text(
                  'Ubah',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F766E),
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _fieldLabel('Nama Lengkap'),
        const SizedBox(height: 6),
        TextField(
          controller: _fullNameController,
          style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
          decoration: _fieldDecoration(
            hint: 'Nama panggilan / lengkap Anda',
            prefixIcon: Icon(Icons.person_outline_rounded, size: 18, color: Colors.grey.shade500),
          ),
        ),
        const SizedBox(height: 14),
        _fieldLabel('Pilih Klaster Layanan Utama (DIY)'),
        const SizedBox(height: 8),
        _buildZoneGrid(
          selected: _customerZone,
          onSelect: (z) => setState(() => _customerZone = z),
        ),
        const SizedBox(height: 12),
        _fieldLabel('Detail Kecamatan / Area (Opsional)'),
        const SizedBox(height: 6),
        TextField(
          controller: _cityDetailController,
          style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
          decoration: _fieldDecoration(
            hint: 'Misal: Pogung, Sinduadi / Seturan',
            prefixIcon: Icon(Icons.place_outlined, size: 18, color: Colors.grey.shade500),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            OutlinedButton(
              onPressed: _isLoading ? null : () => setState(() => _customerStep = 0),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Kembali', style: TextStyle(color: Color(0xFF334155), fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: _isLoading ? null : _handleCustomerRegisterSubmit,
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text(
                          'Buat Akun & Mulai',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ),
          ],
        ),
      ],
    ];
  }

  // ==================== PARTNER 2-STEP GOPARTNER KYC FLOW ====================

  List<Widget> _buildPartnerSection() {
    return [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDFA),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF99F6E4)),
        ),
        child: const Row(
          children: [
            Icon(Icons.verified_outlined, size: 14, color: Color(0xFF0F766E)),
            SizedBox(width: 6),
            Flexible(
              child: Text(
                'Program Kemitraan Resmi JoCleanCare',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F766E),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      const Text(
        'Bergabung sebagai Mitra Profesional',
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: Color(0xFF0F172A),
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'Lengkapi profil dan berkas verifikasi. Akun aktif setelah disetujui oleh tim operasional kami.',
        style: TextStyle(fontSize: 12.5, height: 1.4, color: Colors.grey.shade700),
      ),
      const SizedBox(height: 16),

      _buildStepperBar(
        currentStep: _partnerStep,
        step1Title: 'Identitas & Klaster',
        step2Title: 'Berkas KYC & Payout',
      ),
      const SizedBox(height: 16),

      if (_partnerStep == 0) ...[
        _fieldLabel('Nama Lengkap (sesuai e-KTP)'),
        const SizedBox(height: 6),
        TextField(
          controller: _partnerNameController,
          style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
          decoration: _fieldDecoration(
            hint: 'Contoh: Budi Santoso',
            prefixIcon: Icon(Icons.person_outline_rounded, size: 18, color: Colors.grey.shade500),
          ),
        ),
        const SizedBox(height: 12),
        _fieldLabel('Nomor WhatsApp Aktif'),
        const SizedBox(height: 6),
        _buildPhonePrefixField(
          controller: _partnerPhoneController,
          hint: '812-xxxx-xxxx',
        ),
        const SizedBox(height: 12),
        _fieldLabel('Email Login Portal Pekerja'),
        const SizedBox(height: 6),
        TextField(
          controller: _partnerEmailController,
          keyboardType: TextInputType.emailAddress,
          style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
          decoration: _fieldDecoration(
            hint: 'mitra.anda@gmail.com',
            prefixIcon: Icon(Icons.mail_outline_rounded, size: 18, color: Colors.grey.shade500),
          ),
        ),
        const SizedBox(height: 12),
        _fieldLabel('Klaster Operasi Pilihan'),
        const SizedBox(height: 8),
        _buildZoneGrid(
          selected: _partnerZone,
          onSelect: (z) => setState(() => _partnerZone = z),
        ),
        const SizedBox(height: 12),
        _fieldLabel('Kecamatan / Area Domisili'),
        const SizedBox(height: 6),
        TextField(
          controller: _partnerZoneDetailController,
          style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
          decoration: _fieldDecoration(
            hint: 'Misal: Depok / Seturan, Sleman',
            prefixIcon: Icon(Icons.location_on_outlined, size: 18, color: Colors.grey.shade500),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel('Keahlian Layanan'),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _partnerSpecialization,
                    isExpanded: true,
                    decoration: _fieldDecoration(hint: 'Pilih keahlian'),
                    items: _partnerSpecializations
                        .map(
                          (s) => DropdownMenuItem(
                            value: s,
                            child: Text(s, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _partnerSpecialization = v);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel('Pengalaman (thn)'),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _partnerExpController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
                    decoration: _fieldDecoration(hint: '1'),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _fieldLabel('Kata Sandi Portal Pekerja'),
        const SizedBox(height: 6),
        TextField(
          controller: _partnerPasswordController,
          obscureText: !_isPartnerPasswordVisible,
          style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
          decoration: _fieldDecoration(
            hint: 'Minimal 6 karakter',
            prefixIcon: Icon(Icons.lock_outline_rounded, size: 18, color: Colors.grey.shade500),
            suffixIcon: IconButton(
              icon: Icon(
                _isPartnerPasswordVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                size: 18,
                color: Colors.grey.shade500,
              ),
              onPressed: () =>
                  setState(() => _isPartnerPasswordVisible = !_isPartnerPasswordVisible),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: _isLoading ? null : _advancePartnerToStep2,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.arrow_forward_rounded, size: 17),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Lanjut Berkas KYC (Tahap 2/2)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      ] else ...[
        _fieldLabel('Nomor NIK e-KTP'),
        const SizedBox(height: 6),
        TextField(
          controller: _partnerKtpController,
          keyboardType: TextInputType.number,
          style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
          decoration: _fieldDecoration(
            hint: '16 digit NIK e-KTP (contoh: 3404xxxxxxxxxxxx)',
            prefixIcon: Icon(Icons.credit_card_outlined, size: 18, color: Colors.grey.shade500),
          ),
        ),
        const SizedBox(height: 12),
        _fieldLabel('Bank / E-Wallet & No. Rekening Payout'),
        const SizedBox(height: 6),
        TextField(
          controller: _partnerBankController,
          style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
          decoration: _fieldDecoration(
            hint: 'Contoh: BCA 8810xxxxxx a.n. Budi',
            prefixIcon: Icon(Icons.account_balance_outlined, size: 18, color: Colors.grey.shade500),
          ),
        ),
        const SizedBox(height: 12),
        _fieldLabel('Kesiapan Dokumen KYC'),
        const SizedBox(height: 6),
        Material(
          color: const Color(0xFFF8FAFC),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              CheckboxListTile(
                dense: true,
                value: _hasSkckDoc,
                activeColor: const Color(0xFF0F766E),
                onChanged: (v) => setState(() => _hasSkckDoc = v ?? false),
                title: const Text(
                  'SKCK Kepolisian aktif siap diperiksa Admin',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              CheckboxListTile(
                dense: true,
                value: _hasHealthDoc,
                activeColor: const Color(0xFF0F766E),
                onChanged: (v) => setState(() => _hasHealthDoc = v ?? false),
                title: const Text(
                  'Surat Keterangan Sehat siap diverifikasi',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              CheckboxListTile(
                dense: true,
                value: _agreePartnerTerms,
                activeColor: const Color(0xFF0F766E),
                onChanged: (v) => setState(() => _agreePartnerTerms = v ?? false),
                title: const Text(
                  'Saya patuh pada SOP & garansi kebersihan 24 jam JoCleanCare',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.hourglass_top_rounded, size: 16, color: Color(0xFFB45309)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Setelah formulir dikirim, tim kami akan meninjau kelengkapan dokumen Anda sebelum akun diaktifkan untuk menerima pesanan.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF92400E),
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            OutlinedButton(
              onPressed: _isLoading ? null : () => setState(() => _partnerStep = 0),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Kembali', style: TextStyle(color: Color(0xFF334155), fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: _isLoading ? null : _handlePartnerSubmit,
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text(
                          'Kirim Pendaftaran Mitra',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ),
          ],
        ),
      ],
    ];
  }
}
