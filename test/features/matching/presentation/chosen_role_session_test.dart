import 'package:career_switch/features/matching/data/chosen_role_store.dart';
import 'package:career_switch/features/matching/presentation/chosen_role_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('loads the saved role', () async {
    final session = ChosenRoleSession(InMemoryChosenRoleStore('data'));
    addTearDown(session.dispose);
    await pumpEventQueue();
    expect(session.roleId, 'data');
  });

  test('choosing saves it on the phone', () async {
    final store = InMemoryChosenRoleStore();
    final session = ChosenRoleSession(store);
    addTearDown(session.dispose);
    await session.choose('qa');
    expect(session.roleId, 'qa');
    expect(store.saved, 'qa');
  });

  test('a choice made while loading wins over the saved one', () async {
    final session = ChosenRoleSession(InMemoryChosenRoleStore('data'));
    addTearDown(session.dispose);
    await session.choose('qa');
    await pumpEventQueue();
    expect(session.roleId, 'qa');
  });

  test('choosing null forgets it', () async {
    final store = InMemoryChosenRoleStore('data');
    final session = ChosenRoleSession(store);
    addTearDown(session.dispose);
    await session.choose(null);
    expect(session.roleId, isNull);
    expect(store.saved, isNull);
  });
}
