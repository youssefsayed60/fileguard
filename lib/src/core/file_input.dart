import 'dart:async';
import 'dart:typed_data';

/// Capabilities that a [FileInput] implementation supports.
enum FileInputCapability {
  /// The input can provide a stream of raw file bytes via [FileInput.openRead].
  byteStream,

  /// The input knows its byte size upfront via [FileInput.sizeBytes] without
  /// needing to consume the byte stream.
  knownSize,

  /// The input supports seeking directly to a byte range `[start, end)`
  /// without reading preceding bytes.
  randomAccessSlice,
}

/// Callback that opens a fresh byte stream for a [StreamFileInput].
typedef ByteStreamFactory = Stream<List<int>> Function([int? start, int? end]);

/// Platform-neutral abstraction over a file or byte source to validate.
///
/// Implementations may wrap in-memory bytes, browser files/blobs, or `dart:io`
/// files via optional adapters without coupling the core package to `dart:io`
/// or Flutter.
abstract class FileInput {
  /// Creates a [FileInput] base instance.
  const FileInput();

  /// Creates an in-memory [FileInput] backed by [bytes].
  ///
  /// The provided byte list is defensively copied so external mutations do not
  /// affect validation. For very large files, prefer a streaming [FileInput]
  /// such as [FileInput.fromStream] or a platform adapter.
  factory FileInput.fromBytes(
    List<int> bytes, {
    String? name,
    String? declaredMimeType,
  }) = MemoryFileInput;

  /// Creates a streaming [FileInput] using [streamFactory].
  ///
  /// [streamFactory] should return a fresh stream each time it is called so
  /// multiple rules can inspect the input independently.
  factory FileInput.fromStream(
    ByteStreamFactory streamFactory, {
    String? name,
    int? sizeBytes,
    String? declaredMimeType,
    bool supportsRandomAccessSlice,
  }) = StreamFileInput;

  /// Creates a metadata-only [FileInput] with no byte stream access.
  ///
  /// Rules that require reading file bytes will report
  /// [ValidationStatus.unsupported] when executed against this input.
  const factory FileInput.metadataOnly({
    String? name,
    int? sizeBytes,
    String? declaredMimeType,
  }) = MetadataOnlyFileInput;

  /// The file name (or path-like label), if known.
  String? get name;

  /// The file size in bytes if known without reading the stream, or `null`.
  int? get sizeBytes;

  /// The client- or platform-declared MIME type, if known.
  ///
  /// Declared MIME types are unverified hints and should not be treated as
  /// proof of actual file content.
  String? get declaredMimeType;

  /// The set of capabilities supported by this input.
  Set<FileInputCapability> get capabilities;

  /// Whether [openRead] can be used to read file bytes.
  bool get supportsByteStream =>
      capabilities.contains(FileInputCapability.byteStream);

  /// Whether [sizeBytes] is known upfront.
  bool get hasKnownSize =>
      capabilities.contains(FileInputCapability.knownSize) && sizeBytes != null;

  /// Opens a stream of bytes for the range `[start, end)`.
  ///
  /// If [start] is omitted, reading begins at byte `0`. If [end] is omitted,
  /// reading continues to the end of the file.
  ///
  /// Throws [UnsupportedError] if [supportsByteStream] is `false`.
  Stream<List<int>> openRead([int? start, int? end]);
}

/// An in-memory [FileInput] backed by a [Uint8List].
final class MemoryFileInput extends FileInput {
  /// Default chunk size (64 KiB) used when streaming in-memory bytes.
  static const int defaultChunkSize = 64 * 1024;

  final Uint8List _bytes;

  @override
  final String? name;

  @override
  final String? declaredMimeType;

  /// Creates an in-memory [FileInput] from [bytes].
  MemoryFileInput(
    List<int> bytes, {
    this.name,
    this.declaredMimeType,
  }) : _bytes = Uint8List.fromList(bytes);

  @override
  int get sizeBytes => _bytes.length;

  @override
  Set<FileInputCapability> get capabilities => const {
        FileInputCapability.byteStream,
        FileInputCapability.knownSize,
        FileInputCapability.randomAccessSlice,
      };

  @override
  Stream<List<int>> openRead([int? start, int? end]) {
    final range = _normalizeRange(start, end, _bytes.length);
    if (range.start >= range.end) {
      return const Stream<List<int>>.empty();
    }

    return _chunkedView(_bytes, range.start, range.end);
  }

  static Stream<List<int>> _chunkedView(
    Uint8List bytes,
    int start,
    int end,
  ) async* {
    var offset = start;
    while (offset < end) {
      final chunkEnd =
          (offset + defaultChunkSize < end) ? offset + defaultChunkSize : end;
      yield Uint8List.fromList(
        Uint8List.sublistView(bytes, offset, chunkEnd),
      );
      offset = chunkEnd;
    }
  }
}

/// A [FileInput] backed by a [ByteStreamFactory].
final class StreamFileInput extends FileInput {
  final ByteStreamFactory _streamFactory;
  final bool _supportsRandomAccessSlice;

  @override
  final String? name;

  @override
  final int? sizeBytes;

  @override
  final String? declaredMimeType;

  /// Creates a streaming [FileInput] backed by [streamFactory].
  StreamFileInput(
    ByteStreamFactory streamFactory, {
    this.name,
    this.sizeBytes,
    this.declaredMimeType,
    bool supportsRandomAccessSlice = false,
  })  : _streamFactory = streamFactory,
        _supportsRandomAccessSlice = supportsRandomAccessSlice {
    if (sizeBytes != null && sizeBytes! < 0) {
      throw ArgumentError.value(
        sizeBytes,
        'sizeBytes',
        'Must be non-negative.',
      );
    }
  }

  @override
  Set<FileInputCapability> get capabilities => Set.unmodifiable({
        FileInputCapability.byteStream,
        if (sizeBytes != null) FileInputCapability.knownSize,
        if (_supportsRandomAccessSlice) FileInputCapability.randomAccessSlice,
      });

  @override
  Stream<List<int>> openRead([int? start, int? end]) {
    final s = start ?? 0;
    if (s < 0) {
      throw RangeError.value(s, 'start', 'Must be non-negative.');
    }
    if (end != null && end < s) {
      throw RangeError.range(end, s, null, 'end');
    }
    if (_supportsRandomAccessSlice || (start == null && end == null)) {
      return _streamFactory(start, end);
    }
    return _sliceStream(_streamFactory(), s, end);
  }

  static Stream<List<int>> _sliceStream(
    Stream<List<int>> source,
    int start,
    int? end,
  ) async* {
    if (end != null && start >= end) {
      return;
    }
    var position = 0;
    await for (final chunk in source) {
      if (chunk.isEmpty) {
        continue;
      }
      final chunkStart = position;
      final chunkEnd = position + chunk.length;
      position = chunkEnd;

      if (chunkEnd <= start) {
        continue;
      }
      if (end != null && chunkStart >= end) {
        break;
      }

      final sliceStart = start > chunkStart ? start - chunkStart : 0;
      final sliceEnd =
          (end != null && end < chunkEnd) ? end - chunkStart : chunk.length;

      if (sliceStart == 0 && sliceEnd == chunk.length) {
        yield chunk;
      } else if (sliceEnd > sliceStart) {
        yield chunk.sublist(sliceStart, sliceEnd);
      }

      if (end != null && chunkEnd >= end) {
        break;
      }
    }
  }
}

/// A [FileInput] containing only metadata without a readable byte stream.
final class MetadataOnlyFileInput extends FileInput {
  @override
  final String? name;

  @override
  final int? sizeBytes;

  @override
  final String? declaredMimeType;

  /// Creates a metadata-only [FileInput].
  const MetadataOnlyFileInput({
    this.name,
    this.sizeBytes,
    this.declaredMimeType,
  });

  @override
  Set<FileInputCapability> get capabilities => {
        if (sizeBytes != null) FileInputCapability.knownSize,
      };

  @override
  Stream<List<int>> openRead([int? start, int? end]) {
    throw UnsupportedError(
      'MetadataOnlyFileInput does not support reading file bytes.',
    );
  }
}

({int start, int end}) _normalizeRange(int? start, int? end, int length) {
  final s = start ?? 0;
  if (s < 0) {
    throw RangeError.value(s, 'start', 'Must be non-negative.');
  }
  if (end != null && end < s) {
    throw RangeError.range(end, s, null, 'end');
  }
  final clampedStart = s > length ? length : s;
  final rawEnd = end ?? length;
  final clampedEnd = rawEnd > length ? length : rawEnd;
  return (start: clampedStart, end: clampedEnd);
}
