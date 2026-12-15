import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/app_localizations.dart';
import '../logic/profile_providers.dart';

/// My photo with a button to change it, at the top of "Ubah profil".
class AvatarEditor extends ConsumerStatefulWidget {
  const AvatarEditor({super.key});

  @override
  ConsumerState<AvatarEditor> createState() => _AvatarEditorState();
}

class _AvatarEditorState extends ConsumerState<AvatarEditor> {
  bool _busy = false;

  Future<void> _change() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(profileRepositoryProvider);
    final bytes = await repository.pickAvatar();
    if (bytes == null) return;
    setState(() => _busy = true);
    try {
      await repository.setAvatar(bytes);
      ref.invalidate(myProfileStatsProvider);
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(l10n.profilePhotoFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final url = ref.watch(myProfileStatsProvider).value?.avatarUrl;
    return Column(
      children: [
        Semantics(
          label: l10n.profilePhotoLabel,
          image: true,
          child: UserAvatar(url: url, size: AppSizes.profileAvatar),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextButton.icon(
          onPressed: _busy ? null : _change,
          icon: _busy
              ? const SizedBox.square(
                  dimension: AppSizes.factIcon,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.photo_camera_outlined),
          label: Text(l10n.profilePhotoChange),
        ),
      ],
    );
  }
}
