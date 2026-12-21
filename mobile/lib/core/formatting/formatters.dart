import 'package:intl/intl.dart';

class Fmt {
  Fmt._();

  static final _inr = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );
  static final _inrWhole = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );
  static final _num = NumberFormat.decimalPattern('en_IN');

  static String inr(double? value, {bool masked = false, bool whole = false}) {
    if (masked) return '₹••••';
    if (value == null || value.isNaN || value.isInfinite) return '—';
    return whole ? _inrWhole.format(value) : _inr.format(value);
  }

  static String signedInr(double? value, {bool masked = false}) {
    if (masked) return '₹••••';
    if (value == null || value.isNaN || value.isInfinite) return '—';
    final prefix = value > 0 ? '+' : '';
    return '$prefix${_inr.format(value)}';
  }

  static String price(double? value) {
    if (value == null || value.isNaN || value.isInfinite) return '—';
    return NumberFormat('#,##,##0.00', 'en_IN').format(value);
  }

  static String signedPct(double? value, {int decimals = 2}) {
    if (value == null || value.isNaN || value.isInfinite) return '—';
    final prefix = value > 0 ? '+' : '';
    return '$prefix${value.toStringAsFixed(decimals)}%';
  }

  static String pct(double? value, {int decimals = 1}) {
    if (value == null || value.isNaN || value.isInfinite) return '—';
    return '${value.toStringAsFixed(decimals)}%';
  }

  static String qty(double? value) {
    if (value == null || value.isNaN) return '—';
    if (value == value.roundToDouble()) return _num.format(value.toInt());
    return value.toStringAsFixed(2);
  }

  static String volume(double? value) {
    if (value == null || value.isNaN || value.isInfinite) return '—';
    if (value >= 1e7) return '${(value / 1e7).toStringAsFixed(2)} Cr';
    if (value >= 1e5) return '${(value / 1e5).toStringAsFixed(2)} L';
    if (value >= 1e3) return '${(value / 1e3).toStringAsFixed(1)} K';
    return value.toStringAsFixed(0);
  }

  static DateTime toIst(DateTime utc) =>
      utc.toUtc().add(const Duration(hours: 5, minutes: 30));

  static String istDateTime(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    final ist = toIst(parsed);
    return '${DateFormat('dd MMM, HH:mm').format(ist)} IST';
  }

  static String istTime(DateTime utc) =>
      '${DateFormat('HH:mm').format(toIst(utc))} IST';

  static String ageLabel(String? iso, {DateTime? now}) {
    if (iso == null || iso.isEmpty) return 'No data yet';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return 'Unknown age';
    final diff = (now ?? DateTime.now().toUtc()).difference(parsed.toUtc());
    if (diff.isNegative || diff.inSeconds < 60) return 'Updated <1m ago';
    if (diff.inMinutes < 60) return 'Updated ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'Updated ${diff.inHours}h ago';
    return 'Updated ${diff.inDays}d ago';
  }

  /// NSE cash market standard hours: weekdays 09:15–15:30 IST.
  /// Holidays cannot be verified offline, so this states "likely" when open.
  static ({bool isOpen, String label}) marketSession([DateTime? now]) {
    final ist = toIst((now ?? DateTime.now()).toUtc());
    final weekday = ist.weekday; // Mon=1 .. Sun=7
    if (weekday >= DateTime.saturday) {
      return (isOpen: false, label: 'MARKET CLOSED · WEEKEND');
    }
    final mins = ist.hour * 60 + ist.minute;
    if (mins >= 9 * 60 + 15 && mins <= 15 * 60 + 30) {
      return (isOpen: true, label: 'SESSION OPEN (IST)');
    }
    if (mins >= 9 * 60 && mins < 9 * 60 + 15) {
      return (isOpen: false, label: 'PRE-OPEN WINDOW');
    }
    return (isOpen: false, label: 'MARKET CLOSED');
  }
}
