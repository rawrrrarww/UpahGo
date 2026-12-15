import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../data/job_edit_repository.dart';
import 'job_photo_providers.dart';
import 'job_draft.dart';

final jobEditRepositoryProvider = Provider<JobEditRepository>(
  (ref) => SupabaseJobEditRepository(
    ref.watch(supabaseClientProvider),
    ref.watch(jobPhotoStorageProvider),
  ),
);

final jobForEditProvider = FutureProvider.autoDispose.family<JobDraft?, String>(
  (ref, jobId) => ref.watch(jobEditRepositoryProvider).load(jobId),
);

final exactAddressProvider = FutureProvider.autoDispose.family<String?, String>(
  (ref, jobId) => ref.watch(jobEditRepositoryProvider).exactAddress(jobId),
);
