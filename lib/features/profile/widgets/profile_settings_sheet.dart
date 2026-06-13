import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/data/repositories/profile_repository.dart';

Future<void> showProfileSettingsSheet(
  BuildContext context,
  WidgetRef ref, {
  required ProfileData data,
  required int initialTab,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollController) => _ProfileSettingsSheetBody(
        data: data,
        initialTab: initialTab,
        scrollController: scrollController,
      ),
    ),
  );
}

class _ProfileSettingsSheetBody extends ConsumerStatefulWidget {
  const _ProfileSettingsSheetBody({
    required this.data,
    required this.initialTab,
    required this.scrollController,
  });

  final ProfileData data;
  final int initialTab;
  final ScrollController scrollController;

  @override
  ConsumerState<_ProfileSettingsSheetBody> createState() =>
      _ProfileSettingsSheetBodyState();
}

class _ProfileSettingsSheetBodyState
    extends ConsumerState<_ProfileSettingsSheetBody> {
  late int _tab;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emergencyNameCtrl;
  late final TextEditingController _emergencyPhoneCtrl;
  late final TextEditingController _currentPwCtrl;
  late final TextEditingController _newPwCtrl;
  late final TextEditingController _skillsCtrl;
  String? _gender;
  DateTime? _dob;
  String? _language;
  Map<String, dynamic> _notifPrefs = {};

  static const _tabs = [
    'Personal',
    'Security',
    'Skills',
    'Emergency',
  ];

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, _tabs.length - 1);
    final d = widget.data;
    _nameCtrl = TextEditingController(text: d.fullName);
    _phoneCtrl = TextEditingController(text: d.phone ?? '');
    _emergencyNameCtrl = TextEditingController(text: d.emergencyName ?? '');
    _emergencyPhoneCtrl = TextEditingController(text: d.emergencyPhone ?? '');
    _currentPwCtrl = TextEditingController();
    _newPwCtrl = TextEditingController();
    _skillsCtrl = TextEditingController(text: d.skills.join(', '));
    _gender = d.gender;
    _language = d.language ?? 'en';
    if (d.dateOfBirth != null) {
      _dob = DateTime.tryParse(d.dateOfBirth!);
    }
    _notifPrefs = Map<String, dynamic>.from(d.notificationPreferences);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emergencyNameCtrl.dispose();
    _emergencyPhoneCtrl.dispose();
    _currentPwCtrl.dispose();
    _newPwCtrl.dispose();
    _skillsCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final updated = widget.data.copyWith(
      fullName: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      gender: _gender,
      dateOfBirth: _dob?.toIso8601String().substring(0, 10),
      language: _language,
      skills: _skillsCtrl.text
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(),
      emergencyName: _emergencyNameCtrl.text.trim(),
      emergencyPhone: _emergencyPhoneCtrl.text.trim(),
      notificationPreferences: _notifPrefs,
    );
    await ref.read(profileRepositoryProvider).saveProfile(updated);
    ref.invalidate(profileDataProvider);
    ref.invalidate(headerProfileProvider);
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved')),
      );
    }
  }

  Future<void> _changePassword() async {
    try {
      await ref.read(profileRepositoryProvider).updatePassword(
            email: widget.data.email,
            currentPassword: _currentPwCtrl.text,
            newPassword: _newPwCtrl.text,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password updated')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Text(
                'Preferences',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              TextButton(onPressed: _save, child: const Text('Save')),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: List.generate(_tabs.length, (i) {
              final selected = i == _tab;
              return Padding(
                padding: EdgeInsets.only(right: i < _tabs.length - 1 ? 8 : 0),
                child: ChoiceChip(
                  label: Text(_tabs[i]),
                  selected: selected,
                  onSelected: (_) => setState(() => _tab = i),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView(
            controller: widget.scrollController,
            padding: const EdgeInsets.all(16),
            children: switch (_tab) {
              0 => [
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: widget.data.email,
                    enabled: false,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phoneCtrl,
                    decoration: const InputDecoration(labelText: 'Phone'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _gender,
                    decoration: const InputDecoration(labelText: 'Gender'),
                    items: const [
                      DropdownMenuItem(value: 'male', child: Text('Male')),
                      DropdownMenuItem(
                        value: 'female',
                        child: Text('Female'),
                      ),
                      DropdownMenuItem(value: 'other', child: Text('Other')),
                    ],
                    onChanged: (v) => setState(() => _gender = v),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _dob ?? DateTime(2000),
                        firstDate: DateTime(1920),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) setState(() => _dob = picked);
                    },
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    label: Text(
                      _dob == null
                          ? 'Date of birth'
                          : DateFormat.yMMMd().format(_dob!),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _language,
                    decoration: const InputDecoration(
                      labelText: 'Preferred language',
                    ),
                    items: const [
                      DropdownMenuItem(value: 'en', child: Text('English')),
                      DropdownMenuItem(value: 'ar', child: Text('Arabic')),
                      DropdownMenuItem(value: 'ur', child: Text('Urdu')),
                    ],
                    onChanged: (v) => setState(() => _language = v),
                  ),
                ],
              1 => [
                  TextField(
                    controller: _currentPwCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Current password',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _newPwCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'New password',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _changePassword,
                    child: const Text('Update password'),
                  ),
                ],
              2 => [
                  TextField(
                    controller: _skillsCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Skills (comma-separated)',
                      hintText: 'e.g. First Aid, Teaching, Arabic',
                    ),
                    maxLines: 3,
                  ),
                ],
              _ => [
                  TextField(
                    controller: _emergencyNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Emergency contact name',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _emergencyPhoneCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Emergency contact phone',
                    ),
                  ),
                ],
            },
          ),
        ),
      ],
    );
  }
}

Future<void> showNotificationPrefsSheet(
  BuildContext context,
  WidgetRef ref, {
  required ProfileData data,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _NotificationPrefsSheet(data: data),
  );
}

class _NotificationPrefsSheet extends ConsumerStatefulWidget {
  const _NotificationPrefsSheet({required this.data});

  final ProfileData data;

  @override
  ConsumerState<_NotificationPrefsSheet> createState() =>
      _NotificationPrefsSheetState();
}

class _NotificationPrefsSheetState
    extends ConsumerState<_NotificationPrefsSheet> {
  late Map<String, dynamic> _notifPrefs;

  @override
  void initState() {
    super.initState();
    _notifPrefs =
        Map<String, dynamic>.from(widget.data.notificationPreferences);
  }

  Future<void> _save() async {
    final updated = ProfileData(
      profileId: widget.data.profileId,
      volunteerProfileId: widget.data.volunteerProfileId,
      fullName: widget.data.fullName,
      email: widget.data.email,
      phone: widget.data.phone,
      gender: widget.data.gender,
      dateOfBirth: widget.data.dateOfBirth,
      language: widget.data.language,
      skills: widget.data.skills,
      emergencyName: widget.data.emergencyName,
      emergencyPhone: widget.data.emergencyPhone,
      notificationPreferences: _notifPrefs,
    );
    await ref.read(profileRepositoryProvider).saveProfile(updated);
    ref.invalidate(profileDataProvider);
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification preferences saved')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Notifications',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              TextButton(onPressed: _save, child: const Text('Save')),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          SwitchListTile(
            title: const Text('Shift reminders'),
            value: _notifPrefs['shift_reminders'] != false,
            onChanged: (v) => setState(() {
              _notifPrefs['shift_reminders'] = v;
            }),
          ),
          SwitchListTile(
            title: const Text('Email notifications'),
            value: _notifPrefs['email_notifications'] != false,
            onChanged: (v) => setState(() {
              _notifPrefs['email_notifications'] = v;
            }),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
