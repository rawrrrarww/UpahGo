import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/logic/auth_providers.dart';
import '../data/applications_repository.dart';
import 'models.dart';

final applicationsRepositoryProvider = Provider<ApplicationsRepository>((ref) {
  ref.watch(sessionUserIdProvider);
  return SupabaseApplicationsRepository(ref.watch(supabaseClientProvider));
});

final myApplicationsProvider = FutureProvider.autoDispose<List<MyApplication>>(
  (ref) => ref.watch(applicationsRepositoryProvider).myApplications(),
);

final myApplicationForProvider = FutureProvider.autoDispose
    .family<MyApplication?, String>(
      (ref, jobId) =>
          ref.watch(applicationsRepositoryProvider).myApplicationFor(jobId),
    );

final myJobsProvider = FutureProvider.autoDispose<List<MyJob>>(
  (ref) => ref.watch(applicationsRepositoryProvider).myJobs(),
);

final applicantsProvider = FutureProvider.autoDispose
    .family<List<Applicant>, String>(
      (ref, jobId) =>
          ref.watch(applicationsRepositoryProvider).applicants(jobId),
    );

final threadsProvider = FutureProvider.autoDispose<List<ChatThread>>(
  (ref) => ref.watch(applicationsRepositoryProvider).threads(),
);

/// Whether any chat has a message I have not read: the dot on the Chat tab.
/// Asked on start, every [unreadPollInterval], and again whenever a chat is
/// opened (the chat room invalidates this provider).
final hasUnreadChatProvider = StreamProvider.autoDispose<bool>((ref) {
  final repository = ref.watch(applicationsRepositoryProvider);
  final controller = StreamController<bool>();
  Future<void> ask() async {
    try {
      final unread = (await repository.unreadThreadIds()).isNotEmpty;
      if (!controller.isClosed) controller.add(unread);
    } on Object {
      // Offline: keep the last answer, ask again next tick.
    }
  }

  ask();
  final timer = Timer.periodic(unreadPollInterval, (_) => ask());
  ref.onDispose(() {
    timer.cancel();
    controller.close();
  });
  return controller.stream;
});

const unreadPollInterval = Duration(seconds: 15);

final messagesProvider = StreamProvider.autoDispose
    .family<List<ChatMessage>, String>(
      (ref, threadId) =>
          ref.watch(applicationsRepositoryProvider).messages(threadId),
    );
