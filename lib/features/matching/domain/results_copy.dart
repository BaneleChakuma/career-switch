/// The wording of the Top matches screen, from
/// assets/results/results_copy.json.
///
/// Pure Dart: parsed and tested without Flutter. Wording lives in the
/// asset, never in widgets, because it will change after tester feedback.
library;

import 'dart:convert';

import '../../quiz/domain/quiz_answers.dart';
import 'match_scorer.dart';

/// A tip shown when a particular answer was picked, such as "It's mostly
/// my workplace" on q02.
class ResultsTip {
  const ResultsTip({
    required this.questionId,
    required this.optionId,
    required this.text,
  });

  final String questionId;
  final String optionId;
  final String text;
}

class ResultsCopy {
  ResultsCopy({
    required this.title,
    required Map<MatchFit, String> fitLabels,
    required List<ResultsTip> tips,
    required this.defaultTip,
    required String becauseYouChose,
    required this.fewAnswers,
    required this.startPlan,
    required this.seeAll,
    required this.seeFewer,
    required this.alsoWorthALook,
    required this.retake,
    required this.noResultsTitle,
    required this.noResultsBody,
    required this.noResultsAction,
  })  : _becauseYouChose = becauseYouChose,
        _fitLabels = Map.unmodifiable(fitLabels),
        tips = List.unmodifiable(tips);

  final String title;
  final Map<MatchFit, String> _fitLabels;

  /// In priority order: the first one whose answer was picked is shown.
  final List<ResultsTip> tips;
  final String defaultTip;
  final String _becauseYouChose;

  /// Shown instead of reasons when none of the answers clearly pointed to
  /// the role, so a reason is never invented (#17).
  final String fewAnswers;
  final String startPlan;
  final String seeAll;
  final String seeFewer;
  final String alsoWorthALook;
  final String retake;

  /// Shown when the screen opens before any question is answered.
  final String noResultsTitle;
  final String noResultsBody;
  final String noResultsAction;

  String fitLabel(MatchFit fit) => _fitLabels[fit]!;

  /// "Because you chose: “A”, “B”" for [reasons] (from `reasonsFor`), or
  /// [fewAnswers] when there are none.
  String whyLine(List<String> reasons) => reasons.isEmpty
      ? fewAnswers
      : _becauseYouChose.replaceAll(
          '{answers}',
          reasons.map((r) => '\u201c$r\u201d').join(', '),
        );

  /// The tip for these [answers]: the first tip whose answer was picked,
  /// otherwise [defaultTip].
  String tipFor(QuizAnswers answers) {
    for (final tip in tips) {
      if (answers.isSelected(tip.questionId, tip.optionId)) return tip.text;
    }
    return defaultTip;
  }
}

/// Parses [source]. Throws a [FormatException] naming the missing key.
ResultsCopy parseResultsCopy(String source) {
  final root = _map(jsonDecode(source), 'the file');
  final fits = _map(root['fitLabels'], 'fitLabels');
  final none = _map(root['noResults'], 'noResults');
  final rawTips = root['tips'];
  if (rawTips is! List<Object?>) {
    throw const FormatException('tips must be a list');
  }

  return ResultsCopy(
    title: _text(root, 'title'),
    fitLabels: {
      for (final fit in MatchFit.values)
        fit: _text(fits, fit.name, 'fitLabels.'),
    },
    tips: [
      for (final (i, item) in rawTips.indexed)
        () {
          final tip = _map(item, 'tips[$i]');
          return ResultsTip(
            questionId: _text(tip, 'question', 'tips[$i].'),
            optionId: _text(tip, 'option', 'tips[$i].'),
            text: _text(tip, 'text', 'tips[$i].'),
          );
        }(),
    ],
    defaultTip: _text(root, 'defaultTip'),
    becauseYouChose: _placeholder(root, 'becauseYouChose', 'answers'),
    fewAnswers: _text(root, 'fewAnswers'),
    startPlan: _text(root, 'startPlan'),
    seeAll: _text(root, 'seeAll'),
    seeFewer: _text(root, 'seeFewer'),
    alsoWorthALook: _text(root, 'alsoWorthALook'),
    retake: _text(root, 'retake'),
    noResultsTitle: _text(none, 'title', 'noResults.'),
    noResultsBody: _text(none, 'body', 'noResults.'),
    noResultsAction: _text(none, 'action', 'noResults.'),
  );
}

Map<String, Object?> _map(Object? json, String what) {
  if (json is Map<String, Object?>) return json;
  throw FormatException('$what must be an object');
}

String _text(Map<String, Object?> map, String key, [String prefix = '']) {
  final value = map[key];
  if (value is String && value.trim().isNotEmpty) return value;
  throw FormatException('$prefix$key is missing or empty');
}

String _placeholder(Map<String, Object?> map, String key, String name) {
  final value = _text(map, key);
  if (value.contains('{$name}')) return value;
  throw FormatException('$key must contain {$name}');
}
