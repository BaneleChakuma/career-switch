import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../router/routes.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/answer_option.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/stepping_stones_loader.dart';
import '../domain/region.dart';
import 'region_session.dart';

/// "Where are you hoping to find work?", between the quiz and the matches.
///
/// Not a quiz question: the choice goes to [RegionSession], never to the
/// quiz answers, so it can't change match scores. It only decides which pay
/// range to show. All wording comes from assets/pay/pay_copy.json.
///
/// After the quiz it goes on to the matches. Opened with
/// [Routes.regionEdit] (the "Change" link next to pay), it says Save and
/// goes back instead.
class RegionStepScreen extends StatefulWidget {
  const RegionStepScreen({super.key, this.editing = false});

  /// True when changing an earlier choice.
  final bool editing;

  static const Key continueKey = Key('region-continue');
  static const Key skipKey = Key('region-skip');

  /// Shown, after a moment, while the step's wording loads (#196).
  static const String loadingLabel = 'Getting the next step ready';

  @override
  State<RegionStepScreen> createState() => _RegionStepScreenState();
}

class _RegionStepScreenState extends State<RegionStepScreen> {
  /// The option picked on this screen. Saved only on Continue, so Skip
  /// means "keep nothing".
  Region? _picked;
  bool _pickedFromSaved = false;
  bool _leaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = RegionScope.of(context);
    // Start from the saved choice, once it has loaded.
    if (!_pickedFromSaved && session.status == RegionLoadStatus.ready) {
      _picked = session.region;
      _pickedFromSaved = true;
    }
    if (session.status == RegionLoadStatus.failed && !_leaving) {
      // The wording is missing (a bug, logged by the session). The step is
      // optional, so move on instead of blocking the matches.
      _leaving = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _leave();
      });
    }
  }

  Future<void> _finish(RegionSession session, Region? region) async {
    await session.choose(region);
    if (mounted) _leave();
  }

  void _leave() {
    if (widget.editing && context.canPop()) {
      context.pop();
    } else {
      context.push(Routes.matches);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = RegionScope.of(context);
    final copy = session.copy;
    if (session.status != RegionLoadStatus.ready || copy == null) {
      return const Scaffold(
        body: Center(
          child: SteppingStonesLoader(label: RegionStepScreen.loadingLabel),
        ),
      );
    }

    final step = copy.regionStep;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        // Scrolls, so nothing overflows at 200% text.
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
              child: Text(step.title, style: textTheme.headlineSmall),
            ),
            const SizedBox(height: AppSpacing.gapTiny),
            Text(step.intro, style: textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.gap),
            for (final region in Region.values) ...[
              AnswerOption(
                label: step.regionLabel(region),
                selected: _picked == region,
                onTap: () => setState(() => _picked = region),
              ),
              const SizedBox(height: AppSpacing.gapSmall),
            ],
            const SizedBox(height: AppSpacing.gapTiny),
            Text(step.privacyNote, style: textTheme.bodyMedium),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrimaryButton(
              key: RegionStepScreen.continueKey,
              label: widget.editing ? step.saveLabel : step.continueLabel,
              onPressed:
                  _picked == null ? null : () => _finish(session, _picked),
            ),
            const SizedBox(height: AppSpacing.gapSmall),
            SecondaryButton(
              key: RegionStepScreen.skipKey,
              label: step.skipLabel,
              onPressed: () => _finish(session, null),
            ),
          ],
        ),
      ),
    );
  }
}
