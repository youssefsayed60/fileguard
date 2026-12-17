import 'package:fileguard/fileguard.dart';
import 'package:test/test.dart';

void main() {
  group('FileSizeRule', () {
    test('accepts exact boundary sizes and rejects outside bounds', () async {
      final policy = ValidationPolicy(
        minSizeBytes: 5,
        maxSizeBytes: 10,
        rules: const [FileSizeRule()],
      );

      final exactMin = await FileGuard.validate(
        input: FileInput.fromBytes(List.filled(5, 0), name: 'min.bin'),
        policy: policy,
      );
      expect(exactMin.isValid, isTrue);
      expect(exactMin.status, ValidationStatus.passed);

      final exactMax = await FileGuard.validate(
        input: FileInput.fromBytes(List.filled(10, 0), name: 'max.bin'),
        policy: policy,
      );
      expect(exactMax.isValid, isTrue);
      expect(exactMax.status, ValidationStatus.passed);

      final tooSmall = await FileGuard.validate(
        input: FileInput.fromBytes(List.filled(4, 0), name: 'small.bin'),
        policy: policy,
      );
      expect(tooSmall.isValid, isFalse);
      expect(tooSmall.status, ValidationStatus.failed);
      expect(
        tooSmall.findings.single.code,
        FileGuardErrorCode.fileSizeBelowMinimum,
      );
      expect(tooSmall.findings.single.parameters, {
        'actualBytes': 4,
        'minBytes': 5,
      });

      final tooLarge = await FileGuard.validate(
        input: FileInput.fromBytes(List.filled(11, 0), name: 'large.bin'),
        policy: policy,
      );
      expect(tooLarge.isValid, isFalse);
      expect(tooLarge.status, ValidationStatus.failed);
      expect(
        tooLarge.findings.single.code,
        FileGuardErrorCode.fileSizeExceeded,
      );
      expect(tooLarge.findings.single.parameters, {
        'actualBytes': 11,
        'maxBytes': 10,
      });
    });

    test('measures stream size when sizeBytes is omitted', () async {
      final policy = ValidationPolicy(
        maxSizeBytes: 4,
        rules: const [FileSizeRule()],
      );
      final input = FileInput.fromStream(
        ([_, __]) => Stream<List<int>>.fromIterable([
          [1, 2],
          [3, 4, 5],
        ]),
        name: 'stream.bin',
      );

      final report = await FileGuard.validate(input: input, policy: policy);
      expect(report.isValid, isFalse);
      expect(report.metadata.sizeBytes, 5);
      expect(report.findings.single.code, FileGuardErrorCode.fileSizeExceeded);
    });

    test('reports unsupported when size metadata is unavailable', () async {
      final policy = ValidationPolicy(
        maxSizeBytes: 100,
        rules: const [FileSizeRule()],
      );
      const input = FileInput.metadataOnly(name: 'unknown_size.bin');

      final report = await FileGuard.validate(input: input, policy: policy);
      expect(report.isValid, isFalse);
      expect(report.status, ValidationStatus.unsupported);
      expect(
        report.findings.single.code,
        FileGuardErrorCode.metadataUnavailable,
      );
    });

    test('supports rule-level minBytes/maxBytes overrides', () async {
      final policy = ValidationPolicy(
        maxSizeBytes: 1000,
        rules: const [FileSizeRule(minBytes: 2, maxBytes: 4)],
      );

      final report = await FileGuard.validate(
        input: FileInput.fromBytes([1, 2, 3, 4, 5], name: 'override.bin'),
        policy: policy,
      );
      expect(report.isValid, isFalse);
      expect(report.findings.single.parameters['maxBytes'], 4);
    });
  });
}
