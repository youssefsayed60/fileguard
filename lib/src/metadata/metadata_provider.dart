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
  /// When [measureSizeIfMissing] is `true` and a byte stream is available,
  /// implementations should measure the actual size instead of trusting a
  /// declared [FileInput.sizeBytes]. If [stopAfterBytes] is set, measurement
  /// may stop once the counted size exceeds that limit.
  Future<FileMetadata> extract(
    FileInput input, {
    bool measureSizeIfMissing = false,
    int? stopAfterBytes,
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
    int? stopAfterBytes,
  }) async {
    final name = PathUtils.extractBasename(input.name);
    final extension = PathUtils.extractExtension(name);
    final declaredMimeType =
        MimeUtils.normalizeMimeType(input.declaredMimeType);

    final declaredSize = input.sizeBytes;
    var sizeBytes = declaredSize;
    var sizeMismatch = false;

    String? detectedMimeType;
    if (input.supportsByteStream) {
      detectedMimeType = MimeUtils.refineDetectedMimeType(
        MimeUtils.detectFromHeader(await _readHeader(input)),
        extension,
      );
    }

    if (input.supportsByteStream && measureSizeIfMissing) {
      final measurement = await _measureStreamSize(
        input,
        stopAfterBytes: stopAfterBytes,
      );
      sizeBytes = measurement.bytes;
      if (declaredSize != null) {
        if (measurement.complete && declaredSize != sizeBytes) {
          sizeMismatch = true;
        } else if (!measurement.complete &&
            stopAfterBytes != null &&
            declaredSize <= stopAfterBytes) {
          sizeMismatch = true;
        }
      }
    }

    return FileMetadata(
      name: name,
      extension: extension,
      sizeBytes: sizeBytes,
      declaredMimeType: declaredMimeType,
      detectedMimeType: detectedMimeType,
      extra: {
        if (declaredSize != null) 'declaredSizeBytes': declaredSize,
        if (sizeMismatch) 'sizeMismatch': true,
        if (sizeMismatch) 'measuredSizeBytes': sizeBytes,
      },
    );
  }

  Future<List<int>> _readHeader(FileInput input) async {
    final header = <int>[];
    try {
      await for (final chunk in input.openRead(0, 32)) {
        header.addAll(chunk);
        if (header.length >= 32) {
          break;
        }
      }
      return header;
    } catch (error) {
      throw MetadataReadException(
        'Failed to read byte stream while inspecting the file header.',
        error,
      );
    }
  }

  Future<({int bytes, bool complete})> _measureStreamSize(
    FileInput input, {
    int? stopAfterBytes,
  }) async {
    var totalBytes = 0;
    try {
      await for (final chunk in input.openRead()) {
        totalBytes += chunk.length;
        if (stopAfterBytes != null && totalBytes > stopAfterBytes) {
          return (bytes: totalBytes, complete: false);
        }
      }
      return (bytes: totalBytes, complete: true);
    } catch (error) {
      throw MetadataReadException(
        'Failed to read byte stream while measuring file size.',
        error,
      );
    }
  }
}
