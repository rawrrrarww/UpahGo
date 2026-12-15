/// Spacing, radius, and size tokens. All values in dp.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;

  /// Horizontal screen padding.
  static const double gutter = 20;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

abstract final class AppRadius {
  /// Thumbnails and small photos.
  static const double sm = 8;

  /// Inputs and the QRIS box.
  static const double md = 12;

  /// Job cards and bottom sheets.
  static const double lg = 16;

  /// Buttons and inputs.
  static const double button = 14;

  /// White content cards and dialogs.
  static const double card = 20;

  /// Bottom corners of the orange header on the main screens.
  static const double header = 28;

  /// Buttons, chips, badges, voice button.
  static const double pill = 999;
}

abstract final class AppSizes {
  /// Minimum touch target (Material 3).
  static const double minTouchTarget = 48;
  static const double buttonHeight = 48;
  static const double inputHeight = 56;
  static const double chipHeight = 48;

  /// Visual height of a filter dropdown chip (tap area stays 48).
  static const double filterChip = 36;

  /// Photo on the left of a job row on Beranda.
  static const double jobRowPhoto = 96;

  /// Thumbnail in compact list rows (Kerjaku, applicants).
  static const double rowThumb = 56;

  /// Icon bubble in a menu row.
  static const double menuIcon = 36;

  /// Height of the track record card over the Profil header.
  static const double statsCard = 72;

  /// Height of the balance card that overlaps the Beranda header.
  static const double walletCard = 76;

  /// Icon in a pale orange rounded square (menus, info rows).
  static const double iconBubble = 40;

  /// Visual height of a pill filter (tap area stays 48).
  static const double pillHeight = 36;

  /// Photo in the chat list, messenger size.
  static const double chatListAvatar = 52;

  /// Line icon over the text of an empty list.
  static const double emptyIcon = 56;

  /// One part of a two-part switch (Lamaranku / Lowonganku).
  static const double segmentHeight = 40;
  static const double badgeHeight = 28;
  static const double voiceButton = 72;

  /// Play/pause in a chat voice message bubble.
  static const double voicePlayIcon = 40;

  /// Bottom bar: icon and label sit close so the bar stays short.
  static const double navBarHeight = 64;
  static const double outlinedButtonBorder = 1.5;

  /// Logo mark in screen headers.
  static const double headerLogo = 40;

  /// Logo on the welcome screen.
  static const double welcomeLogo = 168;

  /// Round icon badge that leads a step screen (KTP, selfie, result).
  static const double heroBadge = 112;
  static const double heroBadgeIcon = 56;

  /// Thin step progress bar at the top of multi-step flows.
  static const double stepBarHeight = 4;

  /// Leading icon in tip rows and inline messages.
  static const double rowIcon = 24;

  /// Small icons beside the facts on the job detail screen.
  static const double factIcon = 20;

  /// Poster avatar on the job detail and profile sheet.
  static const double posterAvatar = 64;

  /// My photo at the top of the Profil tab.
  static const double profileAvatar = 96;

  /// Visual height of a small secondary button (tap area stays 48).
  static const double smallButton = 32;

  /// The UpahGo mark or word in the loading indicator.
  static const double loaderFace = 56;

  /// The home top bar with the greeting.
  static const double homeTopBar = 72;

  /// Round buttons over the job photo (back, share, more).
  static const double overlayButton = 40;

  /// Pin marking the chosen work location on the map.
  static const double mapPin = 48;

  /// KTP preview thumbnail on the review screen.
  static const double ktpThumbHeight = 120;

  /// Widest chat bubble, as a share of the screen width.
  static const double chatBubbleFraction = 0.82;

  /// White flower badge on the slot band of the job detail.
  static const double slotBadge = 24;

  /// Icon inside a compact label (fit tag, slot band badge).
  static const double tagIcon = 14;

  /// Square job photo on the left of a Kerjaku list row.
  static const double listThumb = 72;

  /// Tolak / Nego upah / Terima under an invitation: lower than
  /// [buttonHeight]; the tap area is still padded to [minTouchTarget].
  static const double inviteButton = 40;

  /// Star inside the rating box on a chat photo.
  static const double ratingStar = 10;

  /// The other person's photo next to their name in a chat room.
  static const double chatAvatar = 40;

  /// "Nego upah" above the chat box: half the box height, so it stays out
  /// of the way; its tap area is still padded to [minTouchTarget].
  static const double negoButton = 28;

  /// Sent/read ticks next to the time in my chat bubbles.
  static const double chatTick = 16;

  /// Admin panel: side rail from this width, and one dashboard tile's width.
  static const double adminWide = 840;
  static const double adminTile = 180;
  static const double adminMenu = 240;

  /// Unread / count badge (a circle for one digit).
  static const double countBadge = 20;

  /// "Unread" dot on the Chat tab and in the chat list (no count).
  static const double unreadDot = 10;

  /// One-time-code field text.
  static const double otpLetterSpacing = 8;
}
