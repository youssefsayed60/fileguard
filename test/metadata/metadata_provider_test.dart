import 'dart:typed_data';

import 'package:fileguard/fileguard.dart';
import 'package:test/test.dart';

void main() {
  group('DefaultMetadataProvider', () {
    const provider = DefaultMetadataProvider();

    test('normalizes Unix and Windows paths, extensions, and MIME parameters',
        () async {
      final unixInput = FileInput.fromBytes(
        [1, 2, 3],
        name: '/var/uploads/Avatar.PNG',
        declaredMimeType: 'Image/PNG; charset=binary',
      );
      final unixMeta = await provider.extract(unixInput);
      expect(unixMeta.name, 'Avatar.PNG');
      expect(unixMeta.extension, 'png');
      expect(unixMeta.declaredMimeType, 'image/png');
      expect(unixMeta.sizeBytes, 3);

      final winInput = FileInput.fromBytes(
        [1],
        name: r'C:\Users\dev\archive.tar.gz',
      );
      final winMeta = await provider.extract(winInput);
      expect(winMeta.name, 'archive.tar.gz');
      expect(winMeta.extension, 'gz');
    });

    test('returns null extension for dotfiles and trailing dots', () async {
      const dotfile = FileInput.metadataOnly(name: '.gitignore');
      final dotMeta = await provider.extract(dotfile);
      expect(dotMeta.name, '.gitignore');
      expect(dotMeta.extension, isNull);

      const trailingDot = FileInput.metadataOnly(name: 'readme.');
      final trailingMeta = await provider.extract(trailingDot);
      expect(trailingMeta.extension, isNull);
    });

    test('measures stream size when missing and measureSizeIfMissing is true',
        () async {
      var readCount = 0;
      final input = FileInput.fromStream(
        ([_, __]) {
          readCount++;
          return Stream<List<int>>.fromIterable([
            [1, 2, 3],
            [4, 5],
          ]);
        },
        name: 'stream.csv',
      );

      final withoutMeasure =
          await provider.extract(input, measureSizeIfMissing: false);
      expect(withoutMeasure.sizeBytes, isNull);
      expect(readCount, 0);

      final withMeasure =
          await provider.extract(input, measureSizeIfMissing: true);
      expect(withMeasure.sizeBytes, 5);
      expect(readCount, 1);
    });

    test('measures large stream size incrementally without buffering payload',
        () async {
      // Reuse a single 64 KiB buffer across 2048 chunks (128 MiB total) to
      // verify streaming size measurement does not buffer the entire file.
      final sharedChunk = Uint8List(64 * 1024);
      const totalChunks = 2048;
      const expectedBytes = 64 * 1024 * totalChunks;

      final largeStreamInput = FileInput.fromStream(
        ([_, __]) async* {
          for (var i = 0; i < totalChunks; i++) {
            yield sharedChunk;
          }
        },
        name: 'large_video.mp4',
        declaredMimeType: 'video/mp4',
      );

      final report = await FileGuard.validate(
        input: largeStreamInput,
        policy: ValidationPolicy(
          maxSizeBytes: expectedBytes - 1,
          rules: const [FileSizeRule()],
        ),
      );

      expect(report.isValid, isFalse);
      expect(report.metadata.sizeBytes, expectedBytes);
      expect(report.findings.single.code, FileGuardErrorCode.fileSizeExceeded);
    });

    test('throws MetadataReadException when stream fails', () async {
      final failingInput = FileInput.fromStream(
        ([_, __]) => Stream<List<int>>.error(StateError('disk error')),
        name: 'broken.bin',
      );

      await expectLater(
        () => provider.extract(failingInput, measureSizeIfMissing: true),
        throwsA(isA<MetadataReadException>()),
      );
    });
  });
}
