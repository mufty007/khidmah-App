import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';

void showMoreMenuSheet(BuildContext context, WidgetRef ref) {
  ref.read(moreMenuOpenProvider.notifier).state = true;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.45,
      minChildSize: 0.3,
      maxChildSize: 0.7,
      builder: (_, scrollController) => _MoreMenuBody(
        scrollController: scrollController,
        onClose: () => Navigator.pop(ctx),
      ),
    ),
  ).whenComplete(() {
    ref.read(moreMenuOpenProvider.notifier).state = false;
  });
}

class _MoreMenuBody extends ConsumerWidget {
  const _MoreMenuBody({
    required this.scrollController,
    required this.onClose,
  });

  final ScrollController scrollController;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Center(
          child: Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: KhidmahColors.cardBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'More',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: KhidmahColors.discoverNavy,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Growth, check-in, and other tools',
          style: GoogleFonts.outfit(
            fontSize: 13,
            color: KhidmahColors.muted,
          ),
        ),
        const SizedBox(height: 20),
        _sectionLabel('Rewards & progress'),
        _MenuTile(
          icon: Icons.auto_awesome_outlined,
          title: 'Growth & Rewards',
          subtitle: 'Goals, kudos, points, and badges',
          onTap: () {
            onClose();
            context.go('/profile/growth');
          },
        ),
        _MenuTile(
          icon: Icons.leaderboard_outlined,
          title: 'Leaderboard',
          subtitle: 'Rankings across your organizations',
          onTap: () {
            onClose();
            context.push('/leaderboard');
          },
        ),
        const SizedBox(height: 12),
        _sectionLabel('Volunteering'),
        _MenuTile(
          icon: Icons.qr_code_scanner_outlined,
          title: 'Check-in QR',
          subtitle: 'Show your pass at the volunteer desk',
          onTap: () {
            onClose();
            context.push('/share/qr');
          },
        ),
        _MenuTile(
          icon: Icons.event_available_outlined,
          title: 'My Availability',
          subtitle: 'Set when you can volunteer',
          onTap: () {
            onClose();
            context.push('/profile/availability');
          },
        ),
        _MenuTile(
          icon: Icons.business_outlined,
          title: 'Organizations',
          subtitle: 'View your teams and orgs',
          onTap: () {
            onClose();
            context.push('/profile/organizations');
          },
        ),
      ],
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.1,
          color: KhidmahColors.muted,
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: KhidmahColors.discoverNavy.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: KhidmahColors.discoverNavy, size: 20),
      ),
      title: Text(
        title,
        style: GoogleFonts.outfit(
          fontWeight: FontWeight.w600,
          color: KhidmahColors.discoverNavy,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.outfit(
          fontSize: 12,
          color: KhidmahColors.muted,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        color: KhidmahColors.muted,
        size: 20,
      ),
      onTap: onTap,
    );
  }
}
