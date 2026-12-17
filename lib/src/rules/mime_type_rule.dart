import '../core/error_codes.dart';
import '../core/validation_finding.dart';
import '../engine/execution_context.dart';
import '../utils/mime_utils.dart';
import 'validation_rule.dart';

/// Validates that the file's declared (or detected, when available) MIME type
/// matches the policy allowlist.
///
/// Important limitation: Client- or platform-declared MIME types can be missing,
/// incorrect, or spoofed. Do not treat a passing [MimeTypeRule] result as
/// authoritative proof of file content.
final class MimeTypeRule extends ValidationRule {
  /// Default rule identifier for [MimeTypeRule].
  static const String defaultId = 'mime_type';

  @override
  final String id;

  /// Optional rule-level MIME allowlist override.
  final Set<String>? allowedMimeTypes;

  /// Whether to prefer [FileMetadata.detectedMimeType] when available before
  /// falling back to [FileMetadata.declaredMimeType].
  final bool preferDetected;

  /// Creates a [MimeTypeRule].
  ///
  /// When [allowedMimeTypes] is `null`, the rule uses
  /// [ValidationPolicy.allowedMimeTypes].
  const MimeTypeRule({
    this.id = defaultId,
    this.allowedMimeTypes,
    this.preferDetected = true,
  });

  @override
  ValidationFinding validate(ExecutionContext context) {
    final effectiveAllowed = _effectiveAllowed(context);
    if (effectiveAllowed == null) {
      return ValidationFinding.passed(
        ruleId: id,
        message: 'No allowed MIME types configured.',
      );
    }

    final mimeType = preferDetected
        ? (context.metadata.detectedMimeType ??
            context.metadata.declaredMimeType)
        : context.metadata.declaredMimeType;

    if (mimeType == null) {
      return ValidationFinding.unsupported(
        ruleId: id,
        code: FileGuardErrorCode.metadataUnavailable,
        message: 'MIME type metadata is unavailable for this input.',
      );
    }

    final isAllowed = effectiveAllowed.any(
      (pattern) => MimeUtils.matches(mimeType, pattern),
    );
    final sortedAllowed = effectiveAllowed.toList()..sort();

    if (!isAllowed) {
      return ValidationFinding.failed(
        ruleId: id,
        code: FileGuardErrorCode.mimeTypeNotAllowed,
        message: 'MIME type "$mimeType" is not allowed.',
        parameters: {
          'actualMimeType': mimeType,
          'allowedMimeTypes': sortedAllowed,
        },
      );
    }

    return ValidationFinding.passed(
      ruleId: id,
      message: 'MIME type "$mimeType" is allowed.',
      parameters: {
        'actualMimeType': mimeType,
      },
    );
  }

  Set<String>? _effectiveAllowed(ExecutionContext context) {
    final local = allowedMimeTypes;
    if (local == null) {
      return context.policy.allowedMimeTypes;
    }
    final normalized = <String>{};
    for (final mime in local) {
      final clean = MimeUtils.normalizeMimeType(mime);
      if (clean != null) {
        normalized.add(clean);
      }
    }
    return normalized;
  }
}
