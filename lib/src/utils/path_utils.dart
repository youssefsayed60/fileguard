/// Platform-neutral file name and extension utilities without `dart:io`.
abstract final class PathUtils {
  /// Extracts the basename from [rawName], handling both `/` and `\` separators.
  ///
  /// Returns `null` if [rawName] is `null`, blank, or ends with a separator.
  static String? extractBasename(String? rawName) {
    if (rawName == null) {
      return null;
    }
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final lastSlash = trimmed.lastIndexOf('/');
    final lastBackslash = trimmed.lastIndexOf(r'\');
    final separatorIndex =
        lastSlash > lastBackslash ? lastSlash : lastBackslash;

    final basename =
        separatorIndex >= 0 ? trimmed.substring(separatorIndex + 1) : trimmed;
    if (basename.isEmpty) {
      return null;
    }
    return basename;
  }

  /// Extracts a normalized lowercase file extension (without a leading dot)
  /// from [fileName], or `null` if none exists.
  ///
  /// Hidden dotfiles with a single leading dot (such as `.gitignore`) and
  /// names ending in `.` return `null`.
  static String? extractExtension(String? fileName) {
    final basename = extractBasename(fileName);
    if (basename == null) {
      return null;
    }
    final dotIndex = basename.lastIndexOf('.');
    if (dotIndex <= 0 || dotIndex >= basename.length - 1) {
      return null;
    }
    return basename.substring(dotIndex + 1).toLowerCase();
  }

  /// Normalizes a user-supplied extension string (e.g. `'.JPG '` -> `'jpg'`).
  ///
  /// Returns `null` if [extension] is empty after removing leading dots and
  /// whitespace.
  static String? normalizeExtension(String extension) {
    var value = extension.trim().toLowerCase();
    while (value.startsWith('.')) {
      value = value.substring(1);
    }
    return value.isEmpty ? null : value;
  }
}
