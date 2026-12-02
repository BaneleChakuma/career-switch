import 'dart:convert';

import 'quiz.dart';

/// Parses quiz content from JSON text. Throws [QuizFormatException] if the
/// text isn't JSON or breaks a rule in [quizFromJson].
Quiz parseQuiz(String source) {
  final Object? json;
  try {
    json = jsonDecode(source);
  } on FormatException catch (e) {
    throw QuizFormatException('The quiz file is not valid JSON: ${e.message}');
  }
  return quizFromJson(json);
}

/// Builds a [Quiz] from decoded JSON and checks it, so a bad edit to the
/// content fails loudly instead of showing a half-working quiz.
///
/// Rules (also in docs/QUIZ_CONTENT.md):
/// - ids are unique across roles, sections, questions and options
/// - every question's section and every option's role exists
/// - type is single, multi or rating; only multi has a max, and it must be
///   between 1 and the number of options
/// - every question has at least 2 options, and at most one "other"
/// - weight, if present, is a positive whole number on an option with a role
Quiz quizFromJson(Object? json) {
  final root = _object(json, 'The top level');
  final ids = <String>{};

  String uniqueId(Map<String, Object?> map, String where) {
    final id = _string(map, 'id', where);
    if (!ids.add(id)) throw QuizFormatException('Duplicate id "$id"');
    return id;
  }

  final version = root['version'];
  if (version is! int) {
    throw const QuizFormatException('"version" must be a whole number');
  }

  QuizRole parseRole(Object? item, String where) {
    final map = _object(item, where);
    final id = uniqueId(map, where);
    return QuizRole(
      id: id,
      name: _string(map, 'name', id),
      summary: _string(map, 'summary', id),
    );
  }

  QuizSection parseSection(Object? item, String where) {
    final map = _object(item, where);
    final id = uniqueId(map, where);
    return QuizSection(id: id, title: _string(map, 'title', id));
  }

  final roles = [
    for (final (i, item) in _list(root, 'roles').indexed)
      parseRole(item, 'roles[$i]'),
  ];
  final roleIds = {for (final role in roles) role.id};

  final sections = [
    for (final (i, item) in _list(root, 'sections').indexed)
      parseSection(item, 'sections[$i]'),
  ];
  final sectionIds = {for (final section in sections) section.id};

  QuizOption parseOption(Object? item, String where) {
    final map = _object(item, where);
    final id = uniqueId(map, where);

    final role = _optionalString(map, 'role', id);
    if (role != null && !roleIds.contains(role)) {
      throw QuizFormatException('$id: unknown role "$role"');
    }

    final weight = map['weight'];
    if (weight != null) {
      if (weight is! int || weight < 1) {
        throw QuizFormatException('$id: "weight" must be a whole number of 1 '
            'or more');
      }
      if (role == null) {
        throw QuizFormatException('$id: "weight" needs a "role"');
      }
    }

    final other = map['other'] ?? false;
    if (other is! bool) {
      throw QuizFormatException('$id: "other" must be true or false');
    }

    return QuizOption(
      id: id,
      label: _string(map, 'label', id),
      role: role,
      weight: weight as int?,
      other: other,
    );
  }

  QuizQuestion parseQuestion(Object? item, String where) {
    final map = _object(item, where);
    final id = uniqueId(map, where);

    final section = _string(map, 'section', id);
    if (!sectionIds.contains(section)) {
      throw QuizFormatException('$id: unknown section "$section"');
    }

    final typeName = _string(map, 'type', id);
    final type = QuestionType.values.asNameMap()[typeName];
    if (type == null) {
      throw QuizFormatException(
        '$id: type "$typeName" must be single, multi or rating',
      );
    }

    final options = [
      for (final (i, option) in _list(map, 'options', id).indexed)
        parseOption(option, '$id.options[$i]'),
    ];
    if (options.length < 2) {
      throw QuizFormatException('$id: needs at least 2 options');
    }
    if (options.where((o) => o.other).length > 1) {
      throw QuizFormatException('$id: only one option can be "other"');
    }

    final max = map['max'];
    if (type == QuestionType.multi) {
      if (max == null) {
        throw QuizFormatException('$id: multi questions need a "max"');
      }
      if (max is! int || max < 1 || max > options.length) {
        throw QuizFormatException(
          '$id: "max" must be between 1 and ${options.length}',
        );
      }
    } else if (max != null) {
      throw QuizFormatException('$id: only multi questions have a "max"');
    }

    return QuizQuestion(
      id: id,
      sectionId: section,
      type: type,
      text: _string(map, 'text', id),
      hint: _optionalString(map, 'hint', id),
      max: max as int?,
      options: options,
    );
  }

  final questions = [
    for (final (i, item) in _list(root, 'questions').indexed)
      parseQuestion(item, 'questions[$i]'),
  ];

  return Quiz(
    version: version,
    roles: roles,
    sections: sections,
    questions: questions,
  );
}

Map<String, Object?> _object(Object? value, String where) {
  if (value is Map<String, Object?>) return value;
  throw QuizFormatException('$where must be a JSON object');
}

/// A required, non-empty list field.
List<Object?> _list(Map<String, Object?> map, String key, [String? where]) {
  final value = map[key];
  final label = where == null ? '"$key"' : '$where: "$key"';
  if (value is! List<Object?>) {
    throw QuizFormatException('$label must be a list');
  }
  if (value.isEmpty) throw QuizFormatException('$label must not be empty');
  return value;
}

/// A required, non-blank text field.
String _string(Map<String, Object?> map, String key, String where) {
  final value = map[key];
  if (value is String && value.trim().isNotEmpty) return value;
  throw QuizFormatException('$where: "$key" must be non-empty text');
}

String? _optionalString(Map<String, Object?> map, String key, String where) =>
    map.containsKey(key) ? _string(map, key, where) : null;
