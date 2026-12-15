import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/offline/offline_store.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formats.dart';
import '../../../core/utils/uuid.dart';
import '../../../core/widgets/async_views.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/app_localizations.dart';
import '../../jobs/ui/poster_card.dart'
    show lastActiveText, showPosterProfileSheet;
import '../../trust/logic/trust_models.dart';
import '../../trust/ui/trust_widgets.dart';
import '../data/applications_repository.dart';
import '../data/chat_outbox.dart';
import '../data/voice_recorder.dart';
import '../logic/applications_providers.dart';
import '../logic/models.dart';
import '../logic/off_platform.dart';
import 'action_messages.dart';
import 'chat_time.dart';

/// All chats, newest contact first, with a name search in the orange
/// header. Unread chats carry an orange count.
class ChatListScreen extends ConsumerStatefulWidget {
  const ChatListScreen({super.key});

  @override
  ConsumerState<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends ConsumerState<ChatListScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: l10n.navChat,
            bottom: Container(
              height: AppSizes.minTouchTarget,
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
              child: TextField(
                onChanged: (v) =>
                    setState(() => _query = v.trim().toLowerCase()),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.chatSearchName,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.sm,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.brandOrange,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => ref.invalidate(threadsProvider),
              child: AsyncBody<List<ChatThread>>(
                value: ref.watch(threadsProvider),
                onRetry: () => ref.invalidate(threadsProvider),
                builder: (threads) {
                  // One row per person, newest first; their jobs (one chat
                  // each) are picked inside, so names never repeat.
                  final people = <String, List<ChatThread>>{};
                  for (final t in threads) {
                    if (_query.isEmpty ||
                        t.otherName.toLowerCase().contains(_query) ||
                        t.jobTitle.toLowerCase().contains(_query)) {
                      (people[t.otherId.isEmpty ? t.id : t.otherId] ??= []).add(
                        t,
                      );
                    }
                  }
                  final shown = people.values.toList();
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.xl,
                    ),
                    children: [
                      if (threads.isEmpty)
                        EmptyState(
                          icon: Icons.chat_bubble_rounded,
                          text: l10n.chatEmpty,
                        )
                      else if (shown.isEmpty)
                        EmptyState(
                          icon: Icons.search_off_rounded,
                          text: l10n.chatNoName,
                        )
                      else
                        SoftCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (final (i, chats) in shown.indexed) ...[
                                if (i > 0)
                                  const Divider(
                                    indent:
                                        AppSpacing.md +
                                        AppSizes.chatListAvatar +
                                        AppSpacing.sm,
                                  ),
                                _PersonRow(chats: chats, now: now),
                              ],
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One person in the chat list. With one job it opens that chat; with more,
/// a sheet lists each job (one chat per job) so talks about different jobs
/// never mix, each saying whether I hired or applied.
class _PersonRow extends StatelessWidget {
  const _PersonRow({required this.chats, required this.now});

  /// This person's chats, newest first.
  final List<ChatThread> chats;
  final DateTime now;

  String _role(AppLocalizations l10n, ChatThread t) =>
      t.isEmployer ? l10n.chatRoleEmployer : l10n.chatRoleWorker;

  /// The newest message in one line: "Kamu: ..." when I sent it.
  String _preview(AppLocalizations l10n, ChatThread t) {
    final text = switch (t.lastKind) {
      null => l10n.chatNoMessagesYet,
      'voice' => l10n.chatVoicePreview,
      'wage_offer' => l10n.chatOfferPreview(formatRupiah(t.lastWage ?? 0)),
      _ => (t.lastBody ?? '').replaceAll('\n', ' '),
    };
    return t.lastFromMe && t.lastKind != null ? l10n.chatYou(text) : text;
  }

  Future<void> _pick(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final first = chats.first;
    final threadId = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.gutter,
                  0,
                  AppSpacing.gutter,
                  AppSpacing.xs,
                ),
                child: Text(
                  l10n.chatPickJob(first.otherName),
                  style: AppTypography.title,
                ),
              ),
              for (final t in chats)
                ListTile(
                  leading: Icon(
                    t.isEmployer
                        ? Icons.campaign_outlined
                        : Icons.send_outlined,
                  ),
                  title: Text(
                    t.jobTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.unread
                        ? const TextStyle(fontWeight: FontWeight.w700)
                        : null,
                  ),
                  subtitle: Text(
                    [
                      _role(l10n, t),
                      jobStatusText(l10n, t.jobStatus, 'approved'),
                    ].join(dotSep),
                  ),
                  trailing: t.unread
                      ? Semantics(
                          label: l10n.chatUnreadLabel,
                          child: const _UnreadDot(),
                        )
                      : const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(context, t.id),
                ),
              const SizedBox(height: AppSpacing.xs),
            ],
          ),
        ),
      ),
    );
    if (threadId != null && context.mounted) {
      context.push(AppRoutes.chat(threadId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final first = chats.first;
    final unread = chats.any((t) => t.unread);
    final last = first.lastInteraction;
    return ListTile(
      isThreeLine: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xxs,
      ),
      leading: RatedAvatar(
        url: first.otherAvatarUrl,
        size: AppSizes.chatListAvatar,
        rating: first.otherRating,
      ),
      title: Text(
        first.otherName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: unread ? const TextStyle(fontWeight: FontWeight.w700) : null,
      ),
      // Which job (or how many), then the newest message, like a messenger.
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            chats.length == 1
                ? '${_role(l10n, first)}$dotSep${first.jobTitle}'
                : l10n.chatJobsCount(chats.length),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.chatTime.copyWith(
              color: AppColors.orangeText,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            _preview(l10n, first),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body.copyWith(
              color: unread ? AppColors.ink : AppColors.inkMuted,
              fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (last != null)
            Text(
              chatListTime(l10n, last, now),
              style: AppTypography.chatTime.copyWith(
                color: unread ? AppColors.orangeText : AppColors.inkMuted,
                fontWeight: unread ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          if (unread) ...[
            const SizedBox(height: AppSpacing.xxs),
            Semantics(
              label: l10n.chatUnreadLabel,
              child: CountBadge(count: chats.where((t) => t.unread).length),
            ),
          ],
        ],
      ),
      onTap: () => chats.length == 1
          ? context.push(AppRoutes.chat(first.id))
          : _pick(context),
    );
  }
}

class _UnreadDot extends StatelessWidget {
  const _UnreadDot();

  @override
  Widget build(BuildContext context) => Container(
    width: AppSizes.unreadDot,
    height: AppSizes.unreadDot,
    decoration: const BoxDecoration(
      color: AppColors.brandOrange,
      shape: BoxShape.circle,
    ),
  );
}

/// One conversation: text, the "Nego upah" button for the worker, and
/// accept or reject for the employer. Phone numbers are never shown.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.threadId});

  final String threadId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _text = TextEditingController();
  final _search = TextEditingController();
  bool _searching = false;

  /// A chat opened from a job is new: the cached list does not have it yet,
  /// so it is asked again once, to show who I am talking to.
  bool _reloadedThreads = false;
  List<QueuedMessage> _waiting = const [];
  Timer? _retry;

  /// Voice message: at most two minutes, then it is sent.
  static const _maxVoiceSeconds = 120;
  VoiceRecorder? _recorder;
  Timer? _voiceTimer;
  bool _recording = false;
  bool _sendingVoice = false;
  int _voiceSeconds = 0;

  @override
  void initState() {
    super.initState();
    _flush();
    // Turns the other person's ticks orange once I have the room open.
    ref.listenManual(messagesProvider(widget.threadId), (_, next) {
      final repository = ref.read(applicationsRepositoryProvider);
      final unread = next.value?.any(
        (m) => m.senderId != repository.userId && m.readAt == null,
      );
      if (unread == true) _markRead(repository);
    }, fireImmediately: true);
    _retry = Timer.periodic(const Duration(seconds: 15), (_) => _flush());
  }

  @override
  void dispose() {
    _retry?.cancel();
    _voiceTimer?.cancel();
    _recorder?.dispose();
    _text.dispose();
    _search.dispose();
    super.dispose();
  }

  bool _marking = false;

  Future<void> _markRead(ApplicationsRepository repository) async {
    if (_marking) return;
    _marking = true;
    try {
      await repository.markRead(widget.threadId);
      ref.invalidate(hasUnreadChatProvider);
      ref.invalidate(threadsProvider);
    } on Object {
      // Best effort: the ticks stay grey until the next open.
    } finally {
      _marking = false;
    }
  }

  void _toggleSearch() => setState(() {
    _searching = !_searching;
    _search.clear();
  });

  /// The safety note at the very start, then day dividers and bubbles,
  /// oldest first. With a search, only the text messages that match.
  List<Widget> _conversation(
    List<ChatMessage> list,
    ChatThread? thread,
    ApplicationsRepository repository,
  ) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final query = _search.text.trim().toLowerCase();
    final shown = query.isEmpty
        ? list
        : [
            for (final m in list)
              if (m.kind == 'text' && m.body.toLowerCase().contains(query)) m,
          ];
    final items = <Widget>[
      if (query.isEmpty) const _SafetyNote(),
      if (query.isNotEmpty && shown.isEmpty)
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text(
            l10n.chatNoMessage,
            textAlign: TextAlign.center,
            style: AppTypography.bodyLarge,
          ),
        ),
    ];
    DateTime? previous;
    for (final m in shown) {
      final at = m.createdAt;
      if (at != null && (previous == null || differentDay(previous, at))) {
        items.add(_DayChip(text: chatDayLabel(l10n, at, now)));
      }
      previous = at ?? previous;
      items.add(
        _Bubble(
          message: m,
          mine: m.senderId == repository.userId,
          canAnswer: thread?.isEmployer == true && thread!.canNegotiate,
          negotiationOpen: thread?.canNegotiate ?? true,
          onAnswer: (accept) => runAction(
            context,
            () => repository.answerOffer(m.id, accept: accept),
          ),
        ),
      );
    }
    return items;
  }

  Future<void> _startVoice() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final recorder = _recorder ??= ref.read(voiceRecorderFactoryProvider)();
    bool started;
    try {
      started = await recorder.start();
    } catch (_) {
      started = false;
    }
    if (!mounted) return;
    if (!started) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.voiceMicDenied)));
      return;
    }
    setState(() {
      _recording = true;
      _voiceSeconds = 0;
    });
    _voiceTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _voiceSeconds++);
      if (_voiceSeconds >= _maxVoiceSeconds) _sendVoice();
    });
  }

  Future<void> _cancelVoice() async {
    _voiceTimer?.cancel();
    setState(() => _recording = false);
    try {
      await _recorder?.cancel();
    } catch (_) {
      // Nothing was recorded.
    }
  }

  Future<void> _sendVoice() async {
    if (!_recording) return;
    _voiceTimer?.cancel();
    setState(() {
      _recording = false;
      _sendingVoice = true;
    });
    String? path;
    try {
      path = await _recorder?.stop();
    } catch (_) {
      path = null;
    }
    if (path != null && mounted) {
      final file = path;
      await runAction(
        context,
        () => ref
            .read(applicationsRepositoryProvider)
            .sendVoice(widget.threadId, file),
      );
    }
    if (mounted) setState(() => _sendingVoice = false);
  }

  /// Sends queued messages of this chat (PRD Bab 10: pesan chat diantre).
  Future<void> _flush() async {
    final List<QueuedMessage> left;
    try {
      final store = ref.read(offlineStoreProvider);
      for (final m in await store.queued()) {
        if (m.threadId != widget.threadId) continue;
        final sent = await ref.read(chatOutboxProvider).send(m);
        if (sent) await store.dequeue(m.clientMessageId);
      }
      left = await store.queued();
    } catch (_) {
      return; // Storage unavailable; try again on the next tick.
    }
    if (mounted) {
      setState(
        () => _waiting = [
          for (final m in left)
            if (m.threadId == widget.threadId) m,
        ],
      );
    }
  }

  Future<void> _send() async {
    final value = _text.text.trim();
    if (value.isEmpty) return;
    _text.clear();
    final message = QueuedMessage(
      clientMessageId: uuidV4(),
      threadId: widget.threadId,
      body: value,
    );
    try {
      await ref.read(chatOutboxProvider).sendOrThrow(message);
    } catch (e) {
      if (isOfflineError(e)) {
        await ref.read(offlineStoreProvider).enqueue(message);
        await _flush();
        return;
      }
      // The server refused: keep the words so nothing is lost.
      if (mounted) {
        _text.text = value;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).postFailed)),
        );
      }
    }
  }

  Future<void> _offer() async {
    final amount = await showDialog<int>(
      context: context,
      builder: (_) => const _OfferDialog(),
    );
    if (amount == null || !mounted) return;
    await runAction(
      context,
      () => ref
          .read(applicationsRepositoryProvider)
          .offerWage(widget.threadId, amount),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final repository = ref.watch(applicationsRepositoryProvider);
    final threads = ref.watch(threadsProvider);
    final thread = threads.value
        ?.where((t) => t.id == widget.threadId)
        .firstOrNull;
    if (threads.hasValue && thread == null && !_reloadedThreads) {
      _reloadedThreads = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.invalidate(threadsProvider);
      });
    }
    final messages = ref.watch(messagesProvider(widget.threadId));

    final active = lastActiveText(
      l10n,
      thread?.otherLastActive,
      DateTime.now(),
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: _searching
            ? TextField(
                controller: _search,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.chatSearchMessages,
                  hintStyle: AppTypography.bodyLarge.copyWith(
                    color: AppColors.inkMuted,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                ),
              )
            // Tap the name to see who this is: profile and reviews.
            : InkWell(
                onTap: thread == null || thread.otherId.isEmpty
                    ? null
                    : () => showPosterProfileSheet(
                        context,
                        userId: thread.otherId,
                        name: thread.otherName,
                        avatarUrl: thread.otherAvatarUrl,
                      ),
                child: Row(
                  children: [
                    RatedAvatar(
                      url: thread?.otherAvatarUrl,
                      size: AppSizes.chatAvatar,
                      rating: thread?.otherRating,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            thread?.otherName ?? l10n.navChat,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleSmall,
                          ),
                          if (active != null)
                            Text(
                              active,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.body.copyWith(
                                color: AppColors.inkMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        actions: [
          IconButton(
            tooltip: _searching
                ? l10n.chatSearchClose
                : l10n.chatSearchMessages,
            icon: Icon(_searching ? Icons.close : Icons.search),
            onPressed: _toggleSearch,
          ),
          if (thread != null && thread.otherId.isNotEmpty)
            IconButton(
              tooltip: l10n.reportUser,
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => showReportSheet(
                context,
                target: ReportTarget.user,
                targetId: thread.otherId,
              ),
            ),
        ],
      ),
      body: ColoredBox(
        color: AppColors.surface,
        child: Column(
          children: [
            Expanded(
              child: AsyncBody<List<ChatMessage>>(
                value: messages,
                onRetry: () =>
                    ref.invalidate(messagesProvider(widget.threadId)),
                builder: (list) => ListView(
                  reverse: true,
                  padding: const EdgeInsets.all(AppSpacing.gutter),
                  children: _conversation(
                    list,
                    thread,
                    repository,
                  ).reversed.toList(),
                ),
              ),
            ),
            for (final m in _waiting)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.gutter,
                ),
                child: InlineMessage.info(text: l10n.chatWaiting(m.body)),
              ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.gutter,
                  AppSpacing.xs,
                  AppSpacing.gutter,
                  AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (thread?.isEmployer == false &&
                        thread!.canNegotiate &&
                        !_recording) ...[
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.paleOrange,
                          foregroundColor: AppColors.orangeText,
                          minimumSize: const Size(0, AppSizes.negoButton + 4),
                          maximumSize: const Size(
                            double.infinity,
                            AppSizes.negoButton + 4,
                          ),
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                          ),
                          textStyle: AppTypography.label,
                          iconSize: AppSizes.chatTick,
                          // Small to look at, still 48 dp to tap.
                          tapTargetSize: MaterialTapTargetSize.padded,
                        ),
                        onPressed: _offer,
                        icon: const Icon(Icons.payments_outlined),
                        label: Text(l10n.offerButton),
                      ),
                    ],
                    if (_recording)
                      _RecordingBar(
                        seconds: _voiceSeconds,
                        onCancel: _cancelVoice,
                        onSend: _sendVoice,
                      )
                    else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          // A white pill with the send arrow inside.
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.card + 4,
                                ),
                                boxShadow: AppColors.cardShadow,
                              ),
                              child: TextField(
                                controller: _text,
                                minLines: 1,
                                maxLines: 4,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _send(),
                                decoration: InputDecoration(
                                  hintText: l10n.chatHint,
                                  filled: false,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  contentPadding: const EdgeInsets.fromLTRB(
                                    AppSpacing.md + AppSpacing.xxs,
                                    AppSpacing.sm + 2,
                                    AppSpacing.xs,
                                    AppSpacing.sm + 2,
                                  ),
                                  suffixIcon: IconButton(
                                    tooltip: l10n.obSend,
                                    icon: const Icon(
                                      Icons.send_rounded,
                                      color: AppColors.brandOrange,
                                    ),
                                    onPressed: _send,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          // Voice message, outside the box (PRD Bab 10).
                          IconButton.filled(
                            tooltip: l10n.voiceRecord,
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.brandOrange,
                              foregroundColor: AppColors.white,
                              minimumSize: const Size.square(
                                AppSizes.buttonHeight + 4,
                              ),
                            ),
                            onPressed: _sendingVoice ? null : _startVoice,
                            icon: _sendingVoice
                                ? const SizedBox.square(
                                    dimension: AppSizes.factIcon,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.mic_rounded,
                                    color: AppColors.white,
                                  ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Jangan transfer uang di luar aplikasi" at the start of every chat, on a
/// see-through orange card (PRD Bab 13).
/// A photo with the person's rating in a small box over the bottom of the
/// circle ("4,7", "5"); just the photo before their first review.
class RatedAvatar extends StatelessWidget {
  const RatedAvatar({
    super.key,
    required this.url,
    required this.size,
    required this.rating,
  });

  final String? url;
  final double size;
  final double? rating;

  /// "4,7", or "5" for a whole number.
  static String text(double rating) {
    final fixed = rating.toStringAsFixed(1);
    return (fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed)
        .replaceAll('.', ',');
  }

  @override
  Widget build(BuildContext context) {
    final avatar = UserAvatar(url: url, size: size);
    final rating = this.rating;
    if (rating == null) return avatar;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        avatar,
        Positioned(
          bottom: -AppSpacing.xxs,
          child: Semantics(
            label: AppLocalizations.of(context).ratingLabel(text(rating)),
            child: ExcludeSemantics(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(AppSpacing.xxs),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star,
                      size: AppSizes.ratingStar,
                      color: AppColors.burntOrange,
                    ),
                    Text(text(rating), style: AppTypography.ratingBadge),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SafetyNote extends StatelessWidget {
  const _SafetyNote();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.md),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.verified_user_rounded,
              size: AppSizes.factIcon,
              color: AppColors.brandOrange,
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                AppLocalizations.of(context).chatSafety,
                textAlign: TextAlign.center,
                style: AppTypography.chatTime.copyWith(
                  color: AppColors.inkMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Hari ini", "Kemarin", "1/12/2026" between days, as in phone chats.
class _DayChip extends StatelessWidget {
  const _DayChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: AppColors.paleOrange,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(
          text,
          style: AppTypography.chatTime.copyWith(
            color: AppColors.orangeText,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.message,
    required this.mine,
    required this.canAnswer,
    required this.onAnswer,
    this.negotiationOpen = true,
  });

  final ChatMessage message;
  final bool mine;
  final bool canAnswer;

  /// False after the slots are filled: a pending offer can no longer be
  /// answered, so it says so instead of "waiting".
  final bool negotiationOpen;
  final void Function(bool accept) onAnswer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offer = message.kind == 'wage_offer';
    const tail = Radius.circular(AppSpacing.xxs);
    const round = Radius.circular(AppRadius.card - 2);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth:
              MediaQuery.sizeOf(context).width * AppSizes.chatBubbleFraction,
        ),
        margin: const EdgeInsets.only(top: AppSpacing.xs),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.sm,
          AppSpacing.xxs,
        ),
        // Mine solid orange (light orange for voice and offers, so their
        // controls stay visible); theirs white with a soft shadow.
        decoration: BoxDecoration(
          color: !mine
              ? AppColors.white
              : _solid
              ? AppColors.brandOrange
              : AppColors.paleOrange,
          borderRadius: BorderRadius.only(
            topLeft: round,
            topRight: round,
            bottomLeft: mine ? round : tail,
            bottomRight: mine ? tail : round,
          ),
          boxShadow: mine ? null : AppColors.cardShadow,
        ),
        child: message.kind == 'text'
            // Time beside the last line when it fits, else just below it.
            ? Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: AppSpacing.xs,
                children: [_content(l10n, offer), _stamp(l10n)],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [_content(l10n, offer), _stamp(l10n)],
              ),
      ),
    );
  }

  /// A plain text message of mine sits on solid orange.
  bool get _solid => mine && message.kind == 'text';

  /// Text colour inside the bubble.
  Color get _fg => _solid ? AppColors.white : AppColors.ink;

  /// "09.24" and, on my own messages, two ticks: faint = sent, bold = read.
  Widget _stamp(AppLocalizations l10n) {
    final read = message.readAt != null;
    final faint = _solid
        ? AppColors.white.withValues(alpha: 0.75)
        : AppColors.inkMuted;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (message.createdAt != null)
            Text(
              chatClock(message.createdAt!),
              style: AppTypography.chatTime.copyWith(color: faint),
            ),
          if (mine) ...[
            const SizedBox(width: AppSpacing.xxs),
            Icon(
              Icons.done_all_rounded,
              size: AppSizes.chatTick,
              color: read
                  ? (_solid ? AppColors.white : AppColors.brandOrange)
                  : faint,
              semanticLabel: read ? l10n.chatRead : l10n.chatSent,
            ),
          ],
        ],
      ),
    );
  }

  Widget _content(AppLocalizations l10n, bool offer) =>
      message.kind == 'voice' && message.voicePath != null
      ? _VoicePlayer(voicePath: message.voicePath!)
      : !offer
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message.body,
              style: AppTypography.bodyLarge.copyWith(color: _fg),
            ),
            // Off-app payment warning for the reader, PRD Bab 13.
            if (!mine && looksOffPlatform(message.body)) ...[
              const SizedBox(height: AppSpacing.xs),
              InlineMessage.warning(text: l10n.chatOffPlatformWarning),
            ],
          ],
        )
      : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.offerButton, style: AppTypography.label),
            Text(
              formatRupiah(message.offeredWage!),
              style: AppTypography.money,
            ),
            Text(switch (message.offerStatus) {
              'accepted' => l10n.offerAccepted,
              'rejected' => l10n.offerRejected,
              _ when !negotiationOpen => l10n.offerClosed,
              _ => l10n.offerPending,
            }),
            if (canAnswer && message.offerStatus == 'pending') ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.offerAcceptHint,
                style: AppTypography.body.copyWith(color: AppColors.inkMuted),
              ),
              const SizedBox(height: AppSpacing.xs),
              FilledButton(
                onPressed: () => onAnswer(true),
                child: Text(l10n.applicantAccept),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextButton(
                onPressed: () => onAnswer(false),
                child: Text(l10n.applicantReject),
              ),
            ],
          ],
        );
}

/// "0:07".
String _clock(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// Shown instead of the text box while a voice message is being recorded.
class _RecordingBar extends StatelessWidget {
  const _RecordingBar({
    required this.seconds,
    required this.onCancel,
    required this.onSend,
  });

  final int seconds;
  final VoidCallback onCancel;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = '${l10n.voiceRecording} ${_clock(seconds)}';
    return Row(
      children: [
        const Icon(Icons.mic, color: AppColors.burntOrange),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(text, style: AppTypography.bodyLarge),
          ),
        ),
        TextButton(onPressed: onCancel, child: Text(l10n.obCancel)),
        FilledButton.icon(
          onPressed: onSend,
          icon: const Icon(Icons.send),
          label: Text(l10n.obSend),
        ),
      ],
    );
  }
}

/// Play or pause one voice message. The player and the signed link are made
/// on the first tap, so a long chat does not open many players.
class _VoicePlayer extends ConsumerStatefulWidget {
  const _VoicePlayer({required this.voicePath});

  final String voicePath;

  @override
  ConsumerState<_VoicePlayer> createState() => _VoicePlayerState();
}

class _VoicePlayerState extends ConsumerState<_VoicePlayer> {
  AudioPlayer? _player;
  final _subscriptions = <StreamSubscription<void>>[];
  bool _playing = false;
  bool _loading = false;
  bool _failed = false;
  Duration _position = Duration.zero;
  Duration? _duration;

  @override
  void dispose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    _player?.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    final existing = _player;
    if (existing != null) {
      if (_playing) {
        await existing.pause();
      } else {
        await existing.resume();
      }
      return;
    }
    setState(() {
      _loading = true;
      _failed = false;
    });
    final url = await ref
        .read(applicationsRepositoryProvider)
        .voiceUrl(widget.voicePath);
    if (!mounted) return;
    if (url == null) {
      setState(() {
        _loading = false;
        _failed = true;
      });
      return;
    }
    final player = AudioPlayer();
    _player = player;
    _subscriptions.addAll([
      player.onPlayerStateChanged.listen((state) {
        if (mounted) setState(() => _playing = state == PlayerState.playing);
      }),
      player.onPositionChanged.listen((p) {
        if (mounted) setState(() => _position = p);
      }),
      player.onDurationChanged.listen((d) {
        if (mounted) setState(() => _duration = d);
      }),
      player.onPlayerComplete.listen((_) {
        if (mounted) setState(() => _position = Duration.zero);
      }),
    ]);
    try {
      await player.play(UrlSource(url));
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final total = _duration;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: _playing ? l10n.voicePause : l10n.voicePlay,
              onPressed: _loading ? null : _toggle,
              icon: Icon(
                _playing ? Icons.pause_circle_filled : Icons.play_circle_filled,
                color: AppColors.burntOrange,
                size: AppSizes.voicePlayIcon,
              ),
            ),
            Flexible(
              child: Text(
                total == null
                    ? l10n.voiceMessage
                    : '${l10n.voiceMessage}$dotSep'
                          '${_clock(_position.inSeconds)} / '
                          '${_clock(total.inSeconds)}',
                style: AppTypography.bodyLarge,
              ),
            ),
          ],
        ),
        if (_failed) InlineMessage.error(text: l10n.voiceUnavailable),
      ],
    );
  }
}

class _OfferDialog extends StatefulWidget {
  const _OfferDialog();

  @override
  State<_OfferDialog> createState() => _OfferDialogState();
}

class _OfferDialogState extends State<_OfferDialog> {
  final _amount = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.offerButton),
      content: TextField(
        controller: _amount,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(9),
        ],
        decoration: InputDecoration(
          labelText: l10n.fieldWage,
          prefixText: 'Rp ',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.obCancel),
        ),
        TextButton(
          onPressed: () {
            final value = int.tryParse(_amount.text);
            if (value != null && value > 0) Navigator.of(context).pop(value);
          },
          child: Text(l10n.obSend),
        ),
      ],
    );
  }
}
