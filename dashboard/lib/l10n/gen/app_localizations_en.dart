// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Mapskart Capture dashboard';

  @override
  String get unconfiguredTitle => 'This build has no server configured';

  @override
  String get unconfiguredBody =>
      'Build the dashboard with SUPABASE_URL and SUPABASE_ANON_KEY defined, for example with --dart-define-from-file=../config/secrets.json.';

  @override
  String get homePlaceholder => 'Dashboard';
}
