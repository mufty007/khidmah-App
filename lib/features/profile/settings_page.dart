import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/services/push_notification_service.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/org_public_url.dart';
import 'package:khidmah/data/repositories/profile_repository.dart';
import 'package:khidmah/features/profile/widgets/profile_settings_sheet.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';
import 'package:url_launcher/url_launcher.dart';

/// Notifications, preferences, privacy, account and sign out.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  Map<String, dynamic>? _prefs;
  String? _language;

  Future<void> _save(ProfileData data) async {
    try {
      await ref
          .read(profileRepositoryProvider)
          .saveProfile(
            data.copyWith(notificationPreferences: _prefs, language: _language),
          );
      ref.invalidate(profileDataProvider);
    } catch (_) {
      if (mounted) nfToast(context, 'Couldn’t save that setting.', error: true);
    }
  }

  bool _on(String key, {bool fallback = true}) {
    final v = _prefs?[key];
    return v is bool ? v : fallback;
  }

  void _toggle(ProfileData data, String key, bool v) {
    setState(() => _prefs = {...?_prefs, key: v});
    _save(data);
  }

  Future<void> _open(String path) async {
    final ok = await launchUrl(
      Uri.parse('$kWebAppBaseUrl$path'),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) {
      nfToast(context, 'Couldn’t open that page.', error: true);
    }
  }

  Future<void> _signOut() async {
    final yes = await showNfSheet<bool>(
      context,
      builder: (ctx) => NfSheetBody(
        title: 'Sign out?',
        subtitle: 'You can sign back in any time.',
        footer: Row(
          children: [
            Expanded(
              child: NfButton(
                label: 'Cancel',
                style: NfButtonStyle.outline,
                onPressed: () => Navigator.of(ctx).pop(false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: NfButton(
                label: 'Sign out',
                style: NfButtonStyle.danger,
                onPressed: () => Navigator.of(ctx).pop(true),
              ),
            ),
          ],
        ),
        children: const [],
      ),
    );
    if (yes != true) return;
    await ref.read(pushNotificationServiceProvider).unregister();
    await ref.read(authRepositoryProvider).signOut();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileDataProvider);
    final header = ref.watch(headerProfileProvider).valueOrNull;

    return profile.when(
      loading: () => const Scaffold(body: NfLoading()),
      error: (_, _) => Scaffold(
        body: Center(
          child: NfError(onRetry: () => ref.invalidate(profileDataProvider)),
        ),
      ),
      data: (data) {
        _prefs ??= Map<String, dynamic>.from(data.notificationPreferences);
        _language ??= data.language ?? 'en';

        Widget section(String label, List<Widget> rows) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
              child: Text(label, style: NfType.overline()),
            ),
            NfListCard(children: rows),
          ],
        );

        return NfPage(
          backLabel: 'Profile',
          title: 'Settings',
          children: [
            const SizedBox(height: 18),
            NfCard(
              onTap: () => context.push('/profile/edit'),
              child: Row(
                children: [
                  NfAvatar(
                    name: data.fullName,
                    imageUrl: header?['avatar_url'],
                    size: 52,
                    tone: KhidmahTone.amber,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(data.fullName, style: NfType.title()),
                        Text(data.email, style: NfType.meta()),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: KhidmahColors.inkMuted,
                  ),
                ],
              ),
            ),
            section('NOTIFICATIONS', [
              NfSwitchRow(
                icon: Icons.notifications_active_outlined,
                tone: KhidmahTone.violet,
                title: 'Push notifications',
                subtitle: 'Alerts on this phone',
                value: _on('mobile_push'),
                onChanged: (v) => _toggle(data, 'mobile_push', v),
              ),
              NfSwitchRow(
                icon: Icons.chat_bubble_outline_rounded,
                tone: KhidmahTone.green,
                title: 'Messages',
                subtitle: 'New chat messages',
                value: _on('message_alerts'),
                onChanged: (v) => _toggle(data, 'message_alerts', v),
              ),
              NfSwitchRow(
                icon: Icons.alarm_rounded,
                tone: KhidmahTone.amber,
                title: 'Shift reminders',
                subtitle: '2 hours before each shift',
                value: _on('shift_reminders'),
                onChanged: (v) => _toggle(data, 'shift_reminders', v),
              ),
              NfSwitchRow(
                icon: Icons.mosque_outlined,
                title: 'Prayer-time alerts',
                subtitle: 'When a shift overlaps a prayer',
                value: _on('prayer_alerts'),
                onChanged: (v) => _toggle(data, 'prayer_alerts', v),
              ),
              NfSwitchRow(
                icon: Icons.favorite_border_rounded,
                tone: KhidmahTone.rose,
                title: 'Kudos & points',
                subtitle: 'When you earn or receive',
                value: _on('points_alerts'),
                onChanged: (v) => _toggle(data, 'points_alerts', v),
              ),
              NfSwitchRow(
                icon: Icons.mail_outline_rounded,
                tone: KhidmahTone.blue,
                title: 'Email updates',
                subtitle: 'Shift confirmations and news by email',
                value: _on('email_notifications'),
                onChanged: (v) => _toggle(data, 'email_notifications', v),
              ),
            ]),
            section('PREFERENCES', [
              Padding(
                padding: const EdgeInsets.all(16),
                child: NfSelectField<String>(
                  label: 'Language',
                  icon: Icons.translate_rounded,
                  value: _language,
                  options: const [
                    ('en', 'English'),
                    ('ar', 'العربية · Arabic'),
                    ('ur', 'اردو · Urdu'),
                  ],
                  onChanged: (v) {
                    setState(() => _language = v);
                    _save(data);
                  },
                ),
              ),
              NfSwitchRow(
                icon: Icons.nightlight_round,
                tone: KhidmahTone.night,
                title: 'Ramadan mode',
                subtitle: 'Evening & night suggestions',
                value: _on('ramadan_mode', fallback: false),
                onChanged: (v) => _toggle(data, 'ramadan_mode', v),
              ),
            ]),
            section('PRIVACY', [
              NfSwitchRow(
                icon: Icons.leaderboard_outlined,
                tone: KhidmahTone.amber,
                title: 'Show me on leaderboards',
                value: _on('leaderboard_visible'),
                onChanged: (v) => _toggle(data, 'leaderboard_visible', v),
              ),
            ]),
            section('ACCOUNT', [
              NfRow(
                leading: const NfIconTile(
                  icon: Icons.badge_outlined,
                  size: 40,
                  radius: 12,
                ),
                title: 'Account details',
                subtitle: 'Phone, birthday, emergency contact, password',
                onTap: () => showProfileSettingsSheet(
                  context,
                  ref,
                  data: data,
                  initialTab: 0,
                ),
              ),
              NfRow(
                leading: const NfIconTile(
                  icon: Icons.event_available_outlined,
                  size: 40,
                  radius: 12,
                ),
                title: 'My availability',
                onTap: () => context.push('/profile/availability'),
              ),
            ]),
            section('SUPPORT', [
              NfRow(
                leading: const NfIconTile(
                  icon: Icons.help_outline_rounded,
                  tone: KhidmahTone.neutral,
                  size: 40,
                  radius: 12,
                ),
                title: 'Help centre',
                onTap: () => _open('/help'),
              ),
              NfRow(
                leading: const NfIconTile(
                  icon: Icons.description_outlined,
                  tone: KhidmahTone.neutral,
                  size: 40,
                  radius: 12,
                ),
                title: 'Terms & privacy',
                onTap: () => _open('/privacy'),
              ),
            ]),
            const SizedBox(height: 22),
            NfButton(
              label: 'Sign out',
              icon: Icons.logout_rounded,
              style: NfButtonStyle.outline,
              onPressed: _signOut,
            ),
          ],
        );
      },
    );
  }
}
