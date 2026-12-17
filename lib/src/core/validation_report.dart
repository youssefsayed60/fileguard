import 'file_metadata.dart';
import 'validation_finding.dart';
import 'validation_status.dart';

/// Final immutable result returned by [ValidationEngine] and [FileGuard].
final class ValidationReport {
  /// Aggregated overall status across all executed findings.
  final ValidationStatus status;

  /// Whether the input satisfies the [ValidationPolicy].
  final bool isValid;

  /// Normalized metadata resolved during validation.
  final FileMetadata metadata;

  /// Ordered findings produced by each executed rule.
  final List<ValidationFinding> findings;

  /// Total execution duration for the validation run.
  final Duration elapsed;

  /// Creates an immutable [ValidationReport].
  ValidationReport({
    required this.status,
    required this.isValid,
    required this.metadata,
    required List<ValidationFinding> findings,
    this.elapsed = Duration.zero,
  }) : findings = List.unmodifiable(findings);

  /// Findings whose status is [ValidationStatus.failed].
  List<ValidationFinding> get failedFindings => findings
      .where((finding) => finding.status == ValidationStatus.failed)
      .toList(growable: false);

  /// Findings whose status is [ValidationStatus.error].
  List<ValidationFinding> get errorFindings => findings
      .where((finding) => finding.status == ValidationStatus.error)
      .toList(growable: false);

  /// Blocking findings ([ValidationStatus.failed] or [ValidationStatus.error]).
  List<ValidationFinding> get failures => findings
      .where((finding) => finding.status.isFailure)
      .toList(growable: false);

  /// Findings whose status is [ValidationStatus.warning].
  List<ValidationFinding> get warnings => findings
      .where((finding) => finding.status == ValidationStatus.warning)
      .toList(growable: false);

  /// Findings whose status is [ValidationStatus.unsupported].
  List<ValidationFinding> get unsupportedFindings => findings
      .where((finding) => finding.status == ValidationStatus.unsupported)
      .toList(growable: false);

  /// Findings whose status is [ValidationStatus.passed].
  List<ValidationFinding> get passedFindings => findings
      .where((finding) => finding.status == ValidationStatus.passed)
      .toList(growable: false);

  /// Whether any rule emitted [ValidationStatus.warning].
  bool get hasWarnings =>
      findings.any((finding) => finding.status == ValidationStatus.warning);

  /// Whether any rule emitted [ValidationStatus.unsupported].
  bool get hasUnsupported =>
      findings.any((finding) => finding.status == ValidationStatus.unsupported);

  /// Whether any rule emitted [ValidationStatus.error].
  bool get hasErrors =>
      findings.any((finding) => finding.status == ValidationStatus.error);

  /// Returns the first finding matching [ruleId], or `null` if none exists.
  ValidationFinding? findingFor(String ruleId) {
    for (final finding in findings) {
      if (finding.ruleId == ruleId) {
        return finding;
      }
    }
    return null;
  }

  @override
  String toString() =>
      'ValidationReport(status: ${status.name}, isValid: $isValid, '
      'findings: ${findings.length}, elapsed: ${elapsed.inMilliseconds}ms)';
}
