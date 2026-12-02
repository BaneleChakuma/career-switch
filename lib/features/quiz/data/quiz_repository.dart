import 'package:flutter/services.dart';

import '../domain/quiz.dart';
import '../domain/quiz_parser.dart';

/// Where the quiz content lives (see docs/QUIZ_CONTENT.md).
const String quizAssetPath = 'assets/quiz/questions.json';

/// Loads and checks the bundled quiz. Throws [QuizFormatException] if the
/// content is broken.
///
/// Takes the [AssetBundle] as a parameter (usually `rootBundle`) so tests
/// can pass a fake one. This is the only quiz file that imports Flutter;
/// later the content can come from Supabase behind the same function shape.
Future<Quiz> loadQuiz(AssetBundle bundle, {String path = quizAssetPath}) async {
  // cache: false so a hot restart picks up edits to the JSON.
  final source = await bundle.loadString(path, cache: false);
  return parseQuiz(source);
}
