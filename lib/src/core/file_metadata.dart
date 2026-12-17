/// Normalized metadata resolved from a [FileInput].
final class FileMetadata {
  /// Normalized file name (basename, without directory path segments), if any.
  final String? name;

  /// Normalized lowercase file extension without a leading dot (e.g. `'pdf'`),
  /// or `null` if unavailable or absent.
  final String? extension;

  /// File size in bytes, if known or measured.
  final int? sizeBytes;

  /// Normalized lowercase declared MIME type (without parameters), if known.
  final String? declaredMimeType;

  /// Content-detected MIME type (for example from file signature inspection),
  /// if available.
  final String? detectedMimeType;

  /// Additional adapter- or inspector-provided metadata.
  final Map<String, Object?> extra;

  /// Creates an immutable [FileMetadata] instance.
  FileMetadata({
    this.name,
    this.extension,
    this.sizeBytes,
    this.declaredMimeType,
    this.detectedMimeType,
    Map<String, Object?> extra = const {},
  }) : extra = Map.unmodifiable(extra);

  /// Returns a copy of this metadata with the specified fields updated.
  FileMetadata copyWith({
    String? name,
    String? extension,
    int? sizeBytes,
    String? declaredMimeType,
    String? detectedMimeType,
    Map<String, Object?>? extra,
  }) {
    return FileMetadata(
      name: name ?? this.name,
      extension: extension ?? this.extension,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      declaredMimeType: declaredMimeType ?? this.declaredMimeType,
      detectedMimeType: detectedMimeType ?? this.detectedMimeType,
      extra: extra ?? this.extra,
    );
  }

  @override
  String toString() =>
      'FileMetadata(name: $name, extension: $extension, sizeBytes: $sizeBytes, '
      'declaredMimeType: $declaredMimeType, detectedMimeType: $detectedMimeType)';
}
