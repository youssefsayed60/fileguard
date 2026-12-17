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
}
