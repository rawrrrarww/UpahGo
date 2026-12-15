import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The one Supabase client. Repositories in `features/*/data` read it from
/// here; widgets never touch Supabase directly.
///
/// Override in tests with a fake client.
final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);
