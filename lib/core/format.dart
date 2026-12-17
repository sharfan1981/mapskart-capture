import 'package:intl/intl.dart';

/// One decimal place, locale-aware (e.g. 25.9).
String formatOneDecimal(double value) => NumberFormat('0.0').format(value);

/// Whole number, locale-aware.
String formatWhole(double value) => NumberFormat('0').format(value);

/// Coordinates for display, e.g. 2.83648° N, 101.78966° E.
String formatLatLng(double lat, double lng) {
  final f = NumberFormat('0.00000');
  return '${f.format(lat.abs())}° ${lat >= 0 ? 'N' : 'S'}, '
      '${f.format(lng.abs())}° ${lng >= 0 ? 'E' : 'W'}';
}

/// Parses a typed decimal, accepting a comma as the decimal mark.
double? parseDecimal(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

/// Clock time, e.g. 10:42.
String formatTime(DateTime t) => DateFormat.Hm().format(t);

/// Month, day and clock time in local time, e.g. Dec 13 10:42 (English).
String formatDayTime(DateTime t) =>
    DateFormat.MMMd().add_Hm().format(t.toLocal());
