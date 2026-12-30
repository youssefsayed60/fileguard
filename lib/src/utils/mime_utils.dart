/// Utilities for normalizing and matching MIME media types.
abstract final class MimeUtils {
  /// Normalizes a MIME type string by stripping parameters (such as
  /// `; charset=utf-8`), trimming whitespace, and lowercasing.
  ///
  /// Returns `null` if [rawMimeType] is `null` or blank.
  static String? normalizeMimeType(String? rawMimeType) {
    if (rawMimeType == null) {
      return null;
    }
    final semicolonIndex = rawMimeType.indexOf(';');
    final mediaType = (semicolonIndex >= 0
            ? rawMimeType.substring(0, semicolonIndex)
            : rawMimeType)
        .trim()
        .toLowerCase();
    return mediaType.isEmpty ? null : mediaType;
  }

  /// Checks whether [actualMimeType] matches [allowedPattern].
  ///
  /// Supports exact matches (e.g. `'application/pdf'`), subtype wildcards
  /// (e.g. `'image/*'`), and universal wildcard (`'*/*'`).
  static bool matches(String actualMimeType, String allowedPattern) {
    final actual = normalizeMimeType(actualMimeType);
    final pattern = normalizeMimeType(allowedPattern);
    if (actual == null || pattern == null) {
      return false;
    }
    if (pattern == '*/*' || actual == pattern) {
      return true;
    }
    if (pattern.endsWith('/*')) {
      final actualSlash = actual.indexOf('/');
      if (actualSlash <= 0 || actualSlash >= actual.length - 1) {
        return false;
      }
      final patternType = pattern.substring(0, pattern.length - 2);
      final actualType = actual.substring(0, actualSlash);
      return actualType == patternType;
    }
    return false;
  }

  /// Detects a MIME type from the leading bytes of a file, or `null` if the
  /// header is not recognized.
  static String? detectFromHeader(List<int> headerBytes) {
    if (_startsWith(
      headerBytes,
      const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
    )) {
      return 'image/png';
    }
    if (_startsWith(headerBytes, const [0xFF, 0xD8, 0xFF])) {
      return 'image/jpeg';
    }
    if (_startsWith(headerBytes, const [0x47, 0x49, 0x46, 0x38])) {
      return 'image/gif';
    }
    if (headerBytes.length >= 12 &&
        _startsWith(headerBytes, const [0x52, 0x49, 0x46, 0x46]) &&
        headerBytes[8] == 0x57 &&
        headerBytes[9] == 0x45 &&
        headerBytes[10] == 0x42 &&
        headerBytes[11] == 0x50) {
      return 'image/webp';
    }
    if (_startsWith(headerBytes, const [0x25, 0x50, 0x44, 0x46])) {
      return 'application/pdf';
    }
    if (_startsWith(headerBytes, const [0x50, 0x4B, 0x03, 0x04]) ||
        _startsWith(headerBytes, const [0x50, 0x4B, 0x05, 0x06]) ||
        _startsWith(headerBytes, const [0x50, 0x4B, 0x07, 0x08])) {
      return 'application/zip';
    }
    if (_startsWith(headerBytes, const [0x4D, 0x5A])) {
      return 'application/vnd.microsoft.portable-executable';
    }
    return null;
  }

  /// MIME types that [detectFromHeader] can recognize.
  static const Set<String> detectableMimeTypes = {
    'image/png',
    'image/jpeg',
    'image/gif',
    'image/webp',
    'application/pdf',
    'application/zip',
    'application/vnd.microsoft.portable-executable',
  };

  /// Whether [mimeType] is a format FileGuard can identify from magic bytes.
  static bool isDetectableMimeType(String? mimeType) {
    final normalized = normalizeMimeType(mimeType);
    if (normalized == null) {
      return false;
    }
    return detectableMimeTypes.contains(normalized) ||
        normalized ==
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document' ||
        normalized ==
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' ||
        normalized ==
            'application/vnd.openxmlformats-officedocument.presentationml.presentation';
  }

  /// Refines a ZIP signature into an Office MIME type when the extension says so.
  static String? refineDetectedMimeType(String? detected, String? extension) {
    if (detected != 'application/zip') {
      return detected;
    }
    switch (extension) {
      case 'docx':
      case 'xlsx':
      case 'pptx':
        return mimeTypeForExtension(extension);
      default:
        return detected;
    }
  }

  /// Maps a known file extension to the MIME type implied by that extension.
  static String? mimeTypeForExtension(String? extension) {
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'pdf':
        return 'application/pdf';
      case 'zip':
        return 'application/zip';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'xlsx':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case 'pptx':
        return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
      case 'exe':
      case 'dll':
        return 'application/vnd.microsoft.portable-executable';
      default:
        return null;
    }
  }

  static bool _startsWith(List<int> bytes, List<int> prefix) {
    if (bytes.length < prefix.length) {
      return false;
    }
    for (var i = 0; i < prefix.length; i++) {
      if (bytes[i] != prefix[i]) {
        return false;
      }
    }
    return true;
  }
}
