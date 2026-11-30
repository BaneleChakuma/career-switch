import 'package:career_switch/router/app_router.dart';
import 'package:career_switch/router/routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Routes', () {
    test('every route constant is registered with the router', () {
      final router = createRouter();
      addTearDown(router.dispose);

      expect(registeredPaths(router), unorderedEquals(Routes.all));
    });

    test('the gallery is only registered when asked for', () {
      final plain = createRouter();
      final withGallery = createRouter(includeGallery: true);
      addTearDown(plain.dispose);
      addTearDown(withGallery.dispose);

      expect(registeredPaths(plain), isNot(contains(Routes.gallery)));
      expect(registeredPaths(withGallery), contains(Routes.gallery));
    });

    test('paths are unique and absolute', () {
      expect(Routes.all.toSet(), hasLength(Routes.all.length));
      for (final path in Routes.all) {
        expect(path, startsWith('/'));
      }
    });

    test('location helpers fill in their patterns', () {
      expect(Routes.quiz(3), '/quiz/3');
      expect(Routes.role('qa-tester'), '/roles/qa-tester');
      expect(
        Routes.quizPattern.replaceFirst(':${Routes.stepParam}', '3'),
        Routes.quiz(3),
      );
      expect(
        Routes.rolePattern.replaceFirst(':${Routes.slugParam}', 'qa-tester'),
        Routes.role('qa-tester'),
      );
    });
  });
}
