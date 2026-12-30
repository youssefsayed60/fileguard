import 'package:fileguard/fileguard.dart';
import 'package:test/test.dart';

void main() {
  group('ExtensionRule', () {
    test('allows matching extensions case-insensitively', () async {
      final policy = ValidationPolicy(
        allowedExtensions: {'pdf', '.PNG'},
        rules: const [ExtensionRule()],
      );

      final report = await FileGuard.validate(
        input: const FileInput.metadataOnly(name: 'Report.PDF'),
        policy: policy,
      );
      expect(report.isValid, isTrue);
      expect(report.findings.single.parameters['actualExtension'], 'pdf');
    });

    test('rejects disallowed or missing extensions', () async {
      final policy = ValidationPolicy(
        allowedExtensions: {'jpg', 'png'},
        rules: const [ExtensionRule()],
      );

      final disallowed = await FileGuard.validate(
        input: const FileInput.metadataOnly(name: 'script.exe'),
        policy: policy,
      );
      expect(disallowed.isValid, isFalse);
      expect(
        disallowed.findings.single.code,
        FileGuardErrorCode.extensionNotAllowed,
      );
      expect(disallowed.findings.single.parameters['actualExtension'], 'exe');

      final missingExt = await FileGuard.validate(
        input: const FileInput.metadataOnly(name: 'README'),
        policy: policy,
      );
      expect(missingExt.isValid, isFalse);
      expect(
        missingExt.findings.single.code,
        FileGuardErrorCode.extensionNotAllowed,
      );
      expect(missingExt.findings.single.parameters['actualExtension'], isNull);
    });

    test('allows missing extension when allowMissingExtension is true',
        () async {
      final policy = ValidationPolicy(
        allowedExtensions: {'txt'},
        rules: const [ExtensionRule(allowMissingExtension: true)],
      );

      final report = await FileGuard.validate(
        input: const FileInput.metadataOnly(name: 'README'),
        policy: policy,
      );
      expect(report.isValid, isTrue);
    });

    test('rejects dangerous inner extensions such as invoice.exe.pdf',
        () async {
      final policy = ValidationPolicy(
        allowedExtensions: {'pdf'},
        rules: const [ExtensionRule()],
      );

      final report = await FileGuard.validate(
        input: const FileInput.metadataOnly(name: 'invoice.exe.pdf'),
        policy: policy,
      );
      expect(report.isValid, isFalse);
      expect(
        report.findings.single.code,
        FileGuardErrorCode.extensionNotAllowed,
      );
      expect(
        report.findings.single.parameters['dangerousInnerExtension'],
        'exe',
      );
    });

    test('rejects unexpected multiple extensions and allows tar.gz', () async {
      final pdfPolicy = ValidationPolicy(
        allowedExtensions: {'pdf'},
        rules: const [ExtensionRule()],
      );
      final backup = await FileGuard.validate(
        input: const FileInput.metadataOnly(name: 'notes.backup.pdf'),
        policy: pdfPolicy,
      );
      expect(backup.isValid, isFalse);
      expect(
        backup.findings.single.code,
        FileGuardErrorCode.extensionNotAllowed,
      );

      final archivePolicy = ValidationPolicy(
        allowedExtensions: {'gz'},
        rules: const [ExtensionRule()],
      );
      final archive = await FileGuard.validate(
        input: const FileInput.metadataOnly(name: 'bundle.tar.gz'),
        policy: archivePolicy,
      );
      expect(archive.isValid, isTrue);
    });

    test('reports unsupported when file name is unavailable', () async {
      final policy = ValidationPolicy(
        allowedExtensions: {'pdf'},
        rules: const [ExtensionRule()],
      );

      final report = await FileGuard.validate(
        input: FileInput.fromBytes([1, 2, 3]),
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
