/// Outcome status of an individual validation rule or overall report.
enum ValidationStatus {
  /// The rule completed and the condition was satisfied.
  passed,

  /// The rule completed and the condition was not satisfied.
  failed,

  /// The rule found a concern that does not necessarily block the file.
  warning,

  /// The required capability is not available for this input or platform.
  unsupported,

  /// The rule could not complete because of an operational failure.
  error;

  /// Whether this status represents a blocking failure ([failed] or [error]).
  bool get isFailure => this == failed || this == error;

  /// Whether this status represents a non-blocking outcome ([passed] or [warning]).
  bool get isAcceptable => this == passed || this == warning;
}
