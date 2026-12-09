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

/// Create an account to save your matches (prototype: Signup.dc.html).
///
/// Google and GitHub arrive with #22 and #117; until then this screen
/// only offers email, so there are no buttons that do nothing.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  static const String title = 'Save your matches';
  static const String intro =
      'Create a free account so your matches and weekly plan are waiting '
      'for you.';
  static const String firstNameLabel = 'First name';
  static const String lastNameLabel = 'Last name';
  static const String emailLabel = 'Email';
  static const String passwordLabel = 'Password';
  static const String createLabel = 'Create account';
  static const String skipLabel = 'Skip for now';
  static const String haveAccountLabel = 'I have an account';

  /// Above this text scale the two name fields stack instead of sitting
  /// side by side, so their labels and errors have room.
  static const double stackNamesAboveScale = 1.3;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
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
      await auth.signUp(
        firstName: _firstName.text,
        lastName: _lastName.text,
        email: _email.text,
        password: _password.text,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      // Push, so Back from Verify returns here to fix a mistyped email.
      await context.push(Routes.verifyEmail);
    } on AuthFailureException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.failure.message;
      });
    }
  }

  Widget _nameField(
    String label,
    TextEditingController controller,
    String autofillHint,
  ) {
    return LabelledField(
      label: label,
      controller: controller,
      hint: label,
      textCapitalization: TextCapitalization.words,
      autofillHints: [autofillHint],
      validator: (value) => validateName(value, label),
      enabled: !_busy,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final stackNames = MediaQuery.textScalerOf(context).scale(1) >
        SignUpScreen.stackNamesAboveScale;
    final firstName = _nameField(
      SignUpScreen.firstNameLabel,
      _firstName,
      AutofillHints.givenName,
    );
    final lastName = _nameField(
      SignUpScreen.lastNameLabel,
      _lastName,
      AutofillHints.familyName,
    );

    return Scaffold(
      appBar: AppBar(),
      body: OnlineGate(
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: AutofillGroup(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      SignUpScreen.title,
                      style: textTheme.headlineMedium,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.gapTiny),
                  Text(SignUpScreen.intro, style: textTheme.bodyMedium),
                  const SizedBox(height: AppSpacing.screenPadding),
                  GoogleSignInSection(enabled: !_busy),
                  if (stackNames) ...[
                    firstName,
                    const SizedBox(height: AppSpacing.gap),
                    lastName,
                  ] else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: firstName),
                        const SizedBox(width: AppSpacing.gapSmall),
                        Expanded(child: lastName),
                      ],
                    ),
                  const SizedBox(height: AppSpacing.gap),
                  LabelledField(
                    label: SignUpScreen.emailLabel,
                    controller: _email,
                    hint: 'you@example.com',
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    validator: validateEmail,
                    enabled: !_busy,
                  ),
                  const SizedBox(height: AppSpacing.gap),
                  LabelledField(
                    label: SignUpScreen.passwordLabel,
                    controller: _password,
                    hint: 'At least $minPasswordLength characters',
                    obscureText: !_showPassword,
                    autofillHints: const [AutofillHints.newPassword],
                    textInputAction: TextInputAction.done,
                    validator: validateNewPassword,
                    onSubmitted: (_) => _submit(),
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
                    label:
                        _busy ? 'Creating account…' : SignUpScreen.createLabel,
                    onPressed: _busy ? null : _submit,
                  ),
                  const SizedBox(height: AppSpacing.gapSmall),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      AppTextButton(
                        label: SignUpScreen.skipLabel,
                        fullWidth: false,
                        onPressed: () => context.go(Routes.home),
                      ),
                      AppTextButton(
                        label: SignUpScreen.haveAccountLabel,
                        fullWidth: false,
                        onPressed: () => context.pushReplacement(Routes.signIn),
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
