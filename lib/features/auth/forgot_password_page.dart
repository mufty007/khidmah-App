import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/auth/widgets/auth_common.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _loading = false;
  String? _message;
  bool _sent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _message = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .resetPasswordForEmail(_emailController.text.trim());
      setState(() {
        _sent = true;
        _message =
            'Check your inbox — we’ve sent a link to set a new password.';
      });
    } on AuthException catch (e) {
      setState(() {
        _sent = false;
        _message = e.message;
      });
    } catch (_) {
      setState(() {
        _sent = false;
        _message = 'Couldn’t send the reset email. Please try again.';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _back() => context.canPop() ? context.pop() : context.go('/login');

  @override
  Widget build(BuildContext context) {
    return NfPage(
      backLabel: 'Sign in',
      onBack: _back,
      padding: const EdgeInsets.symmetric(horizontal: 26),
      children: [
        const SizedBox(height: 34),
        const Align(
          alignment: Alignment.centerLeft,
          child: NfIconTile(
            icon: Icons.key_rounded,
            tone: KhidmahTone.amber,
            size: 68,
            radius: 22,
          ),
        ),
        const SizedBox(height: 22),
        Text('Reset your password', style: NfType.h1()),
        const SizedBox(height: 8),
        Text(
          'Enter the email on your account and we’ll send you a link to set a new password.',
          style: NfType.body(color: KhidmahColors.inkMuted),
        ),
        const SizedBox(height: 26),
        Form(
          key: _formKey,
          child: NfField(
            label: 'Email',
            icon: Icons.mail_outline_rounded,
            hint: 'you@email.com',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.send,
            autofillHints: const [AutofillHints.email],
            onSubmitted: (_) => _submit(),
            validator: validateEmail,
          ),
        ),
        const SizedBox(height: 14),
        if (_message != null) ...[
          AuthMessage(text: _message!, success: _sent),
          const SizedBox(height: 14),
        ],
        NfButton(
          label: _sent ? 'Send again' : 'Send reset link',
          icon: Icons.send_rounded,
          style: NfButtonStyle.night,
          loading: _loading,
          onPressed: _submit,
        ),
        const SizedBox(height: 14),
        NfCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const NfIconTile(icon: Icons.info_outline_rounded, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Signed up with Google? ',
                        style: NfType.meta().copyWith(
                          color: KhidmahColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const TextSpan(
                        text:
                            'You don’t have a Khidmah password — just use “Continue with Google” on the sign-in screen.',
                      ),
                    ],
                  ),
                  style: NfType.meta(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
