import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// A person's round photo, or a person icon when there is none or it cannot
/// load.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.url, required this.size});

  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: size / 2,
    backgroundColor: AppColors.paleOrange,
    foregroundImage: url == null ? null : NetworkImage(url!),
    onForegroundImageError: url == null ? null : (_, _) {},
    child: Icon(
      Icons.person_rounded,
      size: size * 0.55,
      color: AppColors.softOrange,
    ),
  );
}
