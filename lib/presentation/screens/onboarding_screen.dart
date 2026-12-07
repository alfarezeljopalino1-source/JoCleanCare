import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../widgets/joclean_logo.dart';
import 'customer_auth_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_OnboardingItem> _slides = const [
    _OnboardingItem(
      badgeText: 'INSTANT & ON-DEMAND',
      badgeIcon: Icons.bolt_rounded,
      title: 'Pesan Cepat, Bebas Ribet Kapan Saja',
      description:
          'Butuh cuci AC, sedot tungau kasur, cuci sepatu, atau deep cleaning rumah? Dapatkan layanan profesional terbaik dalam hitungan menit.',
      themeColor: AppColors.brandPrimary,
      cardType: _CardVisualType.services,
    ),
    _OnboardingItem(
      badgeText: 'TERVERIFIKASI & HIGIENIS',
      badgeIcon: Icons.verified_user_rounded,
      title: 'Mitra Terlatih Standar Kebersihan Pro',
      description:
          'Seluruh mitra cleaner JoCleanCare melalui seleksi ketat, verifikasi identitas resmi, dan pelatihan SOP disinfeksi higienis berstandar rumah sakit.',
      themeColor: Color(0xFF0284C7), // Sky Blue Accent
      cardType: _CardVisualType.mitra,
    ),
    _OnboardingItem(
      badgeText: '100% GARANSI KEPUASAN',
      badgeIcon: Icons.verified_rounded,
      title: 'Harga Transparan & Garansi Kinclong',
      description:
          'Biaya pasti di depan tanpa biaya tersembunyi. Lacak kedatangan mitra secara real-time. Jika belum bersih tuntas, kami bersihkan ulang tanpa biaya!',
      themeColor: Color(0xFF0F766E), // Deep Teal
      cardType: _CardVisualType.guarantee,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seen_onboarding', true);

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const CustomerAuthScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  void _nextPage() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _prevPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isTablet = size.width >= 600;
    // Pada tablet dibuat proporsional max 440px agar tampil seperti preview mobile elegan
    final double maxContentWidth = isTablet ? 440 : double.infinity;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxContentWidth),
            child: Column(
              children: [
                // 1. TOP BAR (Logo Brand & Tombol Lewati)
                _buildTopBar(isTablet),

                // 2. CAROUSEL AREA (PageView with Custom Compact Visual Cards)
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (index) {
                      setState(() {
                        _currentPage = index;
                      });
                    },
                    itemBuilder: (context, index) {
                      return _buildSlideContent(
                        item: _slides[index],
                        isTablet: isTablet,
                        screenHeight: size.height,
                      );
                    },
                  ),
                ),

                // 3. BOTTOM BAR (Indicators + Responsive Action Buttons)
                _buildBottomNavigation(isTablet),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(bool isTablet) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isTablet ? 24 : 16,
        vertical: 8,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Logo & Nama Brand Compact
          Row(
            children: [
              const JoCleanLogo(size: 26),
              const SizedBox(width: 8),
              RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontSize: isTablet ? 15 : 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.slate900,
                    letterSpacing: -0.3,
                  ),
                  children: const [
                    TextSpan(text: 'JoClean'),
                    TextSpan(
                      text: 'Care',
                      style: TextStyle(
                        color: AppColors.brandPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Tombol Lewati / Skip (Aesthetic Compact Pill)
          TextButton(
            onPressed: _completeOnboarding,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              backgroundColor: AppColors.slate100,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: AppColors.slate200, width: 0.8),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Lewati',
                  style: TextStyle(
                    fontSize: isTablet ? 11.5 : 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.slate600,
                  ),
                ),
                const SizedBox(width: 3),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 9.5,
                  color: AppColors.slate500,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlideContent({
    required _OnboardingItem item,
    required bool isTablet,
    required double screenHeight,
  }) {
    // Sizing terukur dan tidak bulky
    final double illustrationHeight = isTablet ? 205.0 : 170.0;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.symmetric(
        horizontal: isTablet ? 28 : 20,
      ),
      child: Column(
        children: [
          const SizedBox(height: 6),

          // A. Custom Visual Mockup Card (Ukuran Pas & Rapih)
          SizedBox(
            height: illustrationHeight,
            width: double.infinity,
            child: _buildVisualIllustration(item.cardType, isTablet),
          ),

          const SizedBox(height: 14),

          // B. Badge Kategori Minimalis
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: item.themeColor.withOpacity(0.09),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: item.themeColor.withOpacity(0.25),
                width: 0.9,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(item.badgeIcon, size: 12, color: item.themeColor),
                const SizedBox(width: 5),
                Text(
                  item.badgeText,
                  style: TextStyle(
                    fontSize: isTablet ? 10.5 : 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: item.themeColor,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // C. Headline / Title
          Text(
            item.title,
            textAlign: TextAlign.center,
            style: AppTypography.displayMedium.copyWith(
              fontSize: isTablet ? 19 : 17,
              fontWeight: FontWeight.w800,
              color: AppColors.slate900,
              height: 1.25,
              letterSpacing: -0.3,
            ),
          ),

          const SizedBox(height: 6),

          // D. Subtitle / Description
          Text(
            item.description,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              fontSize: isTablet ? 12.5 : 11.5,
              color: AppColors.slate600,
              height: 1.42,
            ),
          ),

          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // ================= 3 BESPOKE CUSTOM ILLUSTRATION CARDS =================

  Widget _buildVisualIllustration(_CardVisualType type, bool isTablet) {
    switch (type) {
      case _CardVisualType.services:
        return _buildServicesVisual(isTablet);
      case _CardVisualType.mitra:
        return _buildMitraVisual(isTablet);
      case _CardVisualType.guarantee:
        return _buildGuaranteeVisual(isTablet);
    }
  }

  // 1. VISUAL SLIDE 1: Interactive On-Demand Service Cards
  Widget _buildServicesVisual(bool isTablet) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDFA), // Mint subtle wash
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFCCFBF1), width: 1),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Header Chip Simulasi
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4.5),
                    decoration: const BoxDecoration(
                      color: AppColors.brandPrimary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.flash_on_rounded, size: 11, color: Colors.white),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Layanan Paling Diminati',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.slate800,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.slate200, width: 0.8),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.bolt, size: 10, color: Color(0xFF0F766E)),
                    SizedBox(width: 2),
                    Text(
                      'Ready Now',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F766E),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 7),

          // Service Item 1: Cuci AC
          _buildMiniServiceItem(
            icon: Icons.ac_unit_rounded,
            title: 'Cuci AC Split (0.5 - 2 PK)',
            price: 'Rp 65.000',
            tag: '60 Menit • Garansi 7 Hari',
            iconColor: const Color(0xFF0284C7),
            bgColor: const Color(0xFFE0F2FE),
            isSelected: true,
          ),

          const SizedBox(height: 5),

          // Service Item 2: Cuci Sepatu
          _buildMiniServiceItem(
            icon: Icons.roller_skating_rounded,
            title: 'Cuci Sepatu Deep Clean Pro',
            price: 'Rp 35.000',
            tag: 'Antar Jemput Siaga',
            iconColor: const Color(0xFFD97706),
            bgColor: const Color(0xFFFEF3C7),
            isSelected: false,
          ),

          const SizedBox(height: 5),

          // Service Item 3: Sedot Tungau & Kasur
          _buildMiniServiceItem(
            icon: Icons.bed_rounded,
            title: 'Sedot Tungau Hydrovacuum',
            price: 'Rp 110.000',
            tag: 'Disinfeksi UV-C Steril',
            iconColor: const Color(0xFF0F766E),
            bgColor: const Color(0xFFCCFBF1),
            isSelected: false,
          ),
        ],
      ),
    );
  }

  Widget _buildMiniServiceItem({
    required IconData icon,
    required String title,
    required String price,
    required String tag,
    required Color iconColor,
    required Color bgColor,
    required bool isSelected,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: isSelected ? AppColors.brandPrimary : AppColors.slate200,
          width: isSelected ? 1.2 : 0.7,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 14, color: iconColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.slate900,
                  ),
                ),
                Text(
                  tag,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    color: AppColors.slate500,
                  ),
                ),
              ],
            ),
          ),
          Text(
            price,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: isSelected ? AppColors.brandPrimary : AppColors.slate800,
            ),
          ),
        ],
      ),
    );
  }

  // 2. VISUAL SLIDE 2: Pro Cleaner Mitra Credential & Trust
  Widget _buildMitraVisual(bool isTablet) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F9FF), // Sky blue subtle wash
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFBAE6FD), width: 1),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Mitra Badge Avatar & Rating
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: const Color(0xFFE0F2FE)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0284C7).withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                // Avatar with Verification Badge
                Stack(
                  children: [
                    const CircleAvatar(
                      radius: 17,
                      backgroundColor: Color(0xFF0F766E),
                      child: Icon(
                        Icons.person_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(1.5),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.verified_rounded,
                          size: 11,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Budi Santoso',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.slate900,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: const Text(
                              'PRO',
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF15803D),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 1),
                      const Row(
                        children: [
                          Icon(Icons.star_rounded, size: 12, color: Color(0xFFF59E0B)),
                          SizedBox(width: 2),
                          Text(
                            '4.9',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.slate900,
                            ),
                          ),
                          SizedBox(width: 3),
                          Text(
                            '• 1.480+ Order Puas',
                            style: TextStyle(
                              fontSize: 10,
                              color: AppColors.slate500,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 7),

          // 3 Trust Checks
          _buildTrustCheckRow(
            icon: Icons.shield_rounded,
            title: 'Latar Belakang & SKCK Terverifikasi',
            color: const Color(0xFF0284C7),
          ),
          const SizedBox(height: 4.5),
          _buildTrustCheckRow(
            icon: Icons.sanitizer_rounded,
            title: 'Disinfektan Ramah Anak & Anabul',
            color: const Color(0xFF0F766E),
          ),
          const SizedBox(height: 4.5),
          _buildTrustCheckRow(
            icon: Icons.health_and_safety_rounded,
            title: 'Prokes Standar Rumah Sakit',
            color: const Color(0xFF16A34A),
          ),
        ],
      ),
    );
  }

  Widget _buildTrustCheckRow({
    required IconData icon,
    required String title,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.slate200, width: 0.7),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: AppColors.slate800,
              ),
            ),
          ),
          const Icon(
            Icons.check_circle_rounded,
            size: 13,
            color: Color(0xFF16A34A),
          ),
        ],
      ),
    );
  }

  // 3. VISUAL SLIDE 3: Transparent Pricing & Kinclong Guarantee
  Widget _buildGuaranteeVisual(bool isTablet) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4), // Fresh green wash
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFBBF7D0), width: 1),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Golden Guarantee Emblem
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF047857), Color(0xFF0F766E)],
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF047857).withOpacity(0.18),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Row(
              children: [
                Icon(Icons.workspace_premium_rounded, size: 22, color: Color(0xFFFDE047)),
                SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'GARANSI 100% KINCLONG',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                          color: Color(0xFFFDE047),
                        ),
                      ),
                      Text(
                        'Tidak bersih maksimal? Ulang GRATIS!',
                        style: TextStyle(
                          fontSize: 9.5,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 6),

          // Live Route Tracking Simulation
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppColors.slate200, width: 0.7),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(4.5),
                  decoration: const BoxDecoration(
                    color: Color(0xFFDCFCE7),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.navigation_rounded,
                    size: 12,
                    color: Color(0xFF15803D),
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Live GPS Mitra Menuju Lokasi',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate900,
                        ),
                      ),
                      Text(
                        'Estimasi tiba: 12 Menit',
                        style: TextStyle(
                          fontSize: 9.5,
                          color: Color(0xFF15803D),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Real-Time',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: AppColors.slate700,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 5),

          // Transparent Bill Summary
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.slate200, width: 0.7),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.receipt_long_rounded, size: 13, color: AppColors.slate500),
                    SizedBox(width: 6),
                    Text(
                      'Harga Netto Tanpa Biaya Siluman',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.slate700,
                      ),
                    ),
                  ],
                ),
                Icon(Icons.check_circle_rounded, size: 13, color: Color(0xFF16A34A)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================= BOTTOM NAVIGATION BAR =================

  Widget _buildBottomNavigation(bool isTablet) {
    final bool isLastPage = _currentPage == _slides.length - 1;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        isTablet ? 28 : 20,
        6,
        isTablet ? 28 : 20,
        isTablet ? 18 : 14,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Animated Fluid Dot Indicators (Ukuran mungil & manis)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_slides.length, (index) {
              final bool isActive = index == _currentPage;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: isActive ? (isTablet ? 22 : 18) : 6,
                height: 5,
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.brandPrimary
                      : AppColors.slate200,
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),

          const SizedBox(height: 12),

          // Action Buttons: Back + Next or Single Mulai Sekarang
          Row(
            children: [
              if (_currentPage > 0 && !isLastPage) ...[
                // Tombol Kembali
                OutlinedButton(
                  onPressed: _prevPage,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                    side: const BorderSide(color: AppColors.slate200, width: 1),
                  ),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    size: 16,
                    color: AppColors.slate700,
                  ),
                ),
                const SizedBox(width: 10),
              ],

              // Tombol Utama (Lanjut / Mulai Sekarang)
              Expanded(
                child: ElevatedButton(
                  onPressed: _nextPage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                    shadowColor: AppColors.brandPrimary.withOpacity(0.25),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        isLastPage ? 'Mulai Sekarang' : 'Lanjutkan',
                        style: TextStyle(
                          fontSize: isTablet ? 13.5 : 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.1,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        isLastPage
                            ? Icons.auto_awesome_rounded
                            : Icons.arrow_forward_rounded,
                        size: 15,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _CardVisualType { services, mitra, guarantee }

class _OnboardingItem {
  final String badgeText;
  final IconData badgeIcon;
  final String title;
  final String description;
  final Color themeColor;
  final _CardVisualType cardType;

  const _OnboardingItem({
    required this.badgeText,
    required this.badgeIcon,
    required this.title,
    required this.description,
    required this.themeColor,
    required this.cardType,
  });
}
