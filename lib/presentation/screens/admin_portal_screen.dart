import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../../models/admin_models.dart';
import '../../services/admin_repository.dart';
import '../../services/auth_service.dart';
import '../widgets/admin/admin_analytics_view.dart';
import '../widgets/admin/admin_audit_view.dart';
import '../widgets/admin/admin_customers_view.dart';
import '../widgets/admin/admin_dispatch_view.dart';
import '../widgets/admin/admin_finance_view.dart';
import '../widgets/admin/admin_fleet_view.dart';
import '../widgets/admin/admin_kos_view.dart';
import '../widgets/admin/admin_pricing_view.dart';
import '../widgets/admin/admin_shared_widgets.dart';
import 'customer_auth_screen.dart';
import 'cleaner_partner_mode_screen.dart';
import 'customer_home_screen.dart';

class AdminPortalScreen extends StatefulWidget {
  final AdminSection initialSection;
  final String? currentUserEmailOverride;

  const AdminPortalScreen({
    super.key,
    this.initialSection = AdminSection.dispatch,
    this.currentUserEmailOverride,
  });

  @override
  State<AdminPortalScreen> createState() => _AdminPortalScreenState();
}

class _AdminPortalScreenState extends State<AdminPortalScreen> {
  final AdminRepository _repo = AdminRepository();
  final AuthService _authService = AuthService();
  final TextEditingController _searchCtrl = TextEditingController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late AdminSection _activeSection;
  String _searchQuery = '';
  bool _isSimulating = false;
  bool _isAuthorized = true;
  Timer? _simTimer;

  String? get _effectiveEmail =>
      widget.currentUserEmailOverride ?? _authService.currentUserEmail;

  @override
  void initState() {
    super.initState();
    _activeSection = widget.initialSection;
    final shouldVerifyEmail =
        widget.currentUserEmailOverride != null || Firebase.apps.isNotEmpty;
    if (shouldVerifyEmail && !AuthService.isAdminEmail(_effectiveEmail)) {
      _isAuthorized = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_repo.isLoaded) {
          _redirectNonAdmin();
          return;
        }
        _repo.ensureLoaded().then((_) {
          if (mounted) _redirectNonAdmin();
        });
      });
      return;
    }
    _repo.ensureLoaded().then((_) {
      if (mounted) _repo.syncFromBookingService();
    });
  }

  void _redirectNonAdmin() {
    if (!mounted) return;
    final email = _effectiveEmail;
    final hasSession =
        _authService.currentUser != null || widget.currentUserEmailOverride != null;
    final Widget target = !hasSession
        ? const CustomerAuthScreen()
        : _repo.isCleanerEmail(email)
            ? CleanerPartnerModeScreen(
                currentUserEmailOverride: widget.currentUserEmailOverride,
              )
            : CustomerHomeScreen(
                currentUserEmailOverride: widget.currentUserEmailOverride,
              );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => target),
    );
  }

  @override
  void dispose() {
    _simTimer?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _toggleSimulation() {
    setState(() => _isSimulating = !_isSimulating);
    _simTimer?.cancel();
    if (_isSimulating) {
      _simTimer = Timer.periodic(const Duration(seconds: 8), (_) {
        if (!mounted) return;
        _repo.simulateIncomingOrder();
        showAdminFeedback(context, 'Order simulasi baru masuk ke Live Dispatch.');
      });
      showAdminFeedback(context, 'Simulasi order masuk diaktifkan (tiap 8 detik).');
    } else {
      showAdminFeedback(context, 'Simulasi order masuk dihentikan.');
    }
  }

  Future<void> _handleSignOut() async {
    await _authService.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const CustomerAuthScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAuthorized) {
      return const Scaffold(
        backgroundColor: AdminPalette.canvas,
        body: Center(
          child: CircularProgressIndicator(color: AdminPalette.pine),
        ),
      );
    }

    final isDesktop = MediaQuery.sizeOf(context).width >= 960;

    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: AdminPalette.canvas,
          drawer: isDesktop
              ? null
              : Drawer(
                  width: 260,
                  backgroundColor: AdminPalette.rail,
                  child: SafeArea(child: _buildSidebarRail(isDrawer: true)),
                ),
          body: SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isDesktop)
                  Container(
                    width: 244,
                    decoration: const BoxDecoration(
                      color: AdminPalette.rail,
                      border: Border(right: BorderSide(color: AdminPalette.railBorder)),
                    ),
                    child: _buildSidebarRail(isDrawer: false),
                  ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, paneConstraints) {
                      final paneWidth = paneConstraints.maxWidth;
                      final showInlineSearch = isDesktop && paneWidth >= 780;
                      final showProfileDetails = isDesktop && paneWidth >= 900;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildTopBar(
                            isDesktop: isDesktop,
                            showInlineSearch: showInlineSearch,
                            showProfileDetails: showProfileDetails,
                          ),
                          if (!showInlineSearch) _buildMobileSearchStrip(),
                          Expanded(
                            child: SingleChildScrollView(
                              padding: EdgeInsets.all(isDesktop ? 24 : 14),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 1320),
                                  child: _buildSectionBody(),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSidebarRail({required bool isDrawer}) {
    final groups = [
      (
        title: 'Operasional',
        items: [
          (
            section: AdminSection.dispatch,
            icon: Icons.sensors_rounded,
            badge: _repo.activeOrderCount > 0 ? '${_repo.activeOrderCount}' : null,
            tone: AdminTone.pine,
          ),
          (
            section: AdminSection.fleet,
            icon: Icons.badge_outlined,
            badge: _repo.pendingMitraCount > 0 ? '${_repo.pendingMitraCount}' : null,
            tone: AdminTone.amber,
          ),
          (
            section: AdminSection.kos,
            icon: Icons.apartment_rounded,
            badge: _repo.openIncidentCount > 0 ? '${_repo.openIncidentCount}' : null,
            tone: AdminTone.rose,
          ),
          (
            section: AdminSection.customers,
            icon: Icons.forum_outlined,
            badge: _repo.openTicketCount > 0 ? '${_repo.openTicketCount}' : null,
            tone: AdminTone.amber,
          ),
        ],
      ),
      (
        title: 'Keuangan & Katalog',
        items: [
          (
            section: AdminSection.finance,
            icon: Icons.account_balance_wallet_outlined,
            badge: _repo.pendingPayoutCount > 0 ? '${_repo.pendingPayoutCount}' : null,
            tone: AdminTone.amber,
          ),
          (
            section: AdminSection.pricing,
            icon: Icons.local_offer_outlined,
            badge: null,
            tone: AdminTone.pine,
          ),
        ],
      ),
      (
        title: 'Inteligensi',
        items: [
          (
            section: AdminSection.analytics,
            icon: Icons.analytics_outlined,
            badge: null,
            tone: AdminTone.pine,
          ),
          (
            section: AdminSection.audit,
            icon: Icons.policy_outlined,
            badge: null,
            tone: AdminTone.pine,
          ),
        ],
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Brand Lockup
        Container(
          height: 66,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AdminPalette.railBorder)),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AdminPalette.pine,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AdminPalette.pineBright.withValues(alpha: 0.4),
                  ),
                ),
                child: const Text(
                  'J',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'JoCleanCare',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Pusat Operasi DIY',
                      style: TextStyle(
                        fontSize: 11,
                        color: AdminPalette.railMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (isDrawer)
                IconButton(
                  icon: const Icon(Icons.close, size: 18, color: AdminPalette.railMuted),
                  onPressed: () => Navigator.of(context).pop(),
                ),
            ],
          ),
        ),

        // Nav Groups
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final group in groups) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                    child: Text(
                      group.title,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AdminPalette.railMuted,
                      ),
                    ),
                  ),
                  for (final item in group.items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: _buildNavTile(
                        section: item.section,
                        icon: item.icon,
                        badge: item.badge,
                        tone: item.tone,
                        isDrawer: isDrawer,
                      ),
                    ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),

        // Sync Status & Admin Session Footer
        Container(
          padding: const EdgeInsets.all(14),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AdminPalette.railBorder)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'BookingService Sync',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AdminPalette.railInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AdminPalette.pineBright,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Text(
                        'Aktif',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AdminPalette.pineBright,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: AdminPalette.railSurface,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: AdminPalette.railBorder),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 13.5,
                      color: AdminPalette.pineBright,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        _effectiveEmail ?? AuthService.primaryAdminEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AdminPalette.railInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _handleSignOut,
                style: OutlinedButton.styleFrom(
                  backgroundColor: const Color(0xFF281719),
                  side: const BorderSide(color: Color(0xFF5C282C)),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(7),
                  ),
                ),
                icon: const Icon(
                  Icons.logout_rounded,
                  size: 15,
                  color: Color(0xFFFCA5A5),
                ),
                label: const Text(
                  'Keluar Akun',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFFCA5A5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNavTile({
    required AdminSection section,
    required IconData icon,
    required String? badge,
    required AdminTone tone,
    required bool isDrawer,
  }) {
    final active = _activeSection == section;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() => _activeSection = section);
          if (isDrawer) Navigator.of(context).pop();
        },
        borderRadius: BorderRadius.circular(8),
        hoverColor: AdminPalette.railSurface.withValues(alpha: 0.65),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9.5),
          decoration: BoxDecoration(
            color: active ? AdminPalette.railSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active ? AdminPalette.railBorder : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 16,
                decoration: BoxDecoration(
                  color: active ? AdminPalette.pineBright : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 9),
              Icon(
                icon,
                size: 17,
                color: active ? AdminPalette.pineBright : AdminPalette.railMuted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  section.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? Colors.white : const Color(0xFFCBDAD7),
                  ),
                ),
              ),
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2),
                  decoration: BoxDecoration(
                    color: tone == AdminTone.rose
                        ? const Color(0xFF451A1E)
                        : tone == AdminTone.amber
                            ? const Color(0xFF422C12)
                            : const Color(0xFF133A36),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: tone == AdminTone.rose
                          ? const Color(0xFF7F1D1D)
                          : tone == AdminTone.amber
                              ? const Color(0xFF78350F)
                              : AdminPalette.railBorder,
                    ),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: tone == AdminTone.rose
                          ? const Color(0xFFFCA5A5)
                          : tone == AdminTone.amber
                              ? const Color(0xFFFCD34D)
                              : AdminPalette.pineBright,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar({
    required bool isDesktop,
    required bool showInlineSearch,
    required bool showProfileDetails,
  }) {
    return Container(
      height: isDesktop ? 66 : 60,
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 24 : 14),
      decoration: const BoxDecoration(
        color: AdminPalette.surface,
        border: Border(bottom: BorderSide(color: AdminPalette.line)),
      ),
      child: Row(
        children: [
          if (!isDesktop) ...[
            IconButton(
              icon: const Icon(Icons.menu_rounded, size: 20),
              color: AdminPalette.ink,
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _activeSection.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: AdminPalette.ink,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  _activeSection.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AdminPalette.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          if (showInlineSearch) ...[
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 180, maxWidth: 250),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: 'Cari order, customer, mitra...',
                  hintStyle: const TextStyle(fontSize: 12, color: AdminPalette.inkMuted),
                  prefixIcon: const Icon(Icons.search, size: 16, color: AdminPalette.inkMuted),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 14),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 9),
                  filled: true,
                  fillColor: AdminPalette.canvas,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AdminPalette.line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AdminPalette.line),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AdminPalette.pine, width: 1.4),
                  ),
                ),
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
          if (isDesktop) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AdminPalette.surfaceSubtle,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AdminPalette.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: _repo.activeCleanersCount > 0
                          ? const Color(0xFF16A34A)
                          : AdminPalette.inkMuted,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_repo.activeCleanersCount}/${_repo.cleaners.length} Siaga',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                      color: AdminPalette.ink,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: _toggleSimulation,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              minimumSize: Size.zero,
              backgroundColor:
                  _isSimulating ? AdminPalette.pineSoft : AdminPalette.surface,
              side: BorderSide(
                color: _isSimulating ? AdminPalette.pine : AdminPalette.line,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            icon: Icon(
              _isSimulating ? Icons.pause_circle_outline : Icons.bolt_rounded,
              size: 15,
              color: _isSimulating ? AdminPalette.pine : AdminPalette.inkMuted,
            ),
            label: Text(
              _isSimulating ? 'Simulasi ON' : (isDesktop ? 'Simulasi Order' : 'Sim'),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: _isSimulating ? AdminPalette.pine : AdminPalette.ink,
              ),
            ),
          ),
          if (isDesktop) ...[
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.only(left: 12),
              decoration: const BoxDecoration(
                border: Border(left: BorderSide(color: AdminPalette.line)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AdminPalette.rail,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'AJ',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (showProfileDetails) ...[
                    const SizedBox(width: 9),
                    const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Alfarezel Jopalino',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AdminPalette.ink,
                          ),
                        ),
                        Text(
                          'Lead Operations',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AdminPalette.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMobileSearchStrip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: const BoxDecoration(
        color: AdminPalette.surface,
        border: Border(bottom: BorderSide(color: AdminPalette.line)),
      ),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (v) => setState(() => _searchQuery = v),
        decoration: InputDecoration(
          hintText: 'Cari ID order, customer, mitra, kupon...',
          hintStyle: const TextStyle(fontSize: 12, color: AdminPalette.inkMuted),
          prefixIcon: const Icon(Icons.search, size: 16),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          filled: true,
          fillColor: AdminPalette.canvas,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5),
            borderSide: const BorderSide(color: AdminPalette.line),
          ),
        ),
        style: const TextStyle(fontSize: 12),
      ),
    );
  }

  Widget _buildSectionBody() {
    switch (_activeSection) {
      case AdminSection.dispatch:
        return AdminDispatchView(repo: _repo, searchQuery: _searchQuery);
      case AdminSection.fleet:
        return AdminFleetView(repo: _repo, searchQuery: _searchQuery);
      case AdminSection.kos:
        return AdminKosView(repo: _repo, searchQuery: _searchQuery);
      case AdminSection.customers:
        return AdminCustomersView(repo: _repo, searchQuery: _searchQuery);
      case AdminSection.finance:
        return AdminFinanceView(repo: _repo, searchQuery: _searchQuery);
      case AdminSection.pricing:
        return AdminPricingView(repo: _repo, searchQuery: _searchQuery);
      case AdminSection.analytics:
        return AdminAnalyticsView(repo: _repo);
      case AdminSection.audit:
        return AdminAuditView(repo: _repo, searchQuery: _searchQuery);
    }
  }
}
