/// Stable, machine-readable error codes emitted in [ValidationFinding.code].
///
/// Applications can match on these constants for programmatic handling or
/// localization without depending on English message strings.
abstract final class FileGuardErrorCode {
  /// The file size is larger than the configured maximum.
  static const String fileSizeExceeded = 'FILE_SIZE_EXCEEDED';

  /// The file size is smaller than the configured minimum.
  static const String fileSizeBelowMinimum = 'FILE_SIZE_BELOW_MINIMUM';

  /// The declared size does not match the size measured from the byte stream.
  static const String fileSizeMismatch = 'FILE_SIZE_MISMATCH';

  /// The file extension is missing or not in the policy allowlist.
  static const String extensionNotAllowed = 'EXTENSION_NOT_ALLOWED';

  /// The declared or detected MIME type is not in the policy allowlist.
  static const String mimeTypeNotAllowed = 'MIME_TYPE_NOT_ALLOWED';

  /// The file signature (magic bytes) does not match the expected format.
  static const String signatureMismatch = 'SIGNATURE_MISMATCH';

  /// Required metadata (such as file name, size, or MIME type) was not
  /// available from the input or adapter.
  static const String metadataUnavailable = 'METADATA_UNAVAILABLE';

  /// The current input or platform adapter cannot perform this check.
  static const String ruleUnsupported = 'RULE_UNSUPPORTED';

  /// Reading bytes or metadata from the input failed.
  static const String fileReadFailed = 'FILE_READ_FAILED';

  /// Image dimensions or pixel count exceed policy limits.
  static const String imageDimensionsExceeded = 'IMAGE_DIMENSIONS_EXCEEDED';

  /// A custom validation rule rejected the input without providing a custom
  /// error code.
  static const String customRuleFailed = 'CUSTOM_RULE_FAILED';

  /// A rule threw an unexpected exception during execution.
  static const String ruleExecutionError = 'RULE_EXECUTION_ERROR';
}
