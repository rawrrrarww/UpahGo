/// Where a link from the Midtrans Snap page should open.
enum PayNavigation { stay, external }

/// Snap, bank and card (3-D Secure) pages stay in the in-app payment page;
/// e-wallet and intent links (gojek://, shopeeid://, intent://) and plain
/// http open outside, in their own app or the browser.
PayNavigation payNavigationFor(Uri uri) =>
    uri.scheme == 'https' ? PayNavigation.stay : PayNavigation.external;
