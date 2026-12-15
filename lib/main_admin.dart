import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/env.dart';
import 'features/admin/ui/admin_web_app.dart';

/// Entry point of the internal admin panel on the web (PRD Bab 11):
/// `flutter run -d chrome -t lib/main_admin.dart --dart-define-from-file=.env`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Env.ensureConfigured();
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );
  runApp(const ProviderScope(child: AdminWebApp()));
}
