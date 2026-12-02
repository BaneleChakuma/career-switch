import 'package:career_switch/features/quiz/domain/quiz.dart';

/// A tiny quiz for screen tests: one of each question type, in two
/// sections. Screen tests use it so they don't break when the real
/// wording in assets/quiz/questions.json changes.
Quiz buildTestQuiz() => Quiz(
      version: 1,
      roles: const [
        QuizRole(id: 'qa', name: 'QA Tester', summary: 'Checks apps.'),
      ],
      sections: const [
        QuizSection(id: 's1', title: 'Why you want to switch'),
        QuizSection(id: 's2', title: 'What you bring'),
      ],
      questions: [
        QuizQuestion(
          id: 'q1',
          sectionId: 's1',
          type: QuestionType.single,
          text: 'What is pulling you towards tech?',
          options: const [
            QuizOption(id: 'q1_a', label: 'I am bored'),
            QuizOption(id: 'q1_b', label: 'Tech excites me'),
            QuizOption(id: 'q1_c', label: 'Something else', other: true),
          ],
        ),
        QuizQuestion(
          id: 'q2',
          sectionId: 's1',
          type: QuestionType.rating,
          text: 'Test a new app before launch.',
          hint: 'How would you feel doing this as part of your job?',
          options: const [
            QuizOption(
              id: 'q2_a',
              label: "I'd enjoy it",
              role: 'qa',
              weight: 2,
            ),
            QuizOption(id: 'q2_b', label: 'Not sure'),
            QuizOption(id: 'q2_c', label: 'Not for me'),
          ],
        ),
        QuizQuestion(
          id: 'q3',
          sectionId: 's2',
          type: QuestionType.multi,
          text: 'Which of these have you done?',
          max: 2,
          options: const [
            QuizOption(id: 'q3_a', label: 'Calmed a customer'),
            QuizOption(id: 'q3_b', label: 'Kept records'),
            QuizOption(id: 'q3_c', label: 'Fixed a phone'),
          ],
        ),
      ],
    );
