/// The clarity quiz as plain data: roles, sections, questions and options.
///
/// Pure Dart (no Flutter imports), so it can be unit tested on its own and
/// reused by the web app. Build a [Quiz] with `quizFromJson` or
/// `parseQuiz` in `quiz_parser.dart`, which also check the content.
library;

/// How a question is answered.
enum QuestionType {
  /// Pick one option.
  single,

  /// Pick up to [QuizQuestion.max] options.
  multi,

  /// Pick one point on a short scale ("I'd enjoy it" … "Not for me").
  /// Answered like [single]; kept separate so screens and scoring can
  /// treat it differently later.
  rating,
}

/// A tech role the quiz can point someone towards.
class QuizRole {
  const QuizRole({required this.id, required this.name, required this.summary});

  /// Short slug used in option role tags, such as `qa`.
  final String id;
  final String name;
  final String summary;
}

/// A group of questions, shown above each of its questions.
class QuizSection {
  const QuizSection({required this.id, required this.title});

  final String id;
  final String title;
}

/// One answer a person can pick.
class QuizOption {
  const QuizOption({
    required this.id,
    required this.label,
    this.role,
    int? weight,
    this.other = false,
  }) : weight = weight ?? (role == null ? 0 : 1);

  final String id;
  final String label;

  /// The role this answer counts towards, or null if it counts for none
  /// (such as "Not sure").
  final String? role;

  /// How much it counts towards [role]: 0 when there is no role, otherwise
  /// 1 unless the content says more. Used for scoring (#15).
  final int weight;

  /// True for "Something else": picking it shows an optional text box.
  final bool other;
}

class QuizQuestion {
  QuizQuestion({
    required this.id,
    required this.sectionId,
    required this.type,
    required this.text,
    required List<QuizOption> options,
    this.hint,
    this.max,
  }) : options = List.unmodifiable(options);

  final String id;
  final String sectionId;
  final QuestionType type;
  final String text;

  /// Optional helper line shown under the question.
  final String? hint;

  /// Most options a person can pick. Only set for [QuestionType.multi].
  final int? max;

  final List<QuizOption> options;

  bool get isMulti => type == QuestionType.multi;

  /// How many options can be picked: [max] for multi, otherwise 1.
  int get maxPicks => isMulti ? max! : 1;

  /// The "Something else" option, if this question has one.
  QuizOption? get otherOption {
    for (final option in options) {
      if (option.other) return option;
    }
    return null;
  }

  bool hasOption(String optionId) => options.any((o) => o.id == optionId);
}

/// The whole quiz, in the order it is asked.
class Quiz {
  Quiz({
    required this.version,
    required List<QuizRole> roles,
    required List<QuizSection> sections,
    required List<QuizQuestion> questions,
  })  : roles = List.unmodifiable(roles),
        sections = List.unmodifiable(sections),
        questions = List.unmodifiable(questions);

  /// Content version, saved with answers later so old answers can be read
  /// with the meaning they had.
  final int version;
  final List<QuizRole> roles;
  final List<QuizSection> sections;
  final List<QuizQuestion> questions;

  /// The section [question] belongs to. The parser guarantees it exists.
  QuizSection sectionOf(QuizQuestion question) =>
      sections.firstWhere((s) => s.id == question.sectionId);

  QuizQuestion questionById(String id) {
    for (final question in questions) {
      if (question.id == id) return question;
    }
    throw ArgumentError.value(id, 'id', 'No such question');
  }
}

/// The quiz content is broken. [message] names the bad field or id, so the
/// fix is obvious from a failing test or a crash report.
class QuizFormatException implements Exception {
  const QuizFormatException(this.message);

  final String message;

  @override
  String toString() => 'QuizFormatException: $message';
}
