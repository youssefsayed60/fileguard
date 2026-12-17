import 'validation_status.dart';

/// The outcome emitted by a single [ValidationRule].
final class ValidationFinding {
  /// Identifier of the rule that produced this finding.
  final String ruleId;

  /// Execution status of the rule.
  final ValidationStatus status;

  /// Stable, machine-readable code (see [FileGuardErrorCode]), or `null` when
  /// no error/warning code applies.
  final String? code;

  /// Human-readable message describing the finding.
  ///
  /// Built-in rules avoid leaking raw file-system paths or sensitive parser
  /// internals in this message.
  final String message;

  /// Structured parameters associated with this finding (for example
  /// `{'actualBytes': 2048, 'maxBytes': 1024}`) to support localization or
  /// programmatic inspection.
  final Map<String, Object?> parameters;

  /// Optional underlying error object for operational failures.
  final Object? cause;

  /// Creates an immutable [ValidationFinding].
  ValidationFinding({
    required this.ruleId,
    required this.status,
    required this.message,
    this.code,
    Map<String, Object?> parameters = const {},
    this.cause,
  }) : parameters = Map.unmodifiable(parameters);

  /// Creates a [ValidationStatus.passed] finding.
  factory ValidationFinding.passed({
    required String ruleId,
    String message = 'Validation passed.',
    Map<String, Object?> parameters = const {},
  }) {
    return ValidationFinding(
      ruleId: ruleId,
      status: ValidationStatus.passed,
      message: message,
      parameters: parameters,
    );
  }

  /// Creates a [ValidationStatus.failed] finding.
  factory ValidationFinding.failed({
    required String ruleId,
    required String code,
    required String message,
    Map<String, Object?> parameters = const {},
  }) {
    return ValidationFinding(
      ruleId: ruleId,
      status: ValidationStatus.failed,
      code: code,
      message: message,
      parameters: parameters,
    );
  }

  /// Creates a [ValidationStatus.warning] finding.
  factory ValidationFinding.warning({
    required String ruleId,
    required String message,
    String? code,
    Map<String, Object?> parameters = const {},
  }) {
    return ValidationFinding(
      ruleId: ruleId,
      status: ValidationStatus.warning,
      code: code,
      message: message,
      parameters: parameters,
    );
  }

  /// Creates a [ValidationStatus.unsupported] finding.
  factory ValidationFinding.unsupported({
    required String ruleId,
    required String code,
    required String message,
    Map<String, Object?> parameters = const {},
  }) {
    return ValidationFinding(
      ruleId: ruleId,
      status: ValidationStatus.unsupported,
      code: code,
      message: message,
      parameters: parameters,
    );
  }

  /// Creates a [ValidationStatus.error] finding.
  factory ValidationFinding.error({
    required String ruleId,
    required String code,
    required String message,
    Map<String, Object?> parameters = const {},
    Object? cause,
  }) {
    return ValidationFinding(
      ruleId: ruleId,
      status: ValidationStatus.error,
      code: code,
      message: message,
      parameters: parameters,
      cause: cause,
    );
  }

  @override
  String toString() =>
      'ValidationFinding(ruleId: $ruleId, status: ${status.name}, '
      'code: $code, message: $message)';
}
