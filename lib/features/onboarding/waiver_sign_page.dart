import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/onboarding_models.dart';
import 'package:khidmah/features/shared/widgets/khidmah_html.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// Review and sign one waiver. Guardian waivers are sent to a parent email.
class WaiverSignPage extends ConsumerStatefulWidget {
  const WaiverSignPage({super.key, required this.waiverId});

  final String waiverId;

  @override
  ConsumerState<WaiverSignPage> createState() => _WaiverSignPageState();
}

class _WaiverSignPageState extends ConsumerState<WaiverSignPage> {
  final _name = TextEditingController();
  final _guardianEmail = TextEditingController();
  bool _agreed = false;
  bool _saving = false;
  bool _seeded = false;
  bool _waiverTried = false;
  WaiverItem? _fallbackWaiver;
  Timer? _waitPoll;

  Future<void> _loadWaiver() async {
    if (_waiverTried) return;
    _waiverTried = true;
    final waiver = await ref
        .read(onboardingRepositoryProvider)
        .fetchWaiver(widget.waiverId);
    if (mounted) setState(() => _fallbackWaiver = waiver);
  }

  @override
  void dispose() {
    _waitPoll?.cancel();
    _name.dispose();
    _guardianEmail.dispose();
    super.dispose();
  }

  void _syncWaitPoll(bool waiting) {
    if (waiting) {
      _waitPoll ??= Timer.periodic(const Duration(seconds: 8), (_) {
        if (mounted) ref.invalidate(onboardingSnapshotProvider);
      });
      return;
    }
    _waitPoll?.cancel();
    _waitPoll = null;
  }

  Future<void> _sign(WaiverItem waiver) async {
    if (_saving) return;
    if (_name.text.trim().isEmpty || !_agreed) {
      nfToast(
        context,
        'Type your full name and accept the terms.',
        error: true,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(onboardingRepositoryProvider)
          .signWaiver(waiver: waiver, signedName: _name.text);
      ref.invalidate(onboardingSnapshotProvider);
      if (!mounted) return;
      nfToast(context, 'Waiver signed and sent for review.');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/profile/onboarding');
      }
    } catch (e) {
      if (mounted) {
        nfToast(context, 'Couldn’t record the signature. $e', error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _sendToParent(WaiverItem waiver) async {
    if (_saving) return;
    if (_name.text.trim().length < 2) {
      nfToast(context, 'Enter the student name.', error: true);
      return;
    }
    final email = _guardianEmail.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      nfToast(context, 'Enter the parent or guardian email.', error: true);
      return;
    }
    if (!_agreed) {
      nfToast(context, 'Read the agreement before sending it to a parent.', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(onboardingRepositoryProvider).requestGuardianSignature(
        waiver: waiver,
        studentName: _name.text,
        guardianEmail: email,
      );
      ref.invalidate(onboardingSnapshotProvider);
      if (!mounted) return;
      nfToast(context, 'Sent. Your parent or guardian will get an email link.');
    } catch (e) {
      if (mounted) {
        final message = e is StateError ? e.message : 'Couldn’t send that.';
        nfToast(context, message, error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(onboardingSnapshotProvider);
    return snap.when(
      loading: () => const Scaffold(
        backgroundColor: KhidmahColors.page,
        body: NfLoading(),
      ),
      error: (_, _) => Scaffold(
        backgroundColor: KhidmahColors.page,
        body: Center(
          child: NfError(
            onRetry: () => ref.invalidate(onboardingSnapshotProvider),
          ),
        ),
      ),
      data: (data) {
        WaiverItem? waiver;
        for (final w in data.waivers) {
          if (w.id == widget.waiverId) waiver = w;
        }
        waiver ??= _fallbackWaiver;
        if (waiver == null) {
          if (!_waiverTried) {
            WidgetsBinding.instance.addPostFrameCallback((_) => _loadWaiver());
            return const Scaffold(
              backgroundColor: KhidmahColors.page,
              body: NfLoading(),
            );
          }
          return NfPage(
            backLabel: 'Onboarding',
            onBack: () => context.canPop()
                ? context.pop()
                : context.go('/profile/onboarding'),
            title: 'Waiver',
            children: const [
              SizedBox(height: 24),
              NfEmpty(
                icon: Icons.draw_outlined,
                title: 'This waiver isn’t available',
                message: 'It may have been turned off by the organization.',
              ),
            ],
          );
        }

        final signed = data.waiverIsSigned(waiver);
        final sig = data.signatureFor(waiver);
        final pending = data.pendingGuardianRequest(waiver);
        final looksHtml = waiver.body.contains('<');
        final guardian = waiver.requiresGuardian;
        final waiting = !signed && pending != null;

        if (!_seeded) {
          _seeded = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            if (_name.text.isEmpty) {
              _name.text = pending?.studentName.isNotEmpty == true
                  ? pending!.studentName
                  : data.fullName;
            }
            if (_guardianEmail.text.isEmpty && pending != null) {
              _guardianEmail.text = pending.guardianEmail;
            }
            _syncWaitPoll(waiting);
          });
        } else {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            if (_guardianEmail.text.isEmpty && pending != null) {
              _guardianEmail.text = pending.guardianEmail;
            }
            _syncWaitPoll(waiting);
          });
        }

        return NfPage(
          backLabel: 'Onboarding',
          onBack: () => context.canPop()
              ? context.pop()
              : context.go('/profile/onboarding'),
          title: waiver.title,
          subtitle: data.orgName(waiver.organizationId),
          children: [
            const SizedBox(height: 16),
            if (signed && sig != null)
              NfCard(
                color: KhidmahColors.greenSoft,
                shadow: false,
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: KhidmahColors.green,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        [
                          'Signed by ${sig.signedName} on '
                              '${DateFormat('MMM d, yyyy').format(sig.signedAt.toLocal())}',
                          if (sig.guardianName != null &&
                              sig.guardianName!.isNotEmpty)
                            'Parent or guardian: ${sig.guardianName}',
                        ].join('\n'),
                        style: NfType.body(size: 14),
                      ),
                    ),
                  ],
                ),
              ),
            if (signed && sig != null) const SizedBox(height: 12),
            if (!signed && pending != null) ...[
              NfCard(
                color: KhidmahColors.greenSoft,
                shadow: false,
                child: Text(
                  'Waiting for ${pending.guardianEmail}. They need to open the email, confirm their name and ${pending.studentName}, then authorize the waiver.',
                  style: NfType.body(size: 14),
                ),
              ),
              const SizedBox(height: 12),
            ],
            NfCard(
              child: looksHtml
                  ? KhidmahHtml(waiver.body, textStyle: NfType.body(size: 14.5))
                  : Text(waiver.body, style: NfType.body(size: 14.5)),
            ),
            if (!signed && guardian) ...[
              const SizedBox(height: 18),
              Text(
                'A parent or guardian has to authorize this waiver. Typing their name here does not sign it.',
                style: NfType.body(size: 14),
              ),
              const SizedBox(height: 14),
              Text('Student name', style: NfType.label()),
              const SizedBox(height: 8),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: _fieldDeco('Student full name'),
              ),
              const SizedBox(height: 14),
              Text('Parent or guardian email', style: NfType.label()),
              const SizedBox(height: 8),
              TextField(
                controller: _guardianEmail,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: _fieldDeco('parent@email.com'),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                value: _agreed,
                onChanged: (v) => setState(() => _agreed = v ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: KhidmahColors.night,
                title: Text(
                  'I have read the agreement above and I am asking my parent or guardian to sign it.',
                  style: NfType.body(size: 13.5),
                ),
              ),
              const SizedBox(height: 8),
              NfButton(
                label: pending == null
                    ? 'Send to parent or guardian'
                    : 'Send a new link',
                loading: _saving,
                onPressed: () => _sendToParent(waiver!),
              ),
              if (pending != null) ...[
                const SizedBox(height: 10),
                NfButton(
                  label: 'Check if they signed',
                  style: NfButtonStyle.outline,
                  onPressed: () => ref.invalidate(onboardingSnapshotProvider),
                ),
              ],
            ],
            if (!signed && !guardian) ...[
              const SizedBox(height: 18),
              Text('Type your full legal name', style: NfType.label()),
              const SizedBox(height: 8),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: _fieldDeco('Full name'),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                value: _agreed,
                onChanged: (v) => setState(() => _agreed = v ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: KhidmahColors.night,
                title: Text(
                  'I have read the agreement above and my typed name is my electronic signature.',
                  style: NfType.body(size: 13.5),
                ),
              ),
              const SizedBox(height: 8),
              NfButton(
                label: 'Sign agreement',
                loading: _saving,
                onPressed: () => _sign(waiver!),
              ),
            ],
          ],
        );
      },
    );
  }

  InputDecoration _fieldDeco(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: KhidmahColors.line),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: KhidmahColors.line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: KhidmahColors.night, width: 1.4),
    ),
  );
}
