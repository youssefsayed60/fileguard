import '../core/error_codes.dart';
import '../core/file_input.dart';
import '../core/file_metadata.dart';
import '../core/validation_finding.dart';
import '../core/validation_policy.dart';
import '../core/validation_report.dart';
import '../core/validation_status.dart';
import '../metadata/metadata_provider.dart';
import '../rules/file_size_rule.dart';
import '../utils/mime_utils.dart';
import '../utils/path_utils.dart';
import 'execution_context.dart';

/// Executes [ValidationPolicy] rules against a [FileInput] and aggregates
/// findings into a [ValidationReport].
final class ValidationEngine {
  /// Metadata provider used to extract normalized [FileMetadata].
  final MetadataProvider metadataProvider;

  /// Creates a [ValidationEngine].
  const ValidationEngine({
    this.metadataProvider = const DefaultMetadataProvider(),
  });

  /// Validates [input] against [policy] and returns an immutable
  /// [ValidationReport].
  Future<ValidationReport> validate({
    required FileInput input,
    required ValidationPolicy policy,
  }) async {
    final stopwatch = Stopwatch()..start();

    final needsSizeMeasurement = policy.measureSizeFromStream &&
        policy.rules.any((rule) => rule.requiresSize);

    late final FileMetadata metadata;
    try {
      metadata = await metadataProvider.extract(
        input,
        measureSizeIfMissing: needsSizeMeasurement,
        stopAfterBytes: _stopAfterBytes(policy),
      );
    } on MetadataReadException catch (error) {
      stopwatch.stop();
      return ValidationReport(
        status: ValidationStatus.error,
        isValid: false,
        metadata: _fallbackMetadata(input),
        findings: [
          ValidationFinding.error(
            ruleId: 'metadata',
            code: FileGuardErrorCode.fileReadFailed,
            message: error.message,
            cause: error.cause ?? error,
          ),
        ],
        elapsed: stopwatch.elapsed,
      );
    } catch (error) {
      stopwatch.stop();
      return ValidationReport(
        status: ValidationStatus.error,
        isValid: false,
        metadata: _fallbackMetadata(input),
        findings: [
          ValidationFinding.error(
            ruleId: 'metadata',
            code: FileGuardErrorCode.fileReadFailed,
            message: 'Failed to extract file metadata.',
            cause: error,
          ),
        ],
        elapsed: stopwatch.elapsed,
      );
    }

    final context = ExecutionContext(
      input: input,
      metadata: metadata,
      policy: policy,
    );

    final findings = <ValidationFinding>[];
    if (metadata.extra['sizeMismatch'] == true) {
      findings.add(
        ValidationFinding.failed(
          ruleId: 'metadata',
          code: FileGuardErrorCode.fileSizeMismatch,
          message:
              'Declared file size does not match the measured byte-stream size.',
          parameters: {
            'declaredSizeBytes': metadata.extra['declaredSizeBytes'],
            'measuredSizeBytes': metadata.extra['measuredSizeBytes'],
          },
        ),
      );
      if (policy.stopOnFirstFailure) {
        stopwatch.stop();
        final outcome = _aggregateOutcome(findings, policy);
        return ValidationReport(
          status: outcome.status,
          isValid: outcome.isValid,
          metadata: metadata,
          findings: findings,
          elapsed: stopwatch.elapsed,
        );
      }
    }
    for (final rule in policy.rules) {
      late final ValidationFinding finding;
      try {
        finding = await rule.validate(context);
      } catch (error) {
        finding = ValidationFinding.error(
          ruleId: rule.id,
          code: FileGuardErrorCode.ruleExecutionError,
          message: 'Rule "${rule.id}" encountered an unexpected error.',
          cause: error,
        );
      }

      findings.add(finding);

      if (policy.stopOnFirstFailure && finding.status.isFailure) {
        break;
      }
    }

    stopwatch.stop();

    final outcome = _aggregateOutcome(findings, policy);
    return ValidationReport(
      status: outcome.status,
      isValid: outcome.isValid,
      metadata: metadata,
      findings: findings,
      elapsed: stopwatch.elapsed,
    );
  }

  static int? _stopAfterBytes(ValidationPolicy policy) {
    int? limit = policy.maxSizeBytes;
    for (final rule in policy.rules) {
      if (rule is FileSizeRule) {
        final ruleMax = rule.maxBytes ?? policy.maxSizeBytes;
        if (ruleMax != null && (limit == null || ruleMax < limit)) {
          limit = ruleMax;
        }
      }
    }
    return limit;
  }

  static FileMetadata _fallbackMetadata(FileInput input) {
    final name = PathUtils.extractBasename(input.name);
    return FileMetadata(
      name: name,
      extension: PathUtils.extractExtension(name),
      sizeBytes: input.sizeBytes,
      declaredMimeType: MimeUtils.normalizeMimeType(input.declaredMimeType),
    );
  }

  static ({ValidationStatus status, bool isValid}) _aggregateOutcome(
    List<ValidationFinding> findings,
    ValidationPolicy policy,
  ) {
    if (findings.isEmpty) {
      return (status: ValidationStatus.passed, isValid: true);
    }

    var hasError = false;
    var hasFailed = false;
    var hasWarning = false;
    var hasUnsupported = false;
    var allUnsupported = true;

    for (final finding in findings) {
      if (finding.status != ValidationStatus.unsupported) {
        allUnsupported = false;
      }
      switch (finding.status) {
        case ValidationStatus.error:
          hasError = true;
        case ValidationStatus.failed:
          hasFailed = true;
        case ValidationStatus.warning:
          hasWarning = true;
        case ValidationStatus.unsupported:
          hasUnsupported = true;
        case ValidationStatus.passed:
          break;
      }
    }

    if (hasError) {
      return (status: ValidationStatus.error, isValid: false);
    }
    if (hasFailed) {
      return (status: ValidationStatus.failed, isValid: false);
    }
    if (hasUnsupported && (policy.failOnUnsupported || allUnsupported)) {
      return (status: ValidationStatus.unsupported, isValid: false);
    }
    if (hasWarning) {
      return (
        status: ValidationStatus.warning,
        isValid: !policy.failOnWarning,
      );
    }
    return (status: ValidationStatus.passed, isValid: true);
  }
}
