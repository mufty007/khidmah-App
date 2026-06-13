import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/growth_display.dart';
import 'package:khidmah/features/profile/widgets/growth/growth_filter_chips.dart';

class LeaderboardDarkHeader extends StatelessWidget {
  const LeaderboardDarkHeader({
    super.key,
    required this.orgName,
    required this.orgs,
    required this.selectedOrgId,
    required this.onOrgChanged,
    required this.period,
    required this.onPeriodChanged,
    this.onBack,
  });

  final String orgName;
  final List<({String id, String name})> orgs;
  final String? selectedOrgId;
  final ValueChanged<String?> onOrgChanged;
  final LeaderboardPeriod period;
  final ValueChanged<LeaderboardPeriod> onPeriodChanged;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: const Color(0xFF2D2450),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (onBack != null) ...[
                  InkWell(
                    onTap: onBack,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.arrow_back,
                            color: Colors.white70,
                            size: 20,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Back',
                            style: GoogleFonts.outfit(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Leaderboard',
                        style: GoogleFonts.outfit(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(child: _OrgPickerMenu(
                      orgName: orgName,
                      orgs: orgs,
                      onOrgChanged: onOrgChanged,
                    )),
                  ],
                ),
                const SizedBox(height: 14),
                GrowthFilterChips<LeaderboardPeriod>(
                  values: LeaderboardPeriod.values,
                  selected: period,
                  onSelected: onPeriodChanged,
                  labelFor: (p) => p.label,
                  activeColor: KhidmahColors.discoverOrange,
                  activeTextColor: KhidmahColors.discoverNavy,
                  darkTrack: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrgPickerMenu extends StatelessWidget {
  const _OrgPickerMenu({
    required this.orgName,
    required this.orgs,
    required this.onOrgChanged,
  });

  static const _allOrgsValue = '__all_orgs__';

  final String orgName;
  final List<({String id, String name})> orgs;
  final ValueChanged<String?> onOrgChanged;

  Future<void> _openMenu(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final anchor = RelativeRect.fromRect(
      Rect.fromPoints(
        box.localToGlobal(Offset.zero, ancestor: overlay),
        box.localToGlobal(
          box.size.bottomRight(Offset.zero),
          ancestor: overlay,
        ),
      ),
      Offset.zero & overlay.size,
    );

    final selected = await showMenu<String>(
      context: context,
      position: anchor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      items: [
        const PopupMenuItem(
          value: _allOrgsValue,
          child: Text('All organizations'),
        ),
        ...orgs.map(
          (o) => PopupMenuItem(
            value: o.id,
            child: Text(o.name),
          ),
        ),
      ],
    );

    if (!context.mounted || selected == null) return;
    onOrgChanged(selected == _allOrgsValue ? null : selected);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _openMenu(context),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Flexible(
              child: Text(
                orgName,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white70,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                textAlign: TextAlign.right,
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down,
              color: Colors.white70,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
