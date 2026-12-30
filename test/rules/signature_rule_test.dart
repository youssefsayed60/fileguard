import 'package:fileguard/fileguard.dart';
import 'package:test/test.dart';

void main() {
  group('SignatureRule', () {
    test('accepts a PNG whose header matches the declared type', () async {
      final policy = ValidationPolicy(
        allowedExtensions: {'png'},
        allowedMimeTypes: {'image/png'},
        rules: const [SignatureRule()],
      );

      final report = await FileGuard.validate(
        input: FileInput.fromBytes(
          const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 1],
          name: 'avatar.png',
          declaredMimeType: 'image/png',
        ),
        policy: policy,
      );

      expect(report.isValid, isTrue);
      expect(
        report.findings.single.parameters['detectedMimeType'],
        'image/png',
      );
    });

    test('rejects a PDF name whose bytes are not a PDF', () async {
      final policy = ValidationPolicy(
        allowedExtensions: {'pdf'},
        allowedMimeTypes: {'application/pdf'},
        rules: const [SignatureRule()],
      );

      final report = await FileGuard.validate(
        input: FileInput.fromBytes(
          const [1, 2, 3, 4],
          name: 'invoice.pdf',
          declaredMimeType: 'application/pdf',
        ),
        policy: policy,
      );

      expect(report.isValid, isFalse);
      expect(
        report.findings.single.code,
        FileGuardErrorCode.signatureMismatch,
      );
    });

    test('allows formats that have no known signature', () async {
      final policy = ValidationPolicy(
        allowedExtensions: {'csv'},
        allowedMimeTypes: {'text/csv'},
        rules: const [SignatureRule()],
      );

      final report = await FileGuard.validate(
        input: FileInput.fromBytes(
          'id,name\n1,ada'.codeUnits,
          name: 'data.csv',
          declaredMimeType: 'text/csv',
        ),
        policy: policy,
      );

      expect(report.isValid, isTrue);
    });

    test('rejects a known signature that does not match the extension',
        () async {
      final policy = ValidationPolicy(
        allowedExtensions: {'csv'},
        rules: const [SignatureRule()],
      );

      final report = await FileGuard.validate(
        input: FileInput.fromBytes(
          const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
          name: 'data.csv',
        ),
        policy: policy,
      );

      expect(report.isValid, isFalse);
      expect(
        report.findings.single.code,
        FileGuardErrorCode.signatureMismatch,
      );
    });

    test('reports unsupported when bytes are unavailable', () async {
      final policy = ValidationPolicy(
        allowedExtensions: {'pdf'},
        rules: const [SignatureRule()],
      );

      final report = await FileGuard.validate(
        input: const FileInput.metadataOnly(name: 'doc.pdf'),
        policy: policy,
      );

      expect(report.isValid, isFalse);
      expect(report.status, ValidationStatus.unsupported);
      expect(
        report.findings.single.code,
        FileGuardErrorCode.ruleUnsupported,
      );
    });
  });
}
