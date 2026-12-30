import '../core/error_codes.dart';
import '../core/validation_finding.dart';
import '../engine/execution_context.dart';
import 'validation_rule.dart';

/// Validates that a file's byte size falls within configured bounds.
final class FileSizeRule extends ValidationRule {
  /// Default rule identifier for [FileSizeRule].
  static const String defaultId = 'file_size';

  @override
  final String id;

  /// Optional rule-level minimum byte size override.
  final int? minBytes;

  /// Optional rule-level maximum byte size override.
  final int? maxBytes;

  /// Creates a [FileSizeRule].
  ///
  /// When [minBytes] or [maxBytes] is `null`, the rule falls back to
  /// [ValidationPolicy.minSizeBytes] and [ValidationPolicy.maxSizeBytes].
  ///
  /// Throws [ArgumentError] if a bound is negative, or if [minBytes] exceeds
  /// [maxBytes].
  FileSizeRule({
    this.id = defaultId,
    this.minBytes,
    this.maxBytes,
  }) {
    if (minBytes != null && minBytes! < 0) {
      throw ArgumentError.value(minBytes, 'minBytes', 'Must be non-negative.');
    }
    if (maxBytes != null && maxBytes! < 0) {
      throw ArgumentError.value(maxBytes, 'maxBytes', 'Must be non-negative.');
    }
    if (minBytes != null && maxBytes != null && minBytes! > maxBytes!) {
      throw ArgumentError(
        'minBytes ($minBytes) cannot exceed maxBytes ($maxBytes).',
      );
    }
  }

  @override
  bool get requiresSize => true;

  @override
  ValidationFinding validate(ExecutionContext context) {
    final effectiveMin = minBytes ?? context.policy.minSizeBytes;
    final effectiveMax = maxBytes ?? context.policy.maxSizeBytes;

    if (effectiveMin != null &&
        effectiveMax != null &&
        effectiveMin > effectiveMax) {
      return ValidationFinding.error(
        ruleId: id,
        code: FileGuardErrorCode.ruleExecutionError,
        message: 'Invalid size bounds: minBytes exceeds maxBytes.',
        parameters: {
          'minBytes': effectiveMin,
          'maxBytes': effectiveMax,
        },
      );
    }

    if (effectiveMin == null && effectiveMax == null) {
      return ValidationFinding.passed(
        ruleId: id,
        message: 'No file size limits configured.',
      );
    }

    final sizeBytes = context.metadata.sizeBytes;
    if (sizeBytes == null) {
      return ValidationFinding.unsupported(
        ruleId: id,
        code: FileGuardErrorCode.metadataUnavailable,
        message: 'File size is unavailable for this input.',
      );
    }

    if (effectiveMin != null && sizeBytes < effectiveMin) {
      return ValidationFinding.failed(
        ruleId: id,
        code: FileGuardErrorCode.fileSizeBelowMinimum,
        message:
            'File size ($sizeBytes bytes) is below minimum ($effectiveMin bytes).',
        parameters: {
          'actualBytes': sizeBytes,
          'minBytes': effectiveMin,
        },
      );
    }

    if (effectiveMax != null && sizeBytes > effectiveMax) {
      return ValidationFinding.failed(
        ruleId: id,
        code: FileGuardErrorCode.fileSizeExceeded,
        message:
            'File size ($sizeBytes bytes) exceeds maximum ($effectiveMax bytes).',
        parameters: {
          'actualBytes': sizeBytes,
          'maxBytes': effectiveMax,
        },
      );
    }

    return ValidationFinding.passed(
      ruleId: id,
      message: 'File size ($sizeBytes bytes) is within allowed limits.',
      parameters: {
        'actualBytes': sizeBytes,
        if (effectiveMin != null) 'minBytes': effectiveMin,
        if (effectiveMax != null) 'maxBytes': effectiveMax,
      },
    );
  }
}
