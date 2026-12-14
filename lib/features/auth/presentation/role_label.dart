import 'package:mapskart_capture/core/l10n.dart';

/// `admin` → "Admin", `user` → "Data collector"; other codes as-is.
String roleLabel(AppLocalizations l10n, String role) => switch (role) {
  'admin' => l10n.roleAdmin,
  'user' => l10n.roleUser,
  _ => role,
};
