import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/saved_results.dart';

/// Reads and writes the signed-in person's saved results (#23). An
/// interface, so tests don't need a network.
abstract interface class SavedResultsRepository {
  /// What this account saved, or null if nothing yet.
  Future<SavedResults?> load();

  /// Replaces what this account saved.
  Future<void> save(SavedResults results);
}

/// The `user_results` table: one row per person. Row level security is
/// what keeps people to their own row; the filter here only picks it.
class SupabaseSavedResultsRepository implements SavedResultsRepository {
  SupabaseSavedResultsRepository(this._client);

  static const String _table = 'user_results';

  final SupabaseClient _client;

  String get _userId =>
      _client.auth.currentUser?.id ??
      (throw StateError('Saved results need a signed-in person'));

  @override
  Future<SavedResults?> load() async {
    final row = await _client
        .from(_table)
        .select('answers, top_roles, chosen_role, consent')
        .eq('user_id', _userId)
        .maybeSingle();
    return row == null ? null : SavedResults.fromRow(row);
  }

  @override
  Future<void> save(SavedResults results) => _client.from(_table).upsert(
        {'user_id': _userId, ...results.toRow()},
        onConflict: 'user_id',
      );
}
