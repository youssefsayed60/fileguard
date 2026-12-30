import '../core/error_codes.dart';
import '../core/validation_finding.dart';
import '../engine/execution_context.dart';
import '../utils/path_utils.dart';
import 'validation_rule.dart';

/// Validates that the file name has an allowed extension.
///
/// Note: File extensions are only a filename signal and do not prove the
/// underlying file content format.
final class ExtensionRule extends ValidationRule {
  /// Default rule identifier for [ExtensionRule].
  static const String defaultId = 'extension';

  @override
  final String id;

  /// Optional rule-level extension allowlist override.
  final Set<String>? allowedExtensions;

  /// Whether files with a known name but no extension are permitted.
  final bool allowMissingExtension;

  /// Creates an [ExtensionRule].
  ///
  /// When [allowedExtensions] is `null`, the rule uses
  /// [ValidationPolicy.allowedExtensions].
  const ExtensionRule({
    this.id = defaultId,
    this.allowedExtensions,
    this.allowMissingExtension = false,
  });

  @override
  ValidationFinding validate(ExecutionContext context) {
    final effectiveAllowed = _effectiveAllowed(context);
    if (effectiveAllowed == null) {
      return ValidationFinding.passed(
        ruleId: id,
        message: 'No allowed file extensions configured.',
      );
    }

    if (context.metadata.name == null) {
      return ValidationFinding.unsupported(
        ruleId: id,
        code: FileGuardErrorCode.metadataUnavailable,
        message: 'File name is unavailable to inspect its extension.',
      );
    }

    final sortedAllowed = effectiveAllowed.toList()..sort();
    final dangerousInner =
        PathUtils.dangerousInnerExtension(context.metadata.name);
    if (dangerousInner != null) {
      return ValidationFinding.failed(
        ruleId: id,
        code: FileGuardErrorCode.extensionNotAllowed,
        message:
            'File name contains a dangerous inner extension ".$dangerousInner".',
        parameters: {
          'actualExtension': context.metadata.extension,
          'dangerousInnerExtension': dangerousInner,
          'allowedExtensions': sortedAllowed,
        },
      );
    }

    if (PathUtils.hasUnexpectedMultipleExtensions(context.metadata.name)) {
      return ValidationFinding.failed(
        ruleId: id,
        code: FileGuardErrorCode.extensionNotAllowed,
        message: 'File name contains more than one extension.',
        parameters: {
          'actualExtension': context.metadata.extension,
          'extensions': PathUtils.extractExtensions(context.metadata.name),
          'allowedExtensions': sortedAllowed,
        },
      );
    }

    final extension = context.metadata.extension;

    if (extension == null) {
      if (allowMissingExtension) {
        return ValidationFinding.passed(
          ruleId: id,
          message: 'File has no extension and missing extensions are allowed.',
        );
      }
      return ValidationFinding.failed(
        ruleId: id,
        code: FileGuardErrorCode.extensionNotAllowed,
        message: 'File does not have an allowed extension.',
        parameters: {
          'actualExtension': null,
          'allowedExtensions': sortedAllowed,
        },
      );
    }

    if (!effectiveAllowed.contains(extension)) {
      return ValidationFinding.failed(
        ruleId: id,
        code: FileGuardErrorCode.extensionNotAllowed,
        message: 'File extension ".$extension" is not allowed.',
        parameters: {
          'actualExtension': extension,
          'allowedExtensions': sortedAllowed,
        },
      );
    }

    return ValidationFinding.passed(
      ruleId: id,
      message: 'File extension ".$extension" is allowed.',
      parameters: {
        'actualExtension': extension,
      },
    );
  }

  Set<String>? _effectiveAllowed(ExecutionContext context) {
    final local = allowedExtensions;
    if (local == null) {
      return context.policy.allowedExtensions;
    }
    final normalized = <String>{};
    for (final ext in local) {
      final clean = PathUtils.normalizeExtension(ext);
      if (clean != null) {
        normalized.add(clean);
      }
    }
    return normalized;
  }
}
