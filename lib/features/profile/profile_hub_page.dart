import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/achievements.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/core/utils/profile_display.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// Profile tab: night hero with photo and level, stats, streak, about,
/// achievements and the links into every record (orgs, availability,
/// certificates, growth, leaderboard, settings).
class ProfileHubPage extends ConsumerStatefulWidget {
  const ProfileHubPage({super.key});

  @override
  ConsumerState<ProfileHubPage> createState() => _ProfileHubPageState();
}

class _ProfileHubPageState extends ConsumerState<ProfileHubPage> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(profileDataProvider);
    ref.invalidate(headerProfileProvider);
    ref.invalidate(organizationMembershipsProvider);
    ref.invalidate(certificatesProvider);
    ref.invalidate(kudosProvider);
    await ref.read(dashboardProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileDataProvider);

    return Scaffold(
      backgroundColor: KhidmahColors.page,
      body: profile.when(
        loading: () => const NfLoading(),
        error: (_, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: NfError(onRetry: () => ref.invalidate(profileDataProvider)),
          ),
        ),
        data: (data) {
          final dash = ref.watch(dashboardProvider).valueOrNull;
          final header = ref.watch(headerProfileProvider).valueOrNull;
          final orgs =
              ref.watch(organizationMembershipsProvider).valueOrNull ??
              const [];
          final certs = ref.watch(certificatesProvider).valueOrNull ?? const [];
          final kudos = ref.watch(kudosProvider).valueOrNull ?? const [];

          final points = dash?.rewardPoints ?? 0;
          final shifts = dash?.stats.completedShifts ?? 0;
          final hours = (dash?.stats.totalHours ?? 0).toDouble();
          final streak = dash?.currentStreak ?? 0;
          final level = volunteerLevel(points);
          final name = data.fullName.trim().isEmpty
              ? 'Volunteer'
              : data.fullName.trim();

          String? earliest;
          for (final m in orgs) {
            final j = m.joinedAt == null
                ? null
                : DateTime.tryParse(m.joinedAt!);
            if (j == null) continue;
            final e = earliest == null ? null : DateTime.tryParse(earliest);
            if (e == null || j.isBefore(e)) earliest = m.joinedAt;
          }
          final city = data.city.isNotEmpty
              ? data.city
              : (orgs.firstOrNull?.city ?? '');
          final achievements = computeAchievements(
            shifts: shifts,
            hours: hours,
            points: points,
            streak: streak,
            kudos: kudos.length,
            organizations: orgs.length,
            certificates: certs.length,
          );
          final earned = achievements.where((a) => a.earned).toList();
          final preview = [
            ...earned.take(3),
            achievements.firstWhere(
              (a) => !a.earned,
              orElse: () => achievements.last,
            ),
          ];

          return NfScrollChrome(
            controller: _scroll,
            dark: true,
            title: name,
            threshold: 150,
            child: RefreshIndicator(
              color: KhidmahColors.night,
              edgeOffset: MediaQuery.paddingOf(context).top,
              onRefresh: _refresh,
              child: ListView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(bottom: nfScrollBottom(context)),
                children: [
                  _Hero(
                    name: name,
                    avatarUrl: header?['avatar_url'],
                    city: city,
                    since: formatProfileSince(earliest),
                    level: level,
                  ),
                  Transform.translate(
                    offset: const Offset(0, -30),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _StatsCard(
                            points: points,
                            shifts: shifts,
                            hours: hours,
                          ),
                          const SizedBox(height: 12),
                          _StreakCard(points: points, streak: streak),
                          NfSectionHeader(
                            title: 'About me',
                            actionLabel: 'Edit',
                            onAction: () => context.push('/profile/edit'),
                          ),
                          _AboutCard(
                            bio: data.bio,
                            tags: [...data.skills, ...data.languages],
                            onEdit: () => context.push('/profile/edit'),
                          ),
                          NfSectionHeader(
                            title: 'Achievements',
                            actionLabel: 'All ${achievements.length}',
                            onAction: () =>
                                context.push('/profile/achievements'),
                          ),
                          Row(
                            children: [
                              for (var i = 0; i < preview.length; i++) ...[
                                if (i > 0) const SizedBox(width: 8),
                                Expanded(
                                  child: _BadgeTile(
                                    a: preview[i],
                                    onTap: () =>
                                        context.push('/profile/achievements'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 22),
                          NfListCard(
                            children: [
                              NfRow(
                                leading: const NfIconTile(
                                  icon: Icons.fact_check_outlined,
                                  tone: KhidmahTone.amber,
                                  size: 40,
                                  radius: 12,
                                ),
                                title: 'Onboarding',
                                subtitle: 'Waivers, steps and required forms',
                                onTap: () =>
                                    context.push('/profile/onboarding'),
                              ),
                              NfRow(
                                leading: const NfIconTile(
                                  icon: Icons.school_outlined,
                                  size: 40,
                                  radius: 12,
                                ),
                                title: 'Training',
                                subtitle:
                                    'Modules assigned by your organizations',
                                onTap: () => context.push('/profile/training'),
                              ),
                              NfRow(
                                leading: const NfIconTile(
                                  icon: Icons.mosque_outlined,
                                  size: 40,
                                  radius: 12,
                                ),
                                title: 'My organizations',
                                subtitle: orgs.isEmpty
                                    ? 'Not a member yet'
                                    : orgs.length == 1
                                    ? orgs.first.name
                                    : '${orgs.first.name} + ${orgs.length - 1} more',
                                onTap: () =>
                                    context.push('/profile/organizations'),
                              ),
                              NfRow(
                                leading: const NfIconTile(
                                  icon: Icons.event_available_outlined,
                                  size: 40,
                                  radius: 12,
                                ),
                                title: 'My availability',
                                subtitle: 'Days and times you can serve',
                                onTap: () =>
                                    context.push('/profile/availability'),
                              ),
                              NfRow(
                                leading: const NfIconTile(
                                  icon: Icons.workspace_premium_outlined,
                                  size: 40,
                                  radius: 12,
                                ),
                                title: 'My certificates',
                                subtitle: certs.isEmpty
                                    ? 'Request a verified record of your hours'
                                    : '${certs.length} ${certs.length == 1 ? 'record' : 'records'}',
                                onTap: () =>
                                    context.push('/profile/certificates'),
                              ),
                              NfRow(
                                leading: const NfIconTile(
                                  icon: Icons.redeem_outlined,
                                  tone: KhidmahTone.amber,
                                  size: 40,
                                  radius: 12,
                                ),
                                title: 'Points & rewards',
                                subtitle: 'History, rewards and kudos',
                                onTap: () => context.push('/profile/growth'),
                              ),
                              NfRow(
                                leading: const NfIconTile(
                                  icon: Icons.leaderboard_outlined,
                                  tone: KhidmahTone.amber,
                                  size: 40,
                                  radius: 12,
                                ),
                                title: 'Leaderboard',
                                subtitle: 'See where you rank this month',
                                onTap: () =>
                                    context.push('/profile/leaderboard'),
                              ),
                              NfRow(
                                leading: const NfIconTile(
                                  icon: Icons.settings_outlined,
                                  tone: KhidmahTone.neutral,
                                  size: 40,
                                  radius: 12,
                                ),
                                title: 'Settings',
                                subtitle: 'Notifications, account and sign out',
                                onTap: () => context.push('/profile/settings'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.name,
    required this.avatarUrl,
    required this.city,
    required this.since,
    required this.level,
  });
  final String name;
  final String? avatarUrl;
  final String city;
  final String since;
  final int level;

  @override
  Widget build(BuildContext context) {
    final meta = [if (city.isNotEmpty) city, since].join('  ·  ');
    return NfHero(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 50),
      child: Column(
        children: [
          Row(
            children: [
              NfCircleButton(
                icon: Icons.settings_outlined,
                tooltip: 'Settings',
                dark: true,
                onTap: () => context.push('/profile/settings'),
              ),
              const Spacer(),
              Material(
                color: Colors.white.withValues(alpha: .1),
                shape: StadiumBorder(
                  side: BorderSide(color: Colors.white.withValues(alpha: .14)),
                ),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => context.push('/profile/edit'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.edit_outlined,
                          size: 16,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Edit profile',
                          style: NfType.label(
                            color: Colors.white,
                          ).copyWith(fontSize: 13.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: () => context.push('/profile/edit'),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                NfAvatar(
                  name: name,
                  imageUrl: avatarUrl,
                  size: 92,
                  tone: KhidmahTone.amber,
                ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: KhidmahColors.night, width: 3),
                    ),
                    child: const Icon(
                      Icons.photo_camera_outlined,
                      size: 15,
                      color: KhidmahColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            name,
            textAlign: TextAlign.center,
            style: NfType.h1(color: Colors.white).copyWith(fontSize: 26),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (city.isNotEmpty) ...[
                const Icon(
                  Icons.place_outlined,
                  size: 15,
                  color: KhidmahColors.lavender,
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NfType.meta(
                    color: KhidmahColors.lavender,
                    size: 13.5,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: BoxDecoration(
              color: KhidmahColors.amber,
              borderRadius: BorderRadius.circular(999),
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.star_rounded,
                  size: 15,
                  color: KhidmahColors.onAmber,
                ),
                const SizedBox(width: 5),
                Text(
                  'Level $level · ${volunteerLevelName(level)}',
                  style: NfType.label(
                    color: KhidmahColors.onAmber,
                  ).copyWith(fontSize: 13, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({
    required this.points,
    required this.shifts,
    required this.hours,
  });
  final num points;
  final int shifts;
  final double hours;

  @override
  Widget build(BuildContext context) {
    Widget cell(String value, String label) => Expanded(
      child: InkWell(
        onTap: () => context.push('/profile/growth?tab=points'),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Text(value, style: NfType.number(size: 22)),
              const SizedBox(height: 4),
              Text(label, style: NfType.label()),
            ],
          ),
        ),
      ),
    );
    final h = hours == hours.roundToDouble()
        ? hours.toStringAsFixed(0)
        : hours.toStringAsFixed(1);
    return NfCard(
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          children: [
            cell(nfNumber(points), 'points'),
            const VerticalDivider(width: 1, indent: 16, endIndent: 16),
            cell('$shifts', 'shifts'),
            const VerticalDivider(width: 1, indent: 16, endIndent: 16),
            cell(h, 'hours'),
          ],
        ),
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.points, required this.streak});
  final num points;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final level = volunteerLevel(points);
    return NfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_fire_department_rounded,
                size: 18,
                color: KhidmahColors.amber,
              ),
              const SizedBox(width: 5),
              Text(
                '$streak-week streak',
                style: NfType.rowTitle(
                  color: KhidmahColors.onAmber,
                ).copyWith(fontSize: 13.5),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${nfNumber(pointsToNextLevel(points))} pts to Level ${level + 1}',
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NfType.meta().copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          NfProgressBar(value: levelProgress(points), height: 8),
        ],
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard({
    required this.bio,
    required this.tags,
    required this.onEdit,
  });
  final String bio;
  final List<String> tags;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final unique = <String>{
      for (final t in tags)
        if (t.trim().isNotEmpty) t.trim(),
    }.toList();
    return NfCard(
      onTap: bio.isEmpty && unique.isEmpty ? onEdit : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            bio.isEmpty
                ? 'Tell teammates a little about yourself — what you love volunteering for and where you shine.'
                : bio,
            style: NfType.body(
              size: 14,
              color: bio.isEmpty ? KhidmahColors.inkMuted : KhidmahColors.ink,
            ),
          ),
          if (unique.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final t in unique)
                  Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: KhidmahColors.violetSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      t,
                      style: NfType.label(color: KhidmahColors.violet),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.a, required this.onTap});
  final Achievement a;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return NfCard(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 12),
      dashed: !a.earned,
      shadow: a.earned,
      color: a.earned ? Colors.white : Colors.transparent,
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: a.earned ? KhidmahColors.amberSoft : KhidmahColors.page,
              shape: BoxShape.circle,
              boxShadow: a.earned
                  ? const [
                      BoxShadow(color: KhidmahColors.amber, spreadRadius: 2.5),
                    ]
                  : null,
            ),
            child: Icon(
              a.icon,
              size: 22,
              color: a.earned ? KhidmahColors.onAmber : KhidmahColors.inkMuted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            a.title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: NfType.label(
              color: a.earned ? KhidmahColors.ink : KhidmahColors.inkMuted,
            ).copyWith(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
