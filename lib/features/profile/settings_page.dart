import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/services/in_app_notification_service.dart';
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
  /// Values changed on this screen, shown at once while they save. Everything
  /// else is read from the latest profile, so a change made on another screen
  /// is never undone from here.
  final Map<String, bool> _pending = {};
  String? _pendingLanguage;

  bool _on(ProfileData data, String key, {bool fallback = true}) {
    final v = _pending[key] ?? data.notificationPreferences[key];
    return v is bool ? v : fallback;
  }

  Future<void> _toggle(ProfileData data, String key, bool v) async {
    setState(() => _pending[key] = v);
    try {
      await ref.read(profileRepositoryProvider).setPreferences(data.profileId, {
        key: v,
      });
      ref.invalidate(profileDataProvider);
    } catch (_) {
      if (!mounted) return;
      // Only roll back if no newer tap replaced this value meanwhile.
      if (_pending[key] == v) setState(() => _pending.remove(key));
      nfToast(context, 'Couldn’t save that setting.', error: true);
    }
  }

  Future<void> _setLanguage(ProfileData data, String language) async {
    setState(() => _pendingLanguage = language);
    try {
      await ref
          .read(profileRepositoryProvider)
          .setPreferredLanguage(data.profileId, language);
      ref.invalidate(profileDataProvider);
    } catch (_) {
      if (!mounted) return;
      if (_pendingLanguage == language) {
        setState(() => _pendingLanguage = null);
      }
      nfToast(context, 'Couldn’t save your language.', error: true);
    }
  }

  Future<void> _editAccountDetails(ProfileData data) async {
    final saved = await showAccountDetailsSheet(context, data: data);
    if (saved == true && mounted) nfToast(context, 'Account details saved');
  }

  Future<void> _changePassword() async {
    final changed = await showChangePasswordSheet(context);
    if (changed == true && mounted) nfToast(context, 'Password updated');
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

  Future<void> _deleteAccount() async {
    final deleted = await showNfSheet<bool>(
      context,
      builder: (_) => const _DeleteAccountSheet(),
    );
    if (deleted != true) return;
    // The server already dropped this phone's push registration; this just
    // resets the local state.
    await ref.read(pushNotificationServiceProvider).unregister();
    if (mounted) context.go('/login');
    scaffoldMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Your account has been deleted.'),
          backgroundColor: KhidmahColors.night,
        ),
      );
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
                value: _on(data, 'mobile_push'),
                onChanged: (v) => _toggle(data, 'mobile_push', v),
              ),
              NfSwitchRow(
                icon: Icons.chat_bubble_outline_rounded,
                tone: KhidmahTone.green,
                title: 'Messages',
                subtitle: 'New chat messages',
                value: _on(data, 'message_alerts'),
                onChanged: (v) => _toggle(data, 'message_alerts', v),
              ),
              NfSwitchRow(
                icon: Icons.alarm_rounded,
                tone: KhidmahTone.amber,
                title: 'Shift reminders',
                subtitle: '2 hours before each shift',
                value: _on(data, 'shift_reminders'),
                onChanged: (v) => _toggle(data, 'shift_reminders', v),
              ),
              NfSwitchRow(
                icon: Icons.mosque_outlined,
                title: 'Prayer-time alerts',
                subtitle: 'When a shift overlaps a prayer',
                value: _on(data, 'prayer_alerts'),
                onChanged: (v) => _toggle(data, 'prayer_alerts', v),
              ),
              NfSwitchRow(
                icon: Icons.favorite_border_rounded,
                tone: KhidmahTone.rose,
                title: 'Kudos & points',
                subtitle: 'When you earn or receive',
                value: _on(data, 'points_alerts'),
                onChanged: (v) => _toggle(data, 'points_alerts', v),
              ),
              NfSwitchRow(
                icon: Icons.mail_outline_rounded,
                tone: KhidmahTone.blue,
                title: 'Email updates',
                subtitle: 'Shift confirmations and news by email',
                value: _on(data, 'email_notifications'),
                onChanged: (v) => _toggle(data, 'email_notifications', v),
              ),
            ]),
            section('PREFERENCES', [
              Padding(
                padding: const EdgeInsets.all(16),
                child: NfSelectField<String>(
                  label: 'Language',
                  icon: Icons.translate_rounded,
                  value: _pendingLanguage ?? data.language ?? 'en',
                  options: const [
                    ('en', 'English'),
                    ('ar', 'العربية · Arabic'),
                    ('ur', 'اردو · Urdu'),
                  ],
                  onChanged: (v) => _setLanguage(data, v),
                ),
              ),
              NfSwitchRow(
                icon: Icons.nightlight_round,
                tone: KhidmahTone.night,
                title: 'Ramadan mode',
                subtitle: 'Evening & night suggestions',
                value: _on(data, 'ramadan_mode', fallback: false),
                onChanged: (v) => _toggle(data, 'ramadan_mode', v),
              ),
            ]),
            section('PRIVACY', [
              NfSwitchRow(
                icon: Icons.leaderboard_outlined,
                tone: KhidmahTone.amber,
                title: 'Show me on leaderboards',
                value: _on(data, 'leaderboard_visible'),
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
                subtitle: 'Phone, birthday, emergency contact',
                onTap: () => _editAccountDetails(data),
              ),
              NfRow(
                leading: const NfIconTile(
                  icon: Icons.lock_outline_rounded,
                  size: 40,
                  radius: 12,
                ),
                title: 'Password',
                subtitle: 'Change the password you sign in with',
                onTap: _changePassword,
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
              NfRow(
                leading: const NfIconTile(
                  icon: Icons.person_remove_outlined,
                  tone: KhidmahTone.rose,
                  size: 40,
                  radius: 12,
                ),
                title: 'Delete account',
                subtitle: 'Permanently remove your account and personal data',
                titleStyle: NfType.rowTitle(color: KhidmahColors.danger),
                onTap: _deleteAccount,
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

/// Confirms and performs account deletion. Pops `true` once the server has
/// deleted the account.
class _DeleteAccountSheet extends ConsumerStatefulWidget {
  const _DeleteAccountSheet();

  @override
  ConsumerState<_DeleteAccountSheet> createState() =>
      _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends ConsumerState<_DeleteAccountSheet> {
  static const _confirmWord = 'DELETE';
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  bool get _armed => _confirm.text.trim().toUpperCase() == _confirmWord;

  @override
  void initState() {
    super.initState();
    _confirm.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).deleteAccount();
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error =
            'We couldn’t delete your account right now. Check your '
            'connection and try again. If it keeps happening, contact '
            'support from the Help centre.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: NfSheetBody(
        title: 'Delete your account?',
        subtitle: 'This is permanent and can’t be undone.',
        footer: Row(
          children: [
            Expanded(
              child: NfButton(
                label: 'Cancel',
                style: NfButtonStyle.outline,
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: NfButton(
                label: 'Delete',
                style: NfButtonStyle.danger,
                loading: _busy,
                onPressed: _armed && !_busy ? _delete : null,
              ),
            ),
          ],
        ),
        children: [
          const NfNotice(
            icon: Icons.warning_amber_rounded,
            tone: KhidmahTone.rose,
            text:
                'Your login, profile details, photo, skills, preferences and '
                'the photos you sent in chats will be deleted. You will be '
                'signed out on every device.\n\n'
                'Organizations you volunteered with may keep anonymous '
                'records of past shifts and hours for their own reporting.',
          ),
          const SizedBox(height: 18),
          NfField(
            label: 'Type $_confirmWord to confirm',
            controller: _confirm,
            hint: _confirmWord,
            icon: Icons.keyboard_outlined,
            enabled: !_busy,
            textCapitalization: TextCapitalization.characters,
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            NfNotice(
              icon: Icons.error_outline_rounded,
              tone: KhidmahTone.rose,
              text: _error!,
            ),
          ],
        ],
      ),
    );
  }
}
