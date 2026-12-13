import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/auth/widgets/auth_common.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .updatePassword(_passwordController.text);
      if (!mounted) return;
      nfToast(context, 'Password updated');
      context.go('/home');
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(
        () => _error = 'Couldn’t update your password. Please try again.',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return NfPage(
      backLabel: 'Sign in',
      onBack: () => context.go('/login'),
      padding: const EdgeInsets.symmetric(horizontal: 26),
      children: [
        const SizedBox(height: 34),
        const Align(
          alignment: Alignment.centerLeft,
          child: NfIconTile(
            icon: Icons.lock_reset_rounded,
            tone: KhidmahTone.amber,
            size: 68,
            radius: 22,
          ),
        ),
        const SizedBox(height: 22),
        Text('Set a new password', style: NfType.h1()),
        const SizedBox(height: 8),
        Text(
          'Choose a password with at least 8 characters.',
          style: NfType.body(color: KhidmahColors.inkMuted),
        ),
        const SizedBox(height: 26),
        Form(
          key: _formKey,
          child: Column(
            children: [
              NfField(
                label: 'New password',
                icon: Icons.lock_outline_rounded,
                controller: _passwordController,
                obscure: _obscure,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                validator: (v) => (v?.length ?? 0) < 8
                    ? 'Password must be at least 8 characters'
                    : null,
                trailing: AuthEyeButton(
                  obscured: _obscure,
                  onTap: () => setState(() => _obscure = !_obscure),
                ),
              ),
              const SizedBox(height: 14),
              NfField(
                label: 'Confirm password',
                icon: Icons.lock_outline_rounded,
                controller: _confirmController,
                obscure: _obscure,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                validator: (v) => v != _passwordController.text
                    ? 'Passwords don’t match'
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_error != null) ...[
          AuthMessage(text: _error!),
          const SizedBox(height: 14),
        ],
        NfButton(
          label: 'Update password',
          style: NfButtonStyle.night,
          loading: _loading,
          onPressed: _submit,
        ),
      ],
    );
  }
}
