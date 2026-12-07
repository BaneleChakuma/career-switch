import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/answer_option.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_card.dart';
import '../../widgets/matching_shuffle.dart';
import '../../widgets/offline_view.dart';
import '../../widgets/progress_bar.dart';
import '../../widgets/stepping_stones_loader.dart';

/// Debug-only screen that shows every shared widget in every state, for
/// checking them against the Figma components page.
///
/// Run with `flutter run --dart-define=GALLERY=true`. It is never shown in
/// release builds (see `CareerSwitchApp`). The sample text here is
/// developer-only, so it is not stored in `assets/` like real content.
class WidgetGalleryScreen extends StatefulWidget {
  const WidgetGalleryScreen({super.key});

  @override
  State<WidgetGalleryScreen> createState() => _WidgetGalleryScreenState();
}

class _WidgetGalleryScreenState extends State<WidgetGalleryScreen> {
  int _selected = 0;

  /// Off by default, so the gallery's tests can settle.
  bool _play = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    Widget section(String title) => Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.screenPadding,
            bottom: AppSpacing.gapTiny,
          ),
          child: Text(title, style: textTheme.titleMedium),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Widget gallery')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          section('Button/Primary'),
          PrimaryButton(label: 'Start the quiz', onPressed: () {}),
          const SizedBox(height: AppSpacing.gapSmall),
          const PrimaryButton(label: 'Disabled', onPressed: null),
          section('Button/Secondary'),
          SecondaryButton(label: 'I already have an account', onPressed: () {}),
          const SizedBox(height: AppSpacing.gapSmall),
          const SecondaryButton(label: 'Disabled', onPressed: null),
          section('Option'),
          for (final (i, label) in const [
            'Admin or office work',
            'Retail or customer service',
          ].indexed) ...[
            AnswerOption(
              label: label,
              selected: _selected == i,
              onTap: () => setState(() => _selected = i),
            ),
            const SizedBox(height: AppSpacing.gapSmall),
          ],
          section('Card'),
          AppCard(
            highlight: true,
            onTap: () {},
            child: const _SampleCardBody(
              title: 'QA Tester',
              accent: '92% match',
            ),
          ),
          const SizedBox(height: AppSpacing.gap),
          const AppCard(
            child: _SampleCardBody(title: 'Data Analyst', accent: '85% match'),
          ),
          section('ProgressBar'),
          const ProgressBar(value: 1 / 8, label: 'Question 1 of 8'),
          const SizedBox(height: AppSpacing.gap),
          const ProgressBar(value: 0.4),
          const SizedBox(height: AppSpacing.gap),
          const ProgressBar(value: 0),
          const SizedBox(height: AppSpacing.gap),
          const ProgressBar(value: 1),
          section('Loading and offline (#196)'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Play the animations'),
            value: _play,
            onChanged: (value) => setState(() => _play = value),
          ),
          SteppingStonesLoader(
            label: 'Loading the quiz',
            delay: Duration.zero,
            animate: _play,
          ),
          const SizedBox(height: AppSpacing.screenPadding),
          MatchingShuffle(
            label: 'Finding roles that fit you',
            delay: Duration.zero,
            animate: _play,
          ),
          const SizedBox(height: AppSpacing.screenPadding),
          OfflineView(
            title: 'No connection right now',
            message: 'Check your data or Wi-Fi, then try again.',
            retryLabel: 'Try again',
            onRetry: () {},
            animate: _play,
          ),
          section('Crash reporting (#20)'),
          Text(
            'Throws an error so you can check it reaches Sentry. Say yes to '
            '"Help us improve" first, and run with SENTRY_DSN set.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.gapTiny),
          SecondaryButton(
            label: 'Send a test crash',
            onPressed: () => throw StateError('Test crash from the gallery'),
          ),
        ],
      ),
    );
  }
}

class _SampleCardBody extends StatelessWidget {
  const _SampleCardBody({required this.title, required this.accent});

  final String title;
  final String accent;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: textTheme.titleSmall)),
            const SizedBox(width: AppSpacing.gapTiny),
            Text(accent, style: textTheme.labelMedium),
          ],
        ),
        const SizedBox(height: AppSpacing.gapHairline),
        Text(
          'R15k–R21k a month · 3–6 months to hire',
          style: textTheme.bodySmall,
        ),
      ],
    );
  }
}
