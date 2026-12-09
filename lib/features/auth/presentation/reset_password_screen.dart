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

/// Enter the reset code and a new password (#118). Plays the part of the
/// prototype's "Link sent" state: the intro says a code is on its way *if*
/// the email has an account, so the screen looks the same either way and
/// nobody can use it to find out who has an account.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  static const String title = 'Check your email';
  static const String codeLabel = 'Reset code';
  static const String passwordLabel = 'New password';
  static const String saveLabel = 'Save and log in';
  static const String didntGetIt = 'Didn\'t get it?';
  static const String resendLabel = 'Resend code';
  static const String resentNote = 'If that email has an account, we\'ve '
      'sent a new code.';

  static String intro(String email) =>
      'If $email has an account, a $codeLength-digit code is on its way. '
      'Check your spam folder too.';

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AuthScope.read(context).resetPassword(
        code: _code.text.trim(),
        newPassword: _password.text,
      );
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
      await AuthScope.read(context).resendResetCode();
      if (!mounted) return;
      setState(() => _busy = false);
      _code.clear();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(ResetPasswordScreen.resentNote)),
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
    final email = AuthScope.of(context).pendingResetEmail ?? 'your email';

    return Scaffold(
      appBar: AppBar(),
      body: OnlineGate(
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    ResetPasswordScreen.title,
                    style: textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(height: AppSpacing.gapTiny),
                Text(
                  ResetPasswordScreen.intro(email),
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.screenPadding),
                LabelledField(
                  label: ResetPasswordScreen.codeLabel,
                  controller: _code,
                  hint: '123456',
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(codeLength),
                  ],
                  validator: validateCode,
                  enabled: !_busy,
                  style: textTheme.headlineSmall?.copyWith(
                    letterSpacing: AppSpacing.gapHairline,
                  ),
                ),
                const SizedBox(height: AppSpacing.gap),
                LabelledField(
                  label: ResetPasswordScreen.passwordLabel,
                  controller: _password,
                  hint: 'At least $minPasswordLength characters',
                  obscureText: !_showPassword,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  validator: validateNewPassword,
                  onSubmitted: (_) => _save(),
                  enabled: !_busy,
                  suffix: ShowPasswordButton(
                    showing: _showPassword,
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                  ),
                ),
                const SizedBox(height: AppSpacing.screenPadding),
                if (_error != null) ...[
                  FormErrorText(_error!),
                  const SizedBox(height: AppSpacing.gap),
                ],
                PrimaryButton(
                  label: _busy ? 'Saving…' : ResetPasswordScreen.saveLabel,
                  onPressed: _busy ? null : _save,
                ),
                const SizedBox(height: AppSpacing.gap),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      ResetPasswordScreen.didntGetIt,
                      style: textTheme.bodyMedium,
                    ),
                    AppTextButton(
                      label: ResetPasswordScreen.resendLabel,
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
