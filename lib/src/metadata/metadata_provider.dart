import '../core/file_input.dart';
import '../core/file_metadata.dart';
import '../utils/mime_utils.dart';
import '../utils/path_utils.dart';

/// Exception thrown when a [MetadataProvider] fails to read bytes or metadata
/// from a [FileInput].
final class MetadataReadException implements Exception {
  /// Human-readable description of the read failure.
  final String message;

  /// Underlying error object, if any.
  final Object? cause;

  /// Creates a [MetadataReadException].
  const MetadataReadException(this.message, [this.cause]);

  @override
  String toString() => 'MetadataReadException: $message';
}

/// Extracts normalized [FileMetadata] from a [FileInput].
abstract interface class MetadataProvider {
  /// Resolves metadata for [input].
  ///
  /// When [measureSizeIfMissing] is `true` and [FileInput.sizeBytes] is
  /// `null`, implementations should measure size by streaming
  /// [FileInput.openRead] without buffering the entire file in memory.
  Future<FileMetadata> extract(
    FileInput input, {
    bool measureSizeIfMissing = false,
  });
}

/// Default platform-neutral [MetadataProvider] implementation.
final class DefaultMetadataProvider implements MetadataProvider {
  /// Creates a [DefaultMetadataProvider].
  const DefaultMetadataProvider();

  @override
  Future<FileMetadata> extract(
    FileInput input, {
    bool measureSizeIfMissing = false,
  }) async {
    final name = PathUtils.extractBasename(input.name);
    final extension = PathUtils.extractExtension(name);
    final declaredMimeType =
        MimeUtils.normalizeMimeType(input.declaredMimeType);

    var sizeBytes = input.sizeBytes;
    if (sizeBytes == null && measureSizeIfMissing && input.supportsByteStream) {
      sizeBytes = await _measureStreamSize(input);
    }

    return FileMetadata(
      name: name,
      extension: extension,
      sizeBytes: sizeBytes,
      declaredMimeType: declaredMimeType,
    );
  }

  Future<int> _measureStreamSize(FileInput input) async {
    var totalBytes = 0;
    try {
      await for (final chunk in input.openRead()) {
        totalBytes += chunk.length;
      }
      return totalBytes;
    } catch (error) {
      throw MetadataReadException(
        'Failed to read byte stream while measuring file size.',
        error,
      );
    }
  }
}
