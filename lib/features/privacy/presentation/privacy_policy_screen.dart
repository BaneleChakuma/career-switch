import 'package:material_ui/material_ui.dart';

import '../../../theme/app_theme.dart';
import 'consent_session.dart';

/// The privacy policy (#18), from assets/legal/privacy.json.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final content = ConsentScope.of(context).content;
    if (content == null) {
      return const Scaffold(body: SizedBox.expand());
    }
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            0,
            AppSpacing.screenPadding,
            AppSpacing.screenPadding,
          ),
          children: [
            Semantics(
              header: true,
              child: Text(content.policyTitle, style: textTheme.headlineMedium),
            ),
            for (final section in content.sections) ...[
              const SizedBox(height: AppSpacing.screenPadding),
              Semantics(
                header: true,
                child: Text(section.heading, style: textTheme.titleMedium),
              ),
              for (final paragraph in section.paragraphs) ...[
                const SizedBox(height: AppSpacing.gapTiny),
                Text(
                  paragraph,
                  style: textTheme.bodyLarge,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
