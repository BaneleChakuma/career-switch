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

/// Forgot password: enter your email for a reset code (prototype:
/// Forgot.dc.html, #118). The prototype sends a link; the app sends a
/// 6-digit code like sign-up, so there's no deep link to set up and it
/// works the same on Android and the web.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  static const String title = 'Forgot your password?';
  static const String intro =
      'Enter your email and we\'ll send you a code to set a new one.';
  static const String emailLabel = 'Email';
  static const String sendLabel = 'Send reset code';
  static const String socialNote =
      'Signed up with Google or GitHub? Use that button on the log in '
      'screen instead.';

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AuthScope.read(context).sendResetCode(_email.text);
      if (!mounted) return;
      setState(() => _busy = false);
      context.push(Routes.resetPassword);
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
                    ForgotPasswordScreen.title,
                    style: textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(height: AppSpacing.gapTiny),
                Text(ForgotPasswordScreen.intro, style: textTheme.bodyMedium),
                const SizedBox(height: AppSpacing.screenPadding),
                LabelledField(
                  label: ForgotPasswordScreen.emailLabel,
                  controller: _email,
                  hint: 'you@example.com',
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.done,
                  validator: validateEmail,
                  onSubmitted: (_) => _send(),
                  enabled: !_busy,
                ),
                const SizedBox(height: AppSpacing.screenPadding),
                if (_error != null) ...[
                  FormErrorText(_error!),
                  const SizedBox(height: AppSpacing.gap),
                ],
                PrimaryButton(
                  label: _busy ? 'Sending…' : ForgotPasswordScreen.sendLabel,
                  onPressed: _busy ? null : _send,
                ),
                const SizedBox(height: AppSpacing.screenPadding),
                Text(
                  ForgotPasswordScreen.socialNote,
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
