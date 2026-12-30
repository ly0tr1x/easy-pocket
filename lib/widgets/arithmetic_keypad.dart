import 'package:flutter/material.dart';
import '../core/utils/formatters.dart';

/// Fast built-in arithmetic keypad supporting expressions like `120 + 45,5`.
class ArithmeticKeypad extends StatelessWidget {
  final String expression;
  final ValueChanged<String> onChanged;
  final VoidCallback? onEquals;

  const ArithmeticKeypad({
    super.key,
    required this.expression,
    required this.onChanged,
    this.onEquals,
  });

  void _append(String token) {
    if (token == 'C') {
      onChanged('');
      return;
    }
    if (token == '⌫') {
      if (expression.isNotEmpty) {
        onChanged(expression.substring(0, expression.length - 1));
      }
      return;
    }
    if (token == '=') {
      final result = Formatters.evalExpression(expression);
      if (result != null) {
        final formatted = result % 1 == 0
            ? result.toStringAsFixed(0)
            : result.toStringAsFixed(2).replaceAll('.', ',');
        onChanged(formatted);
      }
      onEquals?.call();
      return;
    }
    onChanged('$expression$token');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rows = const [
      ['7', '8', '9', '÷'],
      ['4', '5', '6', '×'],
      ['1', '2', '3', '-'],
      [',', '0', '⌫', '+'],
      ['C', '(', ')', '='],
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: rows
          .map(
            (row) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: row.map((key) {
                  final isOp = ['÷', '×', '-', '+', '(', ')'].contains(key);
                  final isEq = key == '=';
                  final isClear = key == 'C' || key == '⌫';
                  final bg = isEq
                      ? cs.primary
                      : isOp
                          ? cs.primary.withValues(alpha: 0.12)
                          : isClear
                              ? cs.error.withValues(alpha: 0.1)
                              : cs.surfaceContainerHighest.withValues(alpha: 0.55);
                  final fg = isEq
                      ? cs.onPrimary
                      : isOp
                          ? cs.primary
                          : isClear
                              ? cs.error
                              : cs.onSurface;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Material(
                        color: bg,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _append(key),
                          child: SizedBox(
                            height: 44,
                            child: Center(
                              child: Text(
                                key,
                                style: TextStyle(
                                  fontSize: isEq ? 18 : 16,
                                  fontWeight: FontWeight.w700,
                                  color: fg,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          )
          .toList(),
    );
  }
}
