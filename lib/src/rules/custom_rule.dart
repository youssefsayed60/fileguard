import 'dart:async';

import '../core/error_codes.dart';
import '../core/validation_finding.dart';
import '../engine/execution_context.dart';
import 'validation_rule.dart';

/// Callback used by [CustomRule] to perform application-specific validation.
typedef CustomRuleValidator = FutureOr<ValidationFinding> Function(
  ExecutionContext context,
);

/// Boolean predicate callback used by [CustomRule.predicate].
typedef CustomRulePredicate = FutureOr<bool> Function(
  ExecutionContext context,
);

/// Allows applications to attach custom validation checks without subclassing
/// internal engine classes.
final class CustomRule extends ValidationRule {
  @override
  final String id;

  @override
  final bool requiresSize;

  final CustomRuleValidator _validator;

  /// Creates a [CustomRule] backed by a full [validator] returning a
  /// [ValidationFinding].
  const CustomRule({
    required this.id,
    required CustomRuleValidator validator,
    this.requiresSize = false,
  }) : _validator = validator;

  /// Creates a [CustomRule] from a boolean [predicate].
  factory CustomRule.predicate({
    required String id,
    required CustomRulePredicate predicate,
    required String failureMessage,
    String errorCode = FileGuardErrorCode.customRuleFailed,
    String successMessage = 'Custom validation passed.',
    bool requiresSize = false,
  }) {
    return CustomRule(
      id: id,
      requiresSize: requiresSize,
      validator: (context) async {
        final ok = await predicate(context);
        if (ok) {
          return ValidationFinding.passed(
            ruleId: id,
            message: successMessage,
          );
        }
        return ValidationFinding.failed(
          ruleId: id,
          code: errorCode,
          message: failureMessage,
        );
      },
    );
  }

  @override
  FutureOr<ValidationFinding> validate(ExecutionContext context) {
    return _validator(context);
  }
}
