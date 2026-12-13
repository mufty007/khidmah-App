import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/repositories/growth_repository.dart';
import 'package:khidmah/features/growth/growth_hub_page.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// Send kudos: pick a teammate, a reason and an optional message.
class SendKudosPage extends ConsumerStatefulWidget {
  const SendKudosPage({super.key});

  @override
  ConsumerState<SendKudosPage> createState() => _SendKudosPageState();
}

class _SendKudosPageState extends ConsumerState<SendKudosPage> {
  static const _reasons = [
    'team_player',
    'positive_attitude',
    'reliable',
    'leadership',
    'above_beyond',
    'great_work',
  ];

  final _message = TextEditingController();
  final _search = TextEditingController();
  Teammate? _to;
  int _reason = 0;
  bool _sending = false;

  @override
  void dispose() {
    _message.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final to = _to;
    if (to == null) return;
    setState(() => _sending = true);
    try {
      await ref
          .read(growthRepositoryProvider)
          .sendKudos(
            to: to,
            category: _reasons[_reason],
            message: _message.text,
          );
      ref.invalidate(kudosGivenCountProvider);
      if (!mounted) return;
      nfToast(context, 'Kudos sent to ${to.fullName.split(' ').first}!');
      context.canPop()
          ? context.pop()
          : context.go('/profile/growth?tab=kudos');
    } catch (e) {
      if (!mounted) return;
      final text = '$e'.toLowerCase();
      nfToast(
        context,
        text.contains('policy') || text.contains('permission')
            ? 'Only coordinators can send kudos in your organization for now.'
            : 'Couldn’t send kudos: $e',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final teammates = ref.watch(teammatesProvider);
    final q = _search.text.trim().toLowerCase();
    final firstName = _to?.fullName.split(' ').first;

    return NfPage(
      backLabel: 'Kudos',
      title: 'Send kudos',
      subtitle: 'Thank someone who made a shift better.',
      bottomBar: NfBottomBar(
        child: NfButton(
          label: firstName == null
              ? 'Choose a teammate'
              : 'Send kudos to $firstName',
          icon: Icons.favorite_rounded,
          loading: _sending,
          onPressed: _to == null ? null : _send,
        ),
      ),
      children: [
        const SizedBox(height: 22),
        Text('TO', style: NfType.overline()),
        const SizedBox(height: 10),
        teammates.when(
          loading: () => const NfLoading(padding: EdgeInsets.all(20)),
          error: (e, _) => NfNotice(
            text: 'Couldn’t load your teammates. Pull down to retry.',
            icon: Icons.cloud_off_rounded,
            tone: KhidmahTone.rose,
          ),
          data: (list) {
            if (list.isEmpty) {
              return const NfNotice(
                text:
                    'No teammates yet. Join an organization and serve a shift '
                    'to meet your team.',
                icon: Icons.groups_outlined,
                tone: KhidmahTone.violet,
              );
            }
            final shown = q.isEmpty
                ? list
                : list
                      .where((t) => t.fullName.toLowerCase().contains(q))
                      .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (list.length > 8) ...[
                  NfSearchField(
                    controller: _search,
                    hint: 'Search teammates',
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                ],
                SizedBox(
                  height: 92,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: shown.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 14),
                    itemBuilder: (_, i) {
                      final t = shown[i];
                      final selected =
                          _to?.volunteerProfileId == t.volunteerProfileId;
                      return GestureDetector(
                        onTap: () => setState(() => _to = t),
                        child: SizedBox(
                          width: 64,
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: selected
                                        ? KhidmahColors.amber
                                        : Colors.transparent,
                                    width: 2.5,
                                  ),
                                ),
                                child: NfAvatar(
                                  name: t.fullName,
                                  imageUrl: t.avatarUrl,
                                  size: 52,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                t.fullName.split(' ').first,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: NfType.label(color: KhidmahColors.ink)
                                    .copyWith(
                                      fontWeight: selected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      fontSize: 13,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 22),
        Text('FOR', style: NfType.overline()),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _reasons.length; i++)
              NfChip(
                label: kudosCategoryLabels[_reasons[i]]!,
                selected: _reason == i,
                onTap: () => setState(() => _reason = i),
              ),
          ],
        ),
        const SizedBox(height: 22),
        NfField(
          label: 'Message',
          controller: _message,
          hint: 'JazakAllah khair for jumping on the shift…',
          maxLines: 4,
          maxLength: 280,
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 8),
        Text(
          'They’ll get a notification with your message.',
          style: NfType.meta(size: 12.5),
        ),
      ],
    );
  }
}
