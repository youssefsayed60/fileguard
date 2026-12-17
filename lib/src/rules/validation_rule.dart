import 'dart:async';

import '../core/validation_finding.dart';
import '../engine/execution_context.dart';

/// Contract for an independently executable validation rule.
abstract class ValidationRule {
  /// Creates a [ValidationRule].
  const ValidationRule();

  /// Unique, stable identifier for this rule (for example `'file_size'`).
  String get id;

  /// Whether this rule may require reading [ExecutionContext.input]'s size from
  /// its byte stream when upfront size metadata is unavailable.
  bool get requiresSize => false;

  /// Executes the validation check against [context].
  FutureOr<ValidationFinding> validate(ExecutionContext context);
}
