import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/core/utils/expression_evaluator.dart';

void main() {
  group('Expression Evaluator Tests', () {
    test('Evaluate voltage conversion formula', () {
      // Conversion from 10-bit ADC (0-1023) to Voltage (0-5.0V)
      const formula = '(val * 5.0) / 1023.0';
      final result = ExpressionEvaluator.evaluate(formula, 511.5);

      expect(result, isNotNull);
      expect(result, closeTo(2.5, 0.01));
    });

    test('Evaluate temperature formula', () {
      // Convert raw voltage to Temperature C: (val * 100.0)
      const formula = 'val * 100.0';
      final result = ExpressionEvaluator.evaluate(formula, 0.254);

      expect(result, isNotNull);
      expect(result, closeTo(25.4, 0.01));
    });

    test('Return raw value when formula is empty', () {
      final result = ExpressionEvaluator.evaluate('', 42.0);
      expect(result, equals(42.0));
    });

    test('Return null on invalid mathematical formula', () {
      final result = ExpressionEvaluator.evaluate('val + * 2', 10.0);
      expect(result, isNull);
    });
  });
}
