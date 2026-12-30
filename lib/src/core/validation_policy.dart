import '../rules/extension_rule.dart';
import '../rules/file_size_rule.dart';
import '../rules/mime_type_rule.dart';
import '../rules/signature_rule.dart';
import '../rules/validation_rule.dart';
import '../utils/mime_utils.dart';
import '../utils/path_utils.dart';

/// Immutable validation configuration describing allowed formats, size limits,
/// and rules to execute.
final class ValidationPolicy {
  /// Normalized lowercase extensions allowed without leading dots, or `null` if
  /// the policy does not restrict extensions.
  final Set<String>? allowedExtensions;

  /// Normalized lowercase MIME types (or wildcard patterns like `'image/*'`)
  /// allowed by this policy, or `null` if the policy does not restrict MIME
  /// types.
  final Set<String>? allowedMimeTypes;

  /// Minimum allowed file size in bytes (inclusive), or `null` if unbounded.
  final int? minSizeBytes;

  /// Maximum allowed file size in bytes (inclusive), or `null` if unbounded.
  final int? maxSizeBytes;

  /// Ordered list of rules to execute during validation.
  final List<ValidationRule> rules;

  /// Whether rule execution should stop as soon as a rule returns
  /// [ValidationStatus.failed] or [ValidationStatus.error].
  ///
  /// Defaults to `false` (collect all findings).
  final bool stopOnFirstFailure;

  /// Whether any [ValidationStatus.unsupported] finding causes
  /// [ValidationReport.isValid] to be `false`.
  ///
  /// Defaults to `true`, so a required check that cannot run invalidates the
  /// report. Set to `false` only when a missing capability should be ignored.
  final bool failOnUnsupported;

  /// Whether [ValidationStatus.warning] findings cause
  /// [ValidationReport.isValid] to be `false`.
  final bool failOnWarning;

  /// Whether the engine may stream [FileInput.openRead] to count bytes when
  /// [FileInput.sizeBytes] is `null` and a rule requires size.
  final bool measureSizeFromStream;

  /// Creates an immutable [ValidationPolicy].
  ///
  /// If [rules] is omitted (`null`), default rules are created automatically
  /// for the constraints configured on this policy ([FileSizeRule],
  /// [ExtensionRule], [MimeTypeRule], and [SignatureRule]).
  ///
  /// Throws [ArgumentError] if the resulting rule list is empty.
  ValidationPolicy({
    Set<String>? allowedExtensions,
    Set<String>? allowedMimeTypes,
    this.minSizeBytes,
    this.maxSizeBytes,
    List<ValidationRule>? rules,
    this.stopOnFirstFailure = false,
    this.failOnUnsupported = true,
    this.failOnWarning = false,
    this.measureSizeFromStream = true,
  })  : allowedExtensions = _normalizeExtensions(allowedExtensions),
        allowedMimeTypes = _normalizeMimeTypes(allowedMimeTypes),
        rules = List.unmodifiable(
          rules ??
              _defaultRulesFor(
                hasSizeConstraint: minSizeBytes != null || maxSizeBytes != null,
                hasExtensionConstraint: allowedExtensions != null,
                hasMimeConstraint: allowedMimeTypes != null,
              ),
        ) {
    if (this.rules.isEmpty) {
      throw ArgumentError(
        'ValidationPolicy requires at least one rule or constraint.',
      );
    }
    if (minSizeBytes != null && minSizeBytes! < 0) {
      throw ArgumentError.value(
        minSizeBytes,
        'minSizeBytes',
        'Must be non-negative.',
      );
    }
    if (maxSizeBytes != null && maxSizeBytes! < 0) {
      throw ArgumentError.value(
        maxSizeBytes,
        'maxSizeBytes',
        'Must be non-negative.',
      );
    }
    if (minSizeBytes != null &&
        maxSizeBytes != null &&
        minSizeBytes! > maxSizeBytes!) {
      throw ArgumentError(
        'minSizeBytes ($minSizeBytes) cannot exceed maxSizeBytes ($maxSizeBytes).',
      );
    }
  }

  static Set<String>? _normalizeExtensions(Set<String>? raw) {
    if (raw == null) {
      return null;
    }
    final normalized = <String>{};
    for (final ext in raw) {
      final clean = PathUtils.normalizeExtension(ext);
      if (clean != null) {
        normalized.add(clean);
      }
    }
    return Set.unmodifiable(normalized);
  }

  static Set<String>? _normalizeMimeTypes(Set<String>? raw) {
    if (raw == null) {
      return null;
    }
    final normalized = <String>{};
    for (final mime in raw) {
      final clean = MimeUtils.normalizeMimeType(mime);
      if (clean != null) {
        normalized.add(clean);
      }
    }
    return Set.unmodifiable(normalized);
  }

  static List<ValidationRule> _defaultRulesFor({
    required bool hasSizeConstraint,
    required bool hasExtensionConstraint,
    required bool hasMimeConstraint,
  }) {
    return <ValidationRule>[
      if (hasSizeConstraint) FileSizeRule(),
      if (hasExtensionConstraint) const ExtensionRule(),
      if (hasMimeConstraint) const MimeTypeRule(),
      if (hasExtensionConstraint || hasMimeConstraint) const SignatureRule(),
    ];
  }
}
