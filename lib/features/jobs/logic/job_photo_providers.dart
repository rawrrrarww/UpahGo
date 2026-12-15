import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../data/job_photo_storage.dart';

final jobPhotoStorageProvider = Provider<JobPhotoStorage>(
  (ref) => SupabaseJobPhotoStorage(ref.watch(supabaseClientProvider)),
);
