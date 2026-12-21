import 'package:intl/intl.dart';

abstract final class AppFormatters {
  static final NumberFormat _idrNumber = NumberFormat('#,##0', 'id_ID');
  static DateFormat? _dateFormat;
  static DateFormat? _dateTimeFormat;
  static DateFormat? _receiptDateFormat;
  static DateFormat? _receiptTimeFormat;

  static String currency(num amount) {
    return 'Rp\u00A0${_idrNumber.format(amount.round())}';
  }

  static String receiptCurrency(num amount) {
    return 'Rp${_idrNumber.format(amount.round())}';
  }

  static String plainNumber(num amount) {
    return _idrNumber.format(amount.round());
  }

  static String transactionId(int id) {
    return '#${id.toString().padLeft(6, '0')}';
  }

  static String date(DateTime dateTime) {
    final DateFormat fmt = _dateFormat ??= DateFormat('d MMM y', 'id_ID');
    return fmt.format(dateTime.toLocal());
  }

  static String dateTime(DateTime dateTime) {
    final DateFormat fmt =
        _dateTimeFormat ??= DateFormat('d MMM y, HH:mm', 'id_ID');
    return fmt.format(dateTime.toLocal()).replaceAll('.', ':');
  }

  static String receiptDate(DateTime dateTime) {
    final DateFormat fmt =
        _receiptDateFormat ??= DateFormat('EEEE, d MMM y', 'id_ID');
    return fmt.format(dateTime.toLocal());
  }

  static String receiptTime(DateTime dateTime) {
    final DateFormat fmt = _receiptTimeFormat ??= DateFormat('HH:mm', 'id_ID');
    return fmt.format(dateTime.toLocal()).replaceAll('.', ':');
  }

  static String localIsoDate(DateTime dateTime) {
    final DateTime local = dateTime.toLocal();
    final String year = local.year.toString().padLeft(4, '0');
    final String month = local.month.toString().padLeft(2, '0');
    final String day = local.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  static String capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }

  static int parseDigits(String raw) {
    final String digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 0;
  }
}
