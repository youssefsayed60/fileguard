import 'package:fileguard/fileguard.dart';
import 'package:test/test.dart';

void main() {
  group('MimeTypeRule', () {
    test('matches exact MIME types and parameters case-insensitively',
        () async {
      final policy = ValidationPolicy(
        allowedMimeTypes: {'text/csv', 'application/pdf'},
        rules: const [MimeTypeRule()],
      );

      final report = await FileGuard.validate(
        input: const FileInput.metadataOnly(
          name: 'data.csv',
          declaredMimeType: 'Text/CSV; charset=utf-8',
        ),
        policy: policy,
      );
      expect(report.isValid, isTrue);
      expect(report.findings.single.parameters['actualMimeType'], 'text/csv');
    });

    test('supports wildcard subtype patterns', () async {
      final policy = ValidationPolicy(
        allowedMimeTypes: {'image/*'},
        rules: const [MimeTypeRule()],
      );

      final pngReport = await FileGuard.validate(
        input: const FileInput.metadataOnly(
          name: 'avatar.png',
          declaredMimeType: 'image/png',
        ),
        policy: policy,
      );
      expect(pngReport.isValid, isTrue);

      final pdfReport = await FileGuard.validate(
        input: const FileInput.metadataOnly(
          name: 'doc.pdf',
          declaredMimeType: 'application/pdf',
        ),
        policy: policy,
      );
      expect(pdfReport.isValid, isFalse);
      expect(
        pdfReport.findings.single.code,
        FileGuardErrorCode.mimeTypeNotAllowed,
      );
    });

    test('reports unsupported when MIME type is unavailable', () async {
      final policy = ValidationPolicy(
        allowedMimeTypes: {'application/pdf'},
        rules: const [MimeTypeRule()],
      );

      final report = await FileGuard.validate(
        input: const FileInput.metadataOnly(name: 'doc.pdf'),
        policy: policy,
      );
      expect(report.isValid, isFalse);
      expect(report.status, ValidationStatus.unsupported);
      expect(
        report.findings.single.code,
        FileGuardErrorCode.metadataUnavailable,
      );
    });
  });
}
