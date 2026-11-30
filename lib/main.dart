import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'backend/backend_health.dart';
import 'config/env.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Throws a clear EnvException if the build was started without
  // --dart-define-from-file=env/<dev|prod>.json.
  final env = Env.fromBuild();

  await Supabase.initialize(
    url: env.supabaseUrl,
    publishableKey: env.supabasePublishableKey,
  );

  if (kDebugMode) {
    // Debug-only smoke test; never delays the first frame.
    checkBackendHealth(
      supabaseUrl: env.supabaseUrl,
      publishableKey: env.supabasePublishableKey,
    ).then((health) {
      debugPrint(
        'Backend $env: ${health.ok ? 'connected' : 'NOT connected'} '
        '(${health.detail})',
      );
    });
  }

  runApp(const CareerSwitchApp());
}
