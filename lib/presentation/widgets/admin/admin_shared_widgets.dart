import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class AdminPalette {
  AdminPalette._();

  static const Color canvas = Color(0xFFF4F7F5);
  static const Color surface = Colors.white;
  static const Color surfaceSubtle = Color(0xFFF9FBFA);
  static const Color rail = Color(0xFF0C1F1D);
  static const Color railSurface = Color(0xFF142D2A);
  static const Color railBorder = Color(0xFF1E3F3B);
  static const Color railInk = Color(0xFFECFDF5);
  static const Color railMuted = Color(0xFF93B3AD);
  static const Color line = Color(0xFFDCE4E0);
  static const Color lineSubtle = Color(0xFFEAEFED);
  static const Color ink = Color(0xFF0E1E1C);
  static const Color inkMuted = Color(0xFF5B6E6A);
  static const Color pine = AppColors.brandPrimary;
  static const Color pineBright = Color(0xFF2DD4BF);
  static const Color pineSoft = Color(0xFFE6F4F1);
  static const Color pineBorder = Color(0xFFB8E0D8);
}

enum AdminTone { pine, emerald, amber, sky, rose, neutral }

String formatRupiah(num amount) {
  final value = amount.round();
  final sign = value < 0 ? '-' : '';
  final absStr = value.abs().toString();
  final formatted = absStr.replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]}.',
  );
  return '${sign}Rp $formatted';
}

String formatCompactRupiah(num amount) {
  final value = amount.toDouble();
  if (value >= 1000000000) {
    return 'Rp ${(value / 1000000000).toStringAsFixed(2)} M';
  }
  if (value >= 1000000) {
    return 'Rp ${(value / 1000000).toStringAsFixed(1)} jt';
  }
  if (value >= 1000) {
    return 'Rp ${(value / 1000).round()} rb';
  }
  return formatRupiah(value);
}

class AdminMetricItem {
  final String label;
  final String value;
  final String? detail;
  final AdminTone tone;
  final IconData? icon;

  const AdminMetricItem({
    required this.label,
    required this.value,
    this.detail,
    this.tone = AdminTone.neutral,
    this.icon,
  });
}

class AdminTelemetryStrip extends StatelessWidget {
  final List<AdminMetricItem> items;

  const AdminTelemetryStrip({super.key, required this.items});

  Color _valueColor(AdminTone tone) {
    switch (tone) {
      case AdminTone.pine:
        return AdminPalette.pine;
      case AdminTone.emerald:
        return const Color(0xFF15803D);
      case AdminTone.amber:
        return const Color(0xFFB45309);
      case AdminTone.sky:
        return const Color(0xFF0369A1);
      case AdminTone.rose:
        return const Color(0xFFB91C1C);
      case AdminTone.neutral:
        return AdminPalette.ink;
    }
  }

  Color _accentBarColor(AdminTone tone) {
    switch (tone) {
      case AdminTone.pine:
        return AdminPalette.pine;
      case AdminTone.emerald:
        return const Color(0xFF16A34A);
      case AdminTone.amber:
        return const Color(0xFFD97706);
      case AdminTone.sky:
        return const Color(0xFF0284C7);
      case AdminTone.rose:
        return const Color(0xFFDC2626);
      case AdminTone.neutral:
        return const Color(0xFF94A3B8);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final isFourCol = maxW >= 880 && items.length >= 4;
        if (isFourCol) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: _buildCard(items[i])),
              ],
            ],
          );
        }

        final isTwoCol = maxW >= 440;
        if (!isTwoCol) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _buildCard(items[i]),
              ],
            ],
          );
        }

        return Column(
          children: [
            for (int i = 0; i < items.length; i += 2) ...[
              if (i > 0) const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildCard(items[i])),
                  const SizedBox(width: 10),
                  Expanded(
                    child: i + 1 < items.length
                        ? _buildCard(items[i + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildCard(AdminMetricItem item) {
    final accent = _accentBarColor(item.tone);
    return Container(
      constraints: const BoxConstraints(minHeight: 112),
      decoration: BoxDecoration(
        color: AdminPalette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AdminPalette.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(height: 3, color: accent),
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 13, 15, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AdminPalette.inkMuted,
                        ),
                      ),
                    ),
                    if (item.icon != null) ...[
                      const SizedBox(width: 6),
                      Icon(item.icon, size: 15, color: accent),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: _valueColor(item.tone),
                  ),
                ),
                if (item.detail != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    item.detail!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AdminPalette.inkMuted,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AdminStatusPill extends StatelessWidget {
  final String label;
  final AdminTone tone;

  const AdminStatusPill({
    super.key,
    required this.label,
    this.tone = AdminTone.neutral,
  });

  static const Map<AdminTone, ({Color bg, Color border, Color fg, Color dot})>
      _styles = {
    AdminTone.pine: (
      bg: Color(0xFFE6F3F1),
      border: Color(0xFFBEE3DD),
      fg: Color(0xFF0F766E),
      dot: Color(0xFF0F766E),
    ),
    AdminTone.emerald: (
      bg: Color(0xFFECFDF3),
      border: Color(0xFFBBF7D0),
      fg: Color(0xFF15803D),
      dot: Color(0xFF16A34A),
    ),
    AdminTone.amber: (
      bg: Color(0xFFFEF7EC),
      border: Color(0xFFFDE68A),
      fg: Color(0xFFB45309),
      dot: Color(0xFFD97706),
    ),
    AdminTone.sky: (
      bg: Color(0xFFF0F9FF),
      border: Color(0xFFBAE6FD),
      fg: Color(0xFF0369A1),
      dot: Color(0xFF0284C7),
    ),
    AdminTone.rose: (
      bg: Color(0xFFFEF2F2),
      border: Color(0xFFFECACA),
      fg: Color(0xFFB91C1C),
      dot: Color(0xFFDC2626),
    ),
    AdminTone.neutral: (
      bg: Color(0xFFF1F5F4),
      border: Color(0xFFDCE3E0),
      fg: Color(0xFF475855),
      dot: Color(0xFF64748B),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final s = _styles[tone]!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: s.bg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: s.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: s.dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: s.fg,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AdminSurfacePanel extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  const AdminSurfacePanel({
    super.key,
    this.title,
    this.subtitle,
    this.trailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AdminPalette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AdminPalette.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: const BoxDecoration(
                color: AdminPalette.surfaceSubtle,
                border: Border(bottom: BorderSide(color: AdminPalette.lineSubtle)),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final hasTrailing = trailing != null;
                  final compact = constraints.maxWidth < 560;
                  if (hasTrailing && compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeaderText(),
                        const SizedBox(height: 10),
                        trailing!,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: _buildHeaderText()),
                      if (hasTrailing) ...[
                        const SizedBox(width: 12),
                        Flexible(child: trailing!),
                      ],
                    ],
                  );
                },
              ),
            ),
          child,
        ],
      ),
    );
  }

  Widget _buildHeaderText() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title!,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
            color: AdminPalette.ink,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: const TextStyle(
              fontSize: 11.5,
              color: AdminPalette.inkMuted,
            ),
          ),
        ],
      ],
    );
  }
}

class AdminToolbarPanel extends StatelessWidget {
  final List<Widget> filters;
  final List<Widget> actions;

  const AdminToolbarPanel({
    super.key,
    required this.filters,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AdminPalette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AdminPalette.line),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 10,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: filters,
          ),
          if (actions.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions,
            ),
        ],
      ),
    );
  }
}

class AdminEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? hint;
  final Widget? action;

  const AdminEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.hint,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AdminPalette.canvas,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AdminPalette.line),
                ),
                child: Icon(icon, size: 22, color: AdminPalette.pine),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AdminPalette.ink,
                ),
              ),
              if (hint != null) ...[
                const SizedBox(height: 5),
                Text(
                  hint!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AdminPalette.inkMuted,
                    height: 1.4,
                  ),
                ),
              ],
              if (action != null) ...[
                const SizedBox(height: 16),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class AdminFilterChipButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const AdminFilterChipButton({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
          decoration: BoxDecoration(
            color: isSelected ? AdminPalette.pineSoft : AdminPalette.surfaceSubtle,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isSelected ? AdminPalette.pine : AdminPalette.line,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? AdminPalette.pine : AdminPalette.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showAdminInspectorSheet({
  required BuildContext context,
  required String title,
  required String subtitle,
  required Widget badge,
  required WidgetBuilder bodyBuilder,
}) async {
  final isWide = MediaQuery.sizeOf(context).width >= 860;
  if (isWide) {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup panel',
      barrierColor: AdminPalette.ink.withValues(alpha: 0.35),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (ctx, _, __) {
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: AdminPalette.surface,
            child: SizedBox(
              width: 460,
              height: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 16, 12, 14),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: AdminPalette.line)),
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
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AdminPalette.ink,
                                    ),
                                  ),
                                  badge,
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                subtitle,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AdminPalette.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          color: AdminPalette.inkMuted,
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(18),
                      child: bodyBuilder(ctx),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      transitionBuilder: (_, animation, __, child) {
        final offset = Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
        return SlideTransition(position: offset, child: child);
      },
    );
  } else {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AdminPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.82,
          maxChildSize: 0.94,
          minChildSize: 0.45,
          builder: (_, scrollController) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 10, 12),
                  child: Row(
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
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AdminPalette.ink,
                                  ),
                                ),
                                badge,
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              subtitle,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AdminPalette.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AdminPalette.line),
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollController,
                    padding: const EdgeInsets.all(16),
                    child: bodyBuilder(ctx),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

void showAdminFeedback(BuildContext context, String message, {bool isWarning = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
        ),
        backgroundColor:
            isWarning ? const Color(0xFFB45309) : AdminPalette.pine,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 2400),
      ),
    );
}
