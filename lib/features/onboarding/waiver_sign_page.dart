import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/onboarding_models.dart';
import 'package:khidmah/features/shared/widgets/khidmah_html.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// Full-screen review and electronic signature for one waiver.
class WaiverSignPage extends ConsumerStatefulWidget {
  const WaiverSignPage({super.key, required this.waiverId});

  final String waiverId;

  @override
  ConsumerState<WaiverSignPage> createState() => _WaiverSignPageState();
}

class _WaiverSignPageState extends ConsumerState<WaiverSignPage> {
  final _name = TextEditingController();
  final _guardian = TextEditingController();
  bool _agreed = false;
  bool _saving = false;
  bool _seeded = false;
  bool _waiverTried = false;
  WaiverItem? _fallbackWaiver;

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
    _name.dispose();
    _guardian.dispose();
    super.dispose();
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
    if (waiver.requiresGuardian && _guardian.text.trim().isEmpty) {
      nfToast(context, 'Enter a parent or guardian name.', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(onboardingRepositoryProvider)
          .signWaiver(
            waiver: waiver,
            signedName: _name.text,
            guardianName: _guardian.text,
          );
      ref.invalidate(onboardingSnapshotProvider);
      if (!mounted) return;
      nfToast(context, 'Waiver signed');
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

        if (!_seeded) {
          _seeded = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _name.text.isEmpty) {
              _name.text = data.fullName;
            }
          });
        }

        final signed = data.waiverIsSigned(waiver);
        final sig = data.signatureFor(waiver);
        final looksHtml = waiver.body.contains('<');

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
                        'Signed by ${sig.signedName} on '
                        '${DateFormat('MMM d, yyyy').format(sig.signedAt.toLocal())}',
                        style: NfType.body(size: 14),
                      ),
                    ),
                  ],
                ),
              ),
            if (signed && sig != null) const SizedBox(height: 12),
            NfCard(
              child: looksHtml
                  ? KhidmahHtml(waiver.body, textStyle: NfType.body(size: 14.5))
                  : Text(waiver.body, style: NfType.body(size: 14.5)),
            ),
            if (!signed) ...[
              const SizedBox(height: 18),
              Text('Type your full legal name', style: NfType.label()),
              const SizedBox(height: 8),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: _fieldDeco('Full name'),
              ),
              if (waiver.requiresGuardian) ...[
                const SizedBox(height: 14),
                Text('Parent or guardian name', style: NfType.label()),
                const SizedBox(height: 8),
                TextField(
                  controller: _guardian,
                  textCapitalization: TextCapitalization.words,
                  decoration: _fieldDeco('Guardian name'),
                ),
              ],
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
