import 'package:fileguard/fileguard.dart';
import 'package:test/test.dart';

void main() {
  test('rejects a spoofed declared size when the stream is larger', () async {
    final input = FileInput.fromStream(
      ([_, __]) => Stream<List<int>>.fromIterable([
        List<int>.filled(64, 1),
      ]),
      name: 'photo.png',
      sizeBytes: 10,
      declaredMimeType: 'image/png',
    );

    final report = await FileGuard.validate(
      input: input,
      policy: ValidationPolicy(
        allowedExtensions: {'png'},
        maxSizeBytes: 20,
        rules: [FileSizeRule()],
      ),
    );

    expect(report.isValid, isFalse);
    expect(
      report.failures.map((finding) => finding.code),
      contains(FileGuardErrorCode.fileSizeMismatch),
    );
  });

  test('default policy fails when required MIME metadata is missing', () async {
    final report = await FileGuard.validate(
      input: const FileInput.metadataOnly(
        name: 'avatar.png',
        sizeBytes: 500,
      ),
      policy: ValidationPolicy(
        allowedExtensions: {'png'},
        allowedMimeTypes: {'image/png'},
        maxSizeBytes: 1024,
      ),
    );

    expect(report.isValid, isFalse);
    expect(report.hasUnsupported, isTrue);
  });

  test('stops measuring a stream once the maximum size is exceeded', () async {
    var chunksRead = 0;
    final input = FileInput.fromStream(
      ([_, __]) async* {
        for (var i = 0; i < 20; i++) {
          chunksRead++;
          yield List<int>.filled(16, i);
        }
      },
      name: 'big.bin',
    );

    final report = await FileGuard.validate(
      input: input,
      policy: ValidationPolicy(
        maxSizeBytes: 32,
        rules: [FileSizeRule()],
      ),
    );

    expect(report.isValid, isFalse);
    expect(chunksRead, lessThan(20));
    expect(report.findings.single.code, FileGuardErrorCode.fileSizeExceeded);
  });
}
