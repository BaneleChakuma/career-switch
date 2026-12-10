import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../observability/analytics.dart';
import '../../../observability/analytics_event.dart';
import '../../../router/routes.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/matching_shuffle.dart';
import '../../../widgets/motion/deliberate_beat.dart';
import '../../pay/domain/pay_copy.dart';
import '../../pay/domain/region.dart';
import '../../pay/presentation/pay_lines.dart';
import '../../pay/presentation/region_session.dart';
import '../../auth/presentation/auth_session.dart';
import '../../privacy/domain/consent.dart';
import '../../privacy/presentation/consent_session.dart';
import '../../privacy/presentation/consent_sheet.dart';
import '../../quiz/presentation/quiz_session.dart';
import '../data/results_repository.dart';
import '../domain/match_results.dart';
import '../domain/match_scorer.dart';
import '../domain/results_copy.dart';
import 'chosen_role_session.dart';

/// 04 Top matches (#16): the 3 best roles with their fit and pay, the
/// rest on request, and explore roles that are close to them.
///
/// The ranking is pure Dart ([buildMatchResults]); this screen only lays
/// it out. Wording comes from assets/results/results_copy.json and
/// assets/pay/pay_copy.json.
class TopMatchesScreen extends StatefulWidget {
  const TopMatchesScreen({super.key, this.content});

  /// The catalogue, pay and wording. Null loads them from the app's asset
  /// bundle; tests pass content read from disk.
  final Future<ResultsContent>? content;

  static const Key seeAllKey = Key('matches-see-all');
  static const Key retakeKey = Key('matches-retake');

  /// Shown, after a moment, while the matches are worked out (#196).
  static const String findingLabel = 'Finding roles that fit you';

  @override
  State<TopMatchesScreen> createState() => _TopMatchesScreenState();
}

class _TopMatchesScreenState extends State<TopMatchesScreen> {
  late final Future<ResultsContent> _content =
      widget.content ?? loadResultsContent(rootBundle);
  bool _showAll = false;

  /// match_viewed is sent once per visit, not on every rebuild.
  bool _reportedView = false;

  void _reportView(MatchResults results) {
    if (_reportedView) return;
    _reportedView = true;
    AnalyticsScope.of(context).capture(
      AnalyticsEvent.matchViewed(
        topRoleIds: [for (final m in results.top) m.role.id],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ResultsContent>(
      future: _content,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          // Bundled content is broken: a bug in our data. Loud in debug.
          debugPrint('Results content failed to load: ${snapshot.error}');
        }
        final content = snapshot.data;
        final quiz = QuizScope.of(context);
        final region = RegionScope.of(context);
        final payCopy = region.copy?.pay;
        // Loading takes a few milliseconds from the app's own files, so
        // the shuffling cards play on purpose first: one whole shuffle, a
        // moment that says "we're working out your fit". The beat ends
        // when the shuffle does, so a slow phone can't cut it short. The
        // cards keep shuffling if loading really is slow.
        final copy = content?.copy;
        return DeliberateBeat(
          ready: content != null &&
              quiz.status == QuizLoadStatus.ready &&
              payCopy != null,
          loader: (context, endBeat) => Scaffold(
            body: Center(
              child: MatchingShuffle(
                label: TopMatchesScreen.findingLabel,
                delay: Duration.zero,
                fitLabels: copy == null
                    ? null
                    : [
                        for (final fit in MatchFit.values.reversed)
                          copy.fitLabel(fit),
                      ],
                onShuffled: endBeat,
              ),
            ),
          ),
          builder: (context) => _buildLoaded(context, content!, quiz),
        );
      },
    );
  }

  Widget _buildLoaded(
    BuildContext context,
    ResultsContent content,
    QuizSession quiz,
  ) {
    final region = RegionScope.of(context);

    if (quiz.resultAnswers.answeredCount == 0) {
      return _NoResults(copy: content.copy);
    }

    final results = buildMatchResults(
      quiz: quiz.quiz!,
      answers: quiz.resultAnswers,
      catalogue: content.catalogue,
    );
    _reportView(results);
    return _buildResults(
      context,
      content: content,
      results: results,
      tip: content.copy.tipFor(quiz.resultAnswers),
      region: region.region,
      regionCopy: region.copy!,
      onRetake: () {
        quiz.reset();
        context.go(Routes.quiz(1));
      },
    );
  }

  Widget _buildResults(
    BuildContext context, {
    required ResultsContent content,
    required MatchResults results,
    required String tip,
    required Region? region,
    required PayCopy regionCopy,
    required VoidCallback onRetake,
  }) {
    final copy = content.copy;
    final textTheme = Theme.of(context).textTheme;
    final payCopy = regionCopy.pay;

    Widget pay(String roleId) => PayLines(
          salary: content.salaries.forRole(roleId),
          region: region,
          copy: payCopy,
        );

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
              child: Text(copy.title, style: textTheme.headlineMedium),
            ),
            const SizedBox(height: AppSpacing.gapTiny),
            Text(tip, style: textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.gapTiny),
            _RegionLine(
              label: payCopy.regionLine(
                region == null
                    ? null
                    : regionCopy.regionStep.regionLabel(region),
              ),
              changeLabel: payCopy.changeRegion,
            ),
            const SizedBox(height: AppSpacing.gapSmall),
            for (final (i, match) in results.top.indexed) ...[
              _MatchCard(
                match: match,
                highlight: i == 0,
                fitLabel: copy.fitLabel(match.fit!),
                why: copy.whyLine(results.reasonsFor(match.role.id)),
                pay: pay(match.role.id),
                startPlan: copy.startPlan,
              ),
              const SizedBox(height: AppSpacing.gapSmall),
            ],
            if (results.others.isNotEmpty)
              AppTextButton(
                key: TopMatchesScreen.seeAllKey,
                label: _showAll ? copy.seeFewer : copy.seeAll,
                onPressed: () => setState(() => _showAll = !_showAll),
              ),
            if (_showAll)
              for (final match in results.others) ...[
                _RoleCard(
                  name: match.role.name,
                  description: match.role.summary,
                  roleId: match.role.id,
                ),
                const SizedBox(height: AppSpacing.gapSmall),
              ],
            if (results.alsoWorthALook.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.gap),
              Semantics(
                header: true,
                child: Text(copy.alsoWorthALook, style: textTheme.titleMedium),
              ),
              const SizedBox(height: AppSpacing.gapSmall),
              for (final role in results.alsoWorthALook) ...[
                _RoleCard(
                  name: role.name,
                  description: role.description,
                  roleId: role.id,
                  pay: pay(role.id),
                ),
                const SizedBox(height: AppSpacing.gapSmall),
              ],
            ],
            const SizedBox(height: AppSpacing.gapTiny),
            AppTextButton(
              key: TopMatchesScreen.retakeKey,
              label: copy.retake,
              onPressed: onRetake,
            ),
          ],
        ),
      ),
    );
  }
}

/// "Pay for: Gauteng" and a "Change" link that reopens the region step.
class _RegionLine extends StatelessWidget {
  const _RegionLine({required this.label, required this.changeLabel});

  final String label;
  final String changeLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // Wrap, not Row, so "Change" moves under the label at large text.
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.gapTiny,
      children: [
        Text(label, style: textTheme.labelSmall),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.teal,
            minimumSize: const Size(
              AppSpacing.minTouchTarget,
              AppSpacing.minTouchTarget,
            ),
            textStyle: textTheme.labelMedium,
          ),
          onPressed: () => context.push(Routes.regionEdit),
          child: Text(changeLabel),
        ),
      ],
    );
  }
}

/// One of the top matches. Tapping it opens the role's overview.
class _MatchCard extends StatelessWidget {
  const _MatchCard({
    required this.match,
    required this.highlight,
    required this.fitLabel,
    required this.why,
    required this.pay,
    required this.startPlan,
  });

  final RoleMatch match;
  final bool highlight;
  final String fitLabel;

  /// "Because you chose: …" (#17).
  final String why;
  final Widget pay;
  final String startPlan;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      highlight: highlight,
      onTap: () => context.push(Routes.role(match.role.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.gapTiny,
            runSpacing: AppSpacing.gapHairline,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(match.role.name, style: textTheme.titleMedium),
              _FitPill(label: fitLabel, strong: highlight),
            ],
          ),
          const SizedBox(height: AppSpacing.gapHairline),
          Text(match.role.summary, style: textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.gapHairline),
          Text(why, style: textTheme.labelSmall),
          const SizedBox(height: AppSpacing.gapTiny),
          pay,
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.teal,
                padding: EdgeInsets.zero,
                minimumSize: const Size(
                  AppSpacing.minTouchTarget,
                  AppSpacing.minTouchTarget,
                ),
                textStyle: textTheme.labelLarge,
              ),
              onPressed: () => _startPlan(context, match.role.id),
              child: Text(startPlan),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Start this plan" makes [roleId] the target role, on the phone (#23):
/// Profile shows it. Keeping it with an account needs consent first (#18);
/// saying no keeps everything on the phone. Signed in, it goes on to the
/// plan either way. Signed out, a yes offers an account.
Future<void> _startPlan(BuildContext context, String roleId) async {
  await ChosenRoleScope.read(context).choose(roleId);
  if (!context.mounted) return;
  final agreed = await askConsent(
    context,
    ConsentPurpose.saveData,
    askAgainIfDeclined: true,
  );
  if (!context.mounted) return;
  if (AuthScope.read(context).isSignedIn) {
    context.go(Routes.plan);
    return;
  }
  if (agreed) {
    await context.push(Routes.signUp);
    return;
  }
  final session = ConsentScope.read(context);
  final declined = session.record.decisionFor(ConsentPurpose.saveData);
  final note = session.content?.saveSheet.declined;
  // Only after an actual "Not now", not when the sheet was just closed.
  if (declined != null && !declined.granted && note != null) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(note)));
  }
}

class _FitPill extends StatelessWidget {
  const _FitPill({required this.label, required this.strong});

  final String label;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: strong ? AppColors.teal : AppColors.tealLight,
        borderRadius: BorderRadius.circular(AppSpacing.gapSmall),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.gapSmall,
          vertical: AppSpacing.gapHairline / 2,
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: strong ? AppColors.onTeal : AppColors.teal,
              ),
        ),
      ),
    );
  }
}

/// A role under "See all roles" or "Also worth a look".
class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.name,
    required this.description,
    required this.roleId,
    this.pay,
  });

  final String name;
  final String description;
  final String roleId;
  final Widget? pay;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final pay = this.pay;
    return AppCard(
      onTap: () => context.push(Routes.role(roleId)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: textTheme.titleSmall),
          const SizedBox(height: AppSpacing.gapHairline),
          Text(description, style: textTheme.bodyMedium),
          if (pay != null) ...[
            const SizedBox(height: AppSpacing.gapTiny),
            pay,
          ],
        ],
      ),
    );
  }
}

/// Opened before any question was answered (a deep link, or after
/// "Retake" and Back).
class _NoResults extends StatelessWidget {
  const _NoResults({required this.copy});

  final ResultsCopy copy;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            Semantics(
              header: true,
              child: Text(copy.noResultsTitle, style: textTheme.headlineMedium),
            ),
            const SizedBox(height: AppSpacing.gapTiny),
            Text(copy.noResultsBody, style: textTheme.bodyMedium),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(AppSpacing.screenPadding),
        child: PrimaryButton(
          label: copy.noResultsAction,
          onPressed: () => context.go(Routes.quiz(1)),
        ),
      ),
    );
  }
}
