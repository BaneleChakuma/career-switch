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
import 'google_sign_in_section.dart';

/// Log in with email and password (prototype: Login.dc.html).
///
/// Google and GitHub buttons arrive with #22 and #117, so this screen
/// doesn't show buttons that do nothing yet.
class LogInScreen extends StatefulWidget {
  const LogInScreen({super.key});

  static const String title = 'Welcome back';
  static const String intro = 'Log in to pick up your plan where you left off.';
  static const String emailLabel = 'Email';
  static const String passwordLabel = 'Password';
  static const String logInLabel = 'Log in';
  static const String forgotLabel = 'Forgot password?';
  static const String newHere = 'New here?';
  static const String takeQuizLabel = 'Take the quiz';

  @override
  State<LogInScreen> createState() => _LogInScreenState();
}

class _LogInScreenState extends State<LogInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = AuthScope.read(context);
    try {
      await auth.signIn(email: _email.text, password: _password.text);
      if (!mounted) return;
      context.go(Routes.home);
    } on AuthFailureException catch (error) {
      if (!mounted) return;
      if (error.failure == AuthFailure.emailNotConfirmed) {
        setState(() => _busy = false);
        await context.push(Routes.verifyEmail);
        return;
      }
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
      // The AppBar gives the 48dp back arrow; the headline is the title.
      appBar: AppBar(),
      body: OnlineGate(
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: AutofillGroup(
              // A ListView scrolls, so nothing overflows at 200% text.
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      LogInScreen.title,
                      style: textTheme.headlineMedium,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.gapTiny),
                  Text(LogInScreen.intro, style: textTheme.bodyMedium),
                  const SizedBox(height: AppSpacing.screenPadding),
                  GoogleSignInSection(enabled: !_busy),
                  LabelledField(
                    label: LogInScreen.emailLabel,
                    controller: _email,
                    hint: 'you@example.com',
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    validator: validateEmail,
                    enabled: !_busy,
                  ),
                  const SizedBox(height: AppSpacing.gap),
                  LabelledField(
                    label: LogInScreen.passwordLabel,
                    controller: _password,
                    hint: 'Your password',
                    obscureText: !_showPassword,
                    autofillHints: const [AutofillHints.password],
                    textInputAction: TextInputAction.done,
                    validator: validateExistingPassword,
                    onSubmitted: (_) => _submit(),
                    enabled: !_busy,
                    suffix: ShowPasswordButton(
                      showing: _showPassword,
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: AppTextButton(
                      label: LogInScreen.forgotLabel,
                      fullWidth: false,
                      onPressed: _busy
                          ? null
                          : () => context.push(Routes.forgotPassword),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.gap),
                  if (_error != null) ...[
                    FormErrorText(_error!),
                    const SizedBox(height: AppSpacing.gap),
                  ],
                  PrimaryButton(
                    label: _busy ? 'Logging in…' : LogInScreen.logInLabel,
                    onPressed: _busy ? null : _submit,
                  ),
                  const SizedBox(height: AppSpacing.gap),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(LogInScreen.newHere, style: textTheme.bodyMedium),
                      AppTextButton(
                        label: LogInScreen.takeQuizLabel,
                        fullWidth: false,
                        // Replace, so back from the quiz returns to Welcome.
                        onPressed: () =>
                            context.pushReplacement(Routes.quiz(1)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
