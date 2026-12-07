import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../widgets/joclean_logo.dart';
import 'customer_auth_screen.dart';
import 'customer_home_screen.dart';
import 'cleaner_partner_mode_screen.dart';
import 'admin_portal_screen.dart';
import '../../models/app_user_model.dart';
import '../../services/admin_repository.dart';
import '../../services/auth_service.dart';

class AppSplashScreen extends StatefulWidget {
  const AppSplashScreen({super.key});

  @override
  State<AppSplashScreen> createState() => _AppSplashScreenState();
}

class _AppSplashScreenState extends State<AppSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoScaleAnimation;
  late final Animation<double> _logoFadeAnimation;
  late final Animation<double> _contentFadeAnimation;
  late final Animation<double> _sparkleAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _logoScaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.65, curve: Curves.easeOutBack),
    );

    _logoFadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.45, curve: Curves.easeIn),
    );

    _contentFadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.40, 0.85, curve: Curves.easeOutCubic),
    );

    _sparkleAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.50, 1.0, curve: Curves.easeInOut),
    );

    _controller.forward();
    _startNavigationSequence();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _startNavigationSequence() async {
    final startTime = DateTime.now();
    // Cek status sesi login pengguna saat ini (aman jika Firebase belum diinisialisasi)
    User? currentUser;
    try {
      if (Firebase.apps.isNotEmpty) {
        currentUser = FirebaseAuth.instance.currentUser;
      }
    } catch (e) {
      debugPrint('Firebase check bypass: $e');
    }
    final elapsed = DateTime.now().difference(startTime).inMilliseconds;
    const minSplashDuration = 1800;
    if (elapsed < minSplashDuration) {
      await Future.delayed(Duration(milliseconds: minSplashDuration - elapsed));
    }

    if (!mounted) return;

    // Alur langsung terpisah tegas untuk 3 peran:
    // 1. primaryAdminEmail -> Portal Admin
    // 2. Role cleaner (didaftarkan Admin) -> Portal Pekerja
    // 3. Lainnya -> Portal Customer
    Widget destination = const CustomerAuthScreen();
    if (currentUser != null) {
      await AdminRepository().ensureLoaded();
      final email = currentUser.email;
      if (AuthService.isAdminEmail(email)) {
        destination = const AdminPortalScreen();
      } else if (AuthService.isCleanerEmail(email)) {
        destination = const CleanerPartnerModeScreen();
      } else {
        destination = const CustomerHomeScreen();
      }
      try {
        final profile = await AuthService()
            .getUserProfile(currentUser.uid, fallbackEmail: email)
            .timeout(const Duration(seconds: 2));
        final effectiveEmail =
            profile.email.isNotEmpty ? profile.email : email;
        if (profile.role == UserRole.admin &&
            AuthService.isAdminEmail(effectiveEmail)) {
          destination = const AdminPortalScreen();
        } else if (profile.role == UserRole.cleaner) {
          destination = const CleanerPartnerModeScreen();
        } else {
          destination = const CustomerHomeScreen();
        }
      } catch (e) {
        debugPrint('Role lookup fallback berdasarkan email sesi: $e');
      }
    }

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isTablet = size.width >= 600;

    return Scaffold(
      backgroundColor: const Color(0xFF041A17), // Deep Luxury Petrol Background
      body: Stack(
        children: [
          // 1. Subtle radial ambient glow di belakang logo
          Positioned.fill(
            child: Center(
              child: Container(
                width: isTablet ? 300 : 200,
                height: isTablet ? 300 : 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.brandPrimary.withOpacity(0.35),
                      const Color(0xFF5EEAD4).withOpacity(0.08),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // 2. Konten Utama (Logo + Typography + Sparkle)
          Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: isTablet ? 380 : 280),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo dengan Staggered Scale & Sparkle Animation
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _logoScaleAnimation.value,
                        child: Opacity(
                          opacity: _logoFadeAnimation.value,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Outer Glowing Soft Ring
                              Container(
                                width: isTablet ? 84 : 68,
                                height: isTablet ? 84 : 68,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF5EEAD4)
                                          .withOpacity(0.3 * _sparkleAnimation.value),
                                      blurRadius: 24,
                                      spreadRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                              // Core Logo
                              JoCleanLogo(
                                size: isTablet ? 66 : 52,
                              ),
                              // Animated Sparkle Spark 1
                              Positioned(
                                top: 4,
                                right: 6,
                                child: Transform.scale(
                                  scale: _sparkleAnimation.value,
                                  child: Icon(
                                    Icons.auto_awesome,
                                    color: const Color(0xFF5EEAD4),
                                    size: isTablet ? 17 : 13,
                                  ),
                                ),
                              ),
                              // Animated Sparkle Spark 2
                              Positioned(
                                bottom: 8,
                                left: 6,
                                child: Transform.scale(
                                  scale: (_sparkleAnimation.value * 0.8).clamp(0.0, 1.0),
                                  child: Icon(
                                    Icons.auto_awesome,
                                    color: Colors.white.withOpacity(0.9),
                                    size: isTablet ? 14 : 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 18),

                  // Brand Title & Tagline
                  FadeTransition(
                    opacity: _contentFadeAnimation,
                    child: Column(
                      children: [
                        RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: AppTypography.displayMedium.copyWith(
                              fontSize: isTablet ? 23 : 19,
                              color: Colors.white,
                              letterSpacing: -0.5,
                              fontWeight: FontWeight.w800,
                            ),
                            children: const [
                              TextSpan(text: 'JoClean'),
                              TextSpan(
                                text: 'Care',
                                style: TextStyle(
                                  color: Color(0xFF5EEAD4),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Solusi Bersih Modern & Terpercaya',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: isTablet ? 12.5 : 11,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF99F6E4).withOpacity(0.85),
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Footer indicator & version info
          Positioned(
            bottom: isTablet ? 48 : 32,
            left: 0,
            right: 0,
            child: FadeTransition(
              opacity: _contentFadeAnimation,
              child: Column(
                children: [
                  // Subtle Clean Loader Dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (index) {
                      return AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          final double delayFactor = index * 0.15;
                          final double wave = ((_controller.value + delayFactor) % 1.0);
                          final double alpha = (wave > 0.5 ? 1.0 - wave : wave) * 2;
                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF5EEAD4).withOpacity(0.3 + (alpha * 0.7)),
                            ),
                          );
                        },
                      );
                    }),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'HIGIENIS • TRANSPARAN • ON-DEMAND',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.6,
                      color: Colors.white.withOpacity(0.4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
