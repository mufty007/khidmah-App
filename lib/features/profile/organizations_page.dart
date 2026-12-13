import 'package:khidmah/features/shared/widgets/nightfall.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/repositories/profile_repository.dart';
import 'package:khidmah/features/profile/widgets/certificate_helpers.dart';
import 'package:khidmah/features/profile/widgets/organization_featured_card.dart';
import 'package:khidmah/features/profile/widgets/profile_subpage_header.dart';
import 'package:khidmah/features/shared/widgets/khidmah_empty_state.dart';

class OrganizationsPage extends ConsumerWidget {
  const OrganizationsPage({super.key});

  static OrganizationMembership? _homeBase(List<OrganizationMembership> list) {
    if (list.isEmpty) return null;
    final sorted = List<OrganizationMembership>.from(list)
      ..sort((a, b) {
        final aDate = DateTime.tryParse(a.joinedAt ?? '');
        final bDate = DateTime.tryParse(b.joinedAt ?? '');
        if (aDate != null && bDate != null) {
          return aDate.compareTo(bDate);
        }
        if (aDate != null) return -1;
        if (bDate != null) return 1;
        return b.shiftCount.compareTo(a.shiftCount);
      });
    return sorted.first;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memberships = ref.watch(organizationMembershipsProvider);

    return ColoredBox(
      color: KhidmahColors.discoverBackground,
      child: memberships.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: KhidmahColors.primary),
        ),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 48,
                  color: KhidmahColors.muted,
                ),
                const SizedBox(height: 16),
                Text(
                  'Could not load organizations',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  '$e',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    ref.invalidate(organizationMembershipsProvider);
                    ref.invalidate(organizationsProvider);
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (list) {
          final homeBase = _homeBase(list);
          final others = homeBase == null
              ? <OrganizationMembership>[]
              : list.where((m) => m.id != homeBase.id).toList();

          return RefreshIndicator(
            color: KhidmahColors.primary,
            onRefresh: () async {
              ref.invalidate(organizationMembershipsProvider);
              ref.invalidate(organizationsProvider);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: ProfileSubpageHeader(
                    title: 'My Organizations',
                    subtitle: list.isEmpty
                        ? 'Join organizations through volunteer opportunities'
                        : '${list.length} ${list.length == 1 ? 'organization' : 'organizations'} · points are earned per organization',
                    onBack: () => context.pop(),
                  ),
                ),
                if (list.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: KhidmahEmptyState(
                      icon: Icons.business_outlined,
                      title: 'No organizations yet',
                      subtitle:
                          'Sign up for an opportunity to join an organization.',
                    ),
                  )
                else ...[
                  const SliverToBoxAdapter(child: SizedBox(height: 16)),
                  if (homeBase != null)
                    SliverToBoxAdapter(
                      child: OrganizationFeaturedCard(
                        membership: homeBase,
                        onOpen: () => openOrganizationPublicPage(
                          context,
                          slug: homeBase.slug,
                          publicUrl: homeBase.publicUrl,
                        ),
                      ),
                    ),
                  if (others.isNotEmpty) ...[
                    const SliverToBoxAdapter(child: SizedBox(height: 12)),
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => OrganizationListCard(
                          membership: others[i],
                          onOpen: () => openOrganizationPublicPage(
                            context,
                            slug: others[i].slug,
                            publicUrl: others[i].publicUrl,
                          ),
                        ),
                        childCount: others.length,
                      ),
                    ),
                  ],
                  SliverToBoxAdapter(
                    child: SizedBox(height: nfScrollBottom(context)),
                  ),
                  SliverToBoxAdapter(
                    child: OrganizationFindCard(
                      onTap: () => context.push('/discover'),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(height: nfScrollBottom(context)),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
