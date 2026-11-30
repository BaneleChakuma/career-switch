import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/app_buttons.dart';

/// Stand-in for a screen that a later sprint builds, so the whole flow can
/// be walked through now. [title] is the Figma frame name.
///
/// "Next" uses `push`, not `go`, so each screen is added on top of the last
/// and Android back returns to the previous one.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title, this.next});

  final String title;

  /// Where "Next" leads. Null hides the button (end of the flow).
  final String? next;

  @override
  Widget build(BuildContext context) {
    final next = this.next;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.gap),
            Text(
              'Placeholder: this screen is built in a later sprint.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
      bottomNavigationBar: next == null
          ? null
          : SafeArea(
              minimum: const EdgeInsets.all(AppSpacing.screenPadding),
              child: PrimaryButton(
                label: 'Next',
                onPressed: () => context.push(next),
              ),
            ),
    );
  }
}
