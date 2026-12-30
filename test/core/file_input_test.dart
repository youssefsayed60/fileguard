import 'dart:typed_data';

import 'package:fileguard/fileguard.dart';
import 'package:test/test.dart';

void main() {
  group('MemoryFileInput', () {
    test('copies input bytes defensively and exposes known size', () {
      final source = <int>[1, 2, 3, 4];
      final input = FileInput.fromBytes(
        source,
        name: 'sample.bin',
        declaredMimeType: 'application/octet-stream',
      );
      source[0] = 99;

      expect(input.name, 'sample.bin');
      expect(input.sizeBytes, 4);
      expect(input.hasKnownSize, isTrue);
      expect(input.supportsByteStream, isTrue);
      expect(
        input.capabilities,
        containsAll([
          FileInputCapability.byteStream,
          FileInputCapability.knownSize,
          FileInputCapability.randomAccessSlice,
        ]),
      );
    });

    test('openRead slices ranges accurately without copying entire payload',
        () async {
      final bytes = Uint8List.fromList(List<int>.generate(10, (i) => i));
      final input = FileInput.fromBytes(bytes, name: 'range.bin');

      final slice = await input.openRead(2, 6).expand((c) => c).toList();
      expect(slice, [2, 3, 4, 5]);

      final clamped = await input.openRead(8, 100).expand((c) => c).toList();
      expect(clamped, [8, 9]);

      final empty = await input.openRead(5, 5).expand((c) => c).toList();
      expect(empty, isEmpty);
    });

    test('openRead returns copies that cannot mutate stored bytes', () async {
      final input = FileInput.fromBytes([1, 2, 3, 4], name: 'copy.bin');
      final chunk = await input.openRead().first;
      chunk[0] = 99;

      final again = await input.openRead().first;
      expect(again[0], 1);
    });

    test('openRead throws RangeError for invalid bounds', () {
      final input = FileInput.fromBytes([1, 2, 3]);
      expect(() => input.openRead(-1), throwsRangeError);
      expect(() => input.openRead(2, 1), throwsRangeError);
    });
  });

  group('StreamFileInput', () {
    test('slices multi-chunk streams when random access is false', () async {
      final input = FileInput.fromStream(
        ([int? start, int? end]) => Stream<List<int>>.fromIterable([
          [0, 1, 2],
          [3, 4],
          [],
          [5, 6, 7, 8],
        ]),
        name: 'chunked.dat',
      );

      expect(input.hasKnownSize, isFalse);
      expect(input.supportsByteStream, isTrue);

      final slice = await input.openRead(2, 7).expand((c) => c).toList();
      expect(slice, [2, 3, 4, 5, 6]);
    });

    test('delegates bounds when supportsRandomAccessSlice is true', () async {
      int? capturedStart;
      int? capturedEnd;
      final input = FileInput.fromStream(
        ([int? start, int? end]) {
          capturedStart = start;
          capturedEnd = end;
          return Stream<List<int>>.value([10, 11]);
        },
        sizeBytes: 100,
        supportsRandomAccessSlice: true,
      );

      expect(input.hasKnownSize, isTrue);
      expect(
        input.capabilities,
        contains(FileInputCapability.randomAccessSlice),
      );

      final result = await input.openRead(10, 12).expand((c) => c).toList();
      expect(result, [10, 11]);
      expect(capturedStart, 10);
      expect(capturedEnd, 12);
    });

    test('openRead stops pulling upstream chunks once end offset is reached',
        () async {
      var chunksPulled = 0;
      Stream<List<int>> lazyChunks([int? _, int? __]) async* {
        for (var i = 0; i < 100; i++) {
          chunksPulled++;
          yield List<int>.filled(8, i);
        }
      }

      final input = FileInput.fromStream(lazyChunks, name: 'large.bin');
      final header = await input.openRead(0, 6).expand((c) => c).toList();

      expect(header, List<int>.filled(6, 0));
      expect(chunksPulled, 1);
    });

    test('throws ArgumentError for negative sizeBytes', () {
      expect(
        () => FileInput.fromStream(
          ([_, __]) => const Stream.empty(),
          sizeBytes: -1,
        ),
        throwsArgumentError,
      );
    });
  });

  group('MetadataOnlyFileInput', () {
    test('reports capabilities without byte stream and throws on openRead', () {
      const withSize = FileInput.metadataOnly(
        name: 'doc.pdf',
        sizeBytes: 512,
        declaredMimeType: 'application/pdf',
      );
      expect(withSize.supportsByteStream, isFalse);
      expect(withSize.hasKnownSize, isTrue);
      expect(() => withSize.openRead(), throwsUnsupportedError);

      const withoutSize = FileInput.metadataOnly(name: 'doc.pdf');
      expect(withoutSize.hasKnownSize, isFalse);
      expect(withoutSize.capabilities, isEmpty);
    });
  });
}
