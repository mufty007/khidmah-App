import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/repositories/profile_repository.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Settings -> Account details: the private details coordinators rely on
/// (phone, gender, birthday, emergency contact). Name, photo, bio and skills
/// live on Edit profile; language and notifications on Settings itself.
///
/// Returns true when the details were saved.
Future<bool?> showAccountDetailsSheet(
  BuildContext context, {
  required ProfileData data,
}) {
  return showNfSheet<bool>(
    context,
    builder: (_) => _AccountDetailsSheet(data: data),
  );
}

/// Settings -> Password. Returns true when the password was changed.
Future<bool?> showChangePasswordSheet(BuildContext context) {
  return showNfSheet<bool>(
    context,
    builder: (_) => const _ChangePasswordSheet(),
  );
}

String? _phoneError(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return null;
  final digits = v.replaceAll(RegExp(r'\D'), '').length;
  if (!RegExp(r'^[+\d][\d\s().-]*$').hasMatch(v) || digits < 7) {
    return 'Enter a valid phone number';
  }
  return null;
}

class _AccountDetailsSheet extends ConsumerStatefulWidget {
  const _AccountDetailsSheet({required this.data});

  final ProfileData data;

  @override
  ConsumerState<_AccountDetailsSheet> createState() =>
      _AccountDetailsSheetState();
}

class _AccountDetailsSheetState extends ConsumerState<_AccountDetailsSheet> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.data.email);
  late final _phone = TextEditingController(text: widget.data.phone ?? '');
  late final _dobText = TextEditingController();
  late final _emergencyName = TextEditingController(
    text: widget.data.emergencyName ?? '',
  );
  late final _emergencyPhone = TextEditingController(
    text: widget.data.emergencyPhone ?? '',
  );
  late String? _gender = widget.data.gender;
  DateTime? _dob;
  bool _busy = false;

  late final List<(String, String)> _genders = [
    ('male', 'Male'),
    ('female', 'Female'),
    ('other', 'Other'),
    // Keep a value saved elsewhere (e.g. on the web) selectable, so saving
    // here never erases it.
    if (_gender != null && !{'male', 'female', 'other'}.contains(_gender))
      (_gender!, _gender!),
  ];

  @override
  void initState() {
    super.initState();
    final raw = widget.data.dateOfBirth;
    _dob = raw == null ? null : DateTime.tryParse(raw);
    _showDob();
  }

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    _dobText.dispose();
    _emergencyName.dispose();
    _emergencyPhone.dispose();
    super.dispose();
  }

  void _showDob() {
    _dobText.text = _dob == null ? '' : DateFormat.yMMMMd().format(_dob!);
  }

  Future<void> _pickDob() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1920),
      lastDate: now,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      helpText: 'Date of birth',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dob = picked;
      _showDob();
    });
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(profileRepositoryProvider)
          .saveAccountDetails(
            profileId: widget.data.profileId,
            phone: _phone.text,
            gender: _gender,
            dateOfBirth: _dob == null
                ? null
                : DateFormat('yyyy-MM-dd').format(_dob!),
            emergencyName: _emergencyName.text,
            emergencyPhone: _emergencyPhone.text,
          );
      ref.invalidate(profileDataProvider);
      ref.invalidate(headerProfileProvider);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      nfToast(
        context,
        'Couldn’t save your details. Check your connection and try again.',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Form(
        key: _form,
        child: NfSheetBody(
          title: 'Account details',
          subtitle: 'Phone, birthday and emergency contact',
          footer: NfButton(
            label: 'Save changes',
            loading: _busy,
            onPressed: _busy ? null : _save,
          ),
          children: [
            NfField(
              label: 'Email',
              controller: _email,
              icon: Icons.mail_outline_rounded,
              enabled: false,
            ),
            const SizedBox(height: 16),
            NfField(
              label: 'Phone',
              controller: _phone,
              icon: Icons.phone_outlined,
              hint: 'Mobile number',
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.telephoneNumber],
              validator: _phoneError,
              enabled: !_busy,
            ),
            const SizedBox(height: 16),
            NfSelectField<String>(
              label: 'Gender',
              icon: Icons.person_outline_rounded,
              value: _gender,
              options: _genders,
              onChanged: (v) => setState(() => _gender = v),
            ),
            const SizedBox(height: 4),
            Text(
              'Some shifts are for brothers or sisters only.',
              style: NfType.meta(size: 12.5),
            ),
            const SizedBox(height: 16),
            NfField(
              label: 'Date of birth',
              controller: _dobText,
              icon: Icons.cake_outlined,
              hint: 'Add your birthday',
              readOnly: true,
              onTap: _busy ? null : _pickDob,
              enabled: !_busy,
              trailing: const Icon(
                Icons.calendar_month_outlined,
                color: KhidmahColors.inkMuted,
              ),
            ),
            const SizedBox(height: 26),
            Text('EMERGENCY CONTACT', style: NfType.overline()),
            const SizedBox(height: 12),
            NfField(
              label: 'Name',
              controller: _emergencyName,
              icon: Icons.badge_outlined,
              hint: 'Who should we call?',
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              enabled: !_busy,
            ),
            const SizedBox(height: 16),
            NfField(
              label: 'Phone',
              controller: _emergencyPhone,
              icon: Icons.phone_in_talk_outlined,
              hint: 'Their phone number',
              keyboardType: TextInputType.phone,
              validator: _phoneError,
              enabled: !_busy,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChangePasswordSheet extends ConsumerStatefulWidget {
  const _ChangePasswordSheet();

  @override
  ConsumerState<_ChangePasswordSheet> createState() =>
      _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends ConsumerState<_ChangePasswordSheet> {
  static const _minLength = 8;

  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _show = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  /// Accounts created with Google have no Khidmah password.
  bool get _hasPassword {
    final providers = ref
        .read(authRepositoryProvider)
        .currentUser
        ?.appMetadata['providers'];
    if (providers is List) return providers.contains('email');
    return true;
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final email = ref.read(authRepositoryProvider).currentUser?.email;
    if (email == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(profileRepositoryProvider)
          .updatePassword(
            email: email,
            currentPassword: _current.text,
            newPassword: _next.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AuthException catch (e) {
      final msg = e.message.toLowerCase();
      setState(() {
        _busy = false;
        _error = msg.contains('invalid login')
            ? 'Your current password isn’t right.'
            : msg.contains('different') || msg.contains('same')
            ? 'Choose a password you haven’t used here before.'
            : msg.contains('weak') || msg.contains('password should')
            ? 'That password is too easy to guess. Try a longer one.'
            : 'Couldn’t change your password. Please try again.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Couldn’t reach Khidmah. Check your connection.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasPassword) {
      return NfSheetBody(
        title: 'Password',
        footer: NfButton(
          label: 'Close',
          style: NfButtonStyle.outline,
          onPressed: () => Navigator.of(context).pop(),
        ),
        children: const [
          NfNotice(
            icon: Icons.info_outline_rounded,
            tone: KhidmahTone.blue,
            text:
                'You sign in with Google, so your account has no separate '
                'Khidmah password. Manage your sign-in from your Google '
                'account.',
          ),
        ],
      );
    }

    final eye = IconButton(
      tooltip: _show ? 'Hide passwords' : 'Show passwords',
      onPressed: () => setState(() => _show = !_show),
      icon: Icon(
        _show ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        color: KhidmahColors.inkMuted,
      ),
    );

    return PopScope(
      canPop: !_busy,
      child: Form(
        key: _form,
        child: NfSheetBody(
          title: 'Change password',
          footer: NfButton(
            label: 'Update password',
            loading: _busy,
            onPressed: _busy ? null : _submit,
          ),
          children: [
            NfField(
              label: 'Current password',
              controller: _current,
              icon: Icons.lock_outline_rounded,
              obscure: !_show,
              trailing: eye,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.next,
              enabled: !_busy,
              validator: (v) =>
                  (v ?? '').isEmpty ? 'Enter your current password' : null,
            ),
            const SizedBox(height: 16),
            NfField(
              label: 'New password',
              controller: _next,
              icon: Icons.key_outlined,
              hint: 'At least $_minLength characters',
              obscure: !_show,
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.next,
              enabled: !_busy,
              validator: (v) {
                final p = v ?? '';
                if (p.length < _minLength) {
                  return 'Use at least $_minLength characters';
                }
                if (p == _current.text) {
                  return 'Pick a different password from your current one';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            NfField(
              label: 'Confirm new password',
              controller: _confirm,
              icon: Icons.key_outlined,
              obscure: !_show,
              autofillHints: const [AutofillHints.newPassword],
              enabled: !_busy,
              onSubmitted: (_) => _submit(),
              validator: (v) =>
                  v != _next.text ? 'Passwords don’t match' : null,
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              NfNotice(
                icon: Icons.error_outline_rounded,
                tone: KhidmahTone.rose,
                text: _error!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
