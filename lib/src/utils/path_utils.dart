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

  /// Extracts every normalized extension segment from [fileName].
  ///
  /// `invoice.exe.pdf` returns `['exe', 'pdf']`. Dotfiles and names without an
  /// extension return an empty list.
  static List<String> extractExtensions(String? fileName) {
    final basename = extractBasename(fileName);
    if (basename == null) {
      return const [];
    }
    final parts = basename.split('.');
    if (parts.length < 2 || parts.first.isEmpty) {
      return const [];
    }
    return [
      for (final part in parts.skip(1))
        if (part.isNotEmpty) part.toLowerCase(),
    ];
  }

  /// Executable or script extensions that are unsafe as a non-final suffix.
  static const Set<String> dangerousInnerExtensions = {
    'exe',
    'dll',
    'bat',
    'cmd',
    'com',
    'msi',
    'scr',
    'js',
    'jse',
    'vbs',
    'vbe',
    'ps1',
    'sh',
    'php',
    'phtml',
    'asp',
    'aspx',
    'jar',
    'apk',
    'cgi',
    'pl',
  };

  /// Compound suffixes that are treated as a single extension.
  static const Set<String> compoundExtensions = {
    'tar.gz',
    'tar.bz2',
    'tar.xz',
    'tar.zst',
  };

  /// Whether [fileName] has more than one extension outside the compound allowlist.
  static bool hasUnexpectedMultipleExtensions(String? fileName) {
    final extensions = extractExtensions(fileName);
    if (extensions.length <= 1) {
      return false;
    }
    if (extensions.length == 2 &&
        compoundExtensions.contains('${extensions[0]}.${extensions[1]}')) {
      return false;
    }
    return true;
  }

  /// Returns the first dangerous non-final extension in [fileName], if any.
  ///
  /// `invoice.exe.pdf` returns `'exe'`. Compound names such as `archive.tar.gz`
  /// return `null`.
  static String? dangerousInnerExtension(String? fileName) {
    final extensions = extractExtensions(fileName);
    if (extensions.length < 2) {
      return null;
    }
    for (final extension in extensions.take(extensions.length - 1)) {
      if (dangerousInnerExtensions.contains(extension)) {
        return extension;
      }
    }
    return null;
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
