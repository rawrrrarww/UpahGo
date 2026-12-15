import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/env.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Env.ensureConfigured();
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );
  try {
    // Reads android/app/google-services.json. Push is optional (PRD 7.8):
    // without Firebase the app keeps in-app notifications only.
    await Firebase.initializeApp();
  } on Object {
    // Firebase misconfigured on this build.
  }
  runApp(const ProviderScope(child: UpahGoApp()));
}
