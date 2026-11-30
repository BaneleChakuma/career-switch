import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_buttons.dart';

/// Shown for a link to a path the app doesn't know, such as an old deep
/// link or a mistyped web URL.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            Text("We couldn't find that page", style: textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.gap),
            Text(
              'The link may be old or mistyped.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.screenPadding),
            // `go` (not `push`) clears the broken page from the history.
            PrimaryButton(
              label: 'Go to the start',
              onPressed: () => context.go(Routes.welcome),
            ),
          ],
        ),
      ),
    );
  }
}
