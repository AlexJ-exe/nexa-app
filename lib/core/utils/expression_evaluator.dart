import 'package:math_expressions/math_expressions.dart';

/// Evaluator wrapper for real-time mathematical expressions and transformations
class ExpressionEvaluator {
  /// Evaluates a mathematical formula string with a numeric variable value
  /// e.g. evaluate("(val * 5.0) / 1023.0 * 100.0", 512)
  static double? evaluate(
    String expressionStr,
    double rawValue, {
    String variableName = 'val',
    Map<String, double>? additionalVariables,
  }) {
    if (expressionStr.trim().isEmpty) return rawValue;

    try {
      final Parser parser = Parser();
      final Expression exp = parser.parse(expressionStr);
      final ContextModel contextModel = ContextModel();

      // Bind main variable
      contextModel.bindVariable(Variable(variableName), Number(rawValue));

      // Bind optional additional variables
      if (additionalVariables != null) {
        additionalVariables.forEach((key, val) {
          contextModel.bindVariable(Variable(key), Number(val));
        });
      }

      final result = exp.evaluate(EvaluationType.REAL, contextModel);
      return result is double ? result : (result as num).toDouble();
    } catch (_) {
      return null;
    }
  }
}
