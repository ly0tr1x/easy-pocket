import 'package:intl/intl.dart';
import '../../data/models/enums.dart';

class Formatters {
  static final _esNum = NumberFormat('#,##0.00', 'es_VE');
  static final _esRate = NumberFormat('#,##0.00', 'es_VE');
  static final _shortDate = DateFormat('d MMM', 'es_ES');
  static final _fullDate = DateFormat('d MMM yyyy', 'es_ES');
  static final _dateTime = DateFormat('d MMM · HH:mm', 'es_ES');

  static String money(
    double amount,
    CurrencyCode currency, {
    bool hidden = false,
    bool showSign = false,
  }) {
    if (hidden) return '${currency.symbol} ••••';
    final abs = amount.abs();
    final formatted = _esNum.format(abs);
    final sign = amount < 0
        ? '-'
        : showSign && amount > 0
            ? '+'
            : '';
    if (currency == CurrencyCode.ves) {
      return '$sign${currency.symbol} $formatted';
    }
    return '$sign${currency.symbol}$formatted';
  }

  static String rate(double value) => 'Bs. ${_esRate.format(value)}';

  static String percent(double value, {bool showSign = true}) {
    final sign = showSign && value > 0 ? '+' : '';
    return '$sign${value.toStringAsFixed(1)}%';
  }

  static String shortDate(DateTime date) => _shortDate.format(date);
  static String fullDate(DateTime date) => _fullDate.format(date);
  static String dateTime(DateTime date) => _dateTime.format(date);

  /// Safe, offline arithmetic expression evaluator for quick expense input.
  /// Supports +, -, *, /, parentheses, and both comma and dot decimals (e.g. "120,50 + 45 * 2").
  static double? evalExpression(String raw) {
    final normalized = raw
        .trim()
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll(' ', '')
        .replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    try {
      final parser = _ExprParser(normalized);
      final value = parser.parse();
      if (value.isNaN || value.isInfinite) return null;
      return value;
    } catch (_) {
      return null;
    }
  }
}

class MoneyFormat {
  static String format(double amount, CurrencyCode currency, {bool hidden = false, bool showSign = false}) =>
      Formatters.money(amount, currency, hidden: hidden, showSign: showSign);
  static String shortDate(DateTime date) => Formatters.shortDate(date);
  static String fullDate(DateTime date) => Formatters.fullDate(date);
  static String rate(double value) => Formatters.rate(value);
}

class _ExprParser {
  final String input;
  int pos = 0;

  _ExprParser(this.input);

  double parse() {
    final value = _parseAddSub();
    if (pos != input.length) throw const FormatException('Unexpected token');
    return value;
  }

  double _parseAddSub() {
    var left = _parseMulDiv();
    while (pos < input.length) {
      final ch = input[pos];
      if (ch == '+') {
        pos++;
        left += _parseMulDiv();
      } else if (ch == '-') {
        pos++;
        left -= _parseMulDiv();
      } else {
        break;
      }
    }
    return left;
  }

  double _parseMulDiv() {
    var left = _parseUnary();
    while (pos < input.length) {
      final ch = input[pos];
      if (ch == '*') {
        pos++;
        left *= _parseUnary();
      } else if (ch == '/') {
        pos++;
        final right = _parseUnary();
        if (right == 0) throw const FormatException('Division by zero');
        left /= right;
      } else {
        break;
      }
    }
    return left;
  }

  double _parseUnary() {
    if (pos < input.length && input[pos] == '+') {
      pos++;
      return _parseUnary();
    }
    if (pos < input.length && input[pos] == '-') {
      pos++;
      return -_parseUnary();
    }
    return _parsePrimary();
  }

  double _parsePrimary() {
    if (pos < input.length && input[pos] == '(') {
      pos++;
      final val = _parseAddSub();
      if (pos >= input.length || input[pos] != ')') {
        throw const FormatException('Missing closing parenthesis');
      }
      pos++;
      return val;
    }
    final start = pos;
    while (pos < input.length &&
        ((input.codeUnitAt(pos) >= 48 && input.codeUnitAt(pos) <= 57) ||
            input[pos] == '.')) {
      pos++;
    }
    if (start == pos) throw const FormatException('Expected number');
    return double.parse(input.substring(start, pos));
  }
}
