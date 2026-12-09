import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../router/routes.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/labelled_field.dart';
import '../../connection/presentation/online_gate.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_validation.dart';
import 'auth_session.dart';

/// Enter the 6-digit code from the sign-up email (prototype:
/// Verify.dc.html). The email comes from [AuthSession.pendingEmail]; the
/// router sends anyone without one back to Sign up.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  static const String title = 'Check your email';
  static const String codeLabel = 'Verification code';
  static const String verifyLabel = 'Verify and continue';
  static const String didntGetIt = 'Didn\'t get it?';
  static const String resendLabel = 'Resend code';
  static const String resentNote = 'We\'ve sent a new code.';

  /// How long the code lasts. Matches `otp_expiry` (600 seconds) on
  /// Supabase.
  static const int expiryMinutes = 10;

  static String intro(String email) =>
      'We sent a $codeLength-digit code to $email. It expires in '
      '$expiryMinutes minutes.';

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AuthScope.read(context).verifyCode(_code.text.trim());
      if (!mounted) return;
      context.go(Routes.home);
    } on AuthFailureException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.failure.message;
      });
    }
  }

  Future<void> _resend() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AuthScope.read(context).resendCode();
      if (!mounted) return;
      setState(() => _busy = false);
      _code.clear();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(VerifyEmailScreen.resentNote)),
        );
    } on AuthFailureException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.failure.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final email = AuthScope.of(context).pendingEmail ?? 'your email';

    return Scaffold(
      appBar: AppBar(),
      body: OnlineGate(
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: _MailIcon(),
                ),
                const SizedBox(height: AppSpacing.screenPadding),
                Semantics(
                  header: true,
                  child: Text(
                    VerifyEmailScreen.title,
                    style: textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(height: AppSpacing.gapTiny),
                Text(
                  VerifyEmailScreen.intro(email),
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.screenPadding),
                LabelledField(
                  label: VerifyEmailScreen.codeLabel,
                  controller: _code,
                  hint: '123456',
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(codeLength),
                  ],
                  textInputAction: TextInputAction.done,
                  validator: validateCode,
                  onSubmitted: (_) => _verify(),
                  enabled: !_busy,
                  style: textTheme.headlineSmall?.copyWith(
                    letterSpacing: AppSpacing.gapHairline,
                  ),
                ),
                const SizedBox(height: AppSpacing.screenPadding),
                if (_error != null) ...[
                  FormErrorText(_error!),
                  const SizedBox(height: AppSpacing.gap),
                ],
                PrimaryButton(
                  label: _busy ? 'Checking…' : VerifyEmailScreen.verifyLabel,
                  onPressed: _busy ? null : _verify,
                ),
                const SizedBox(height: AppSpacing.gap),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      VerifyEmailScreen.didntGetIt,
                      style: textTheme.bodyMedium,
                    ),
                    AppTextButton(
                      label: VerifyEmailScreen.resendLabel,
                      fullWidth: false,
                      onPressed: _busy ? null : _resend,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MailIcon extends StatelessWidget {
  const _MailIcon();

  // The prototype's 72px circle: logo-sized plus a 16px ring.
  static const double size = AppSpacing.logoSize + AppSpacing.gap;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: AppColors.tealLight,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.mail_outline,
          color: AppColors.teal,
          size: AppSpacing.logoIconSize,
        ),
      ),
    );
  }
}
