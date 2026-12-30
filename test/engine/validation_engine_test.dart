import 'package:fileguard/fileguard.dart';
import 'package:test/test.dart';

import '../fixtures/sample_fixtures.dart';

void main() {
  group('ValidationEngine', () {
    test('collects all findings in order when stopOnFirstFailure is false',
        () async {
      final policy = ValidationPolicy(
        allowedExtensions: {'pdf'},
        allowedMimeTypes: {'application/pdf'},
        maxSizeBytes: 2,
        stopOnFirstFailure: false,
      );

      final report = await FileGuard.validate(
        input: SampleFixtures.misleadingExecutable(),
        policy: policy,
      );

      expect(report.isValid, isFalse);
      expect(report.status, ValidationStatus.failed);
      expect(report.findings.length, 4);
      expect(
        report.findings.map((f) => f.ruleId).toList(),
        ['file_size', 'extension', 'mime_type', 'signature'],
      );
      expect(
        report.failures.map((f) => f.code).toList(),
        [
          FileGuardErrorCode.fileSizeExceeded,
          FileGuardErrorCode.extensionNotAllowed,
          FileGuardErrorCode.mimeTypeNotAllowed,
          FileGuardErrorCode.signatureMismatch,
        ],
      );
    });

    test('short-circuits on first failure when stopOnFirstFailure is true',
        () async {
      final policy = ValidationPolicy(
        allowedExtensions: {'pdf'},
        allowedMimeTypes: {'application/pdf'},
        maxSizeBytes: 2,
        stopOnFirstFailure: true,
      );

      final report = await FileGuard.validate(
        input: SampleFixtures.misleadingExecutable(),
        policy: policy,
      );

      expect(report.isValid, isFalse);
      expect(report.findings.length, 1);
      expect(report.findings.single.ruleId, 'file_size');
    });

    test('handles unsupported rules according to failOnUnsupported policy',
        () async {
      const input = FileInput.metadataOnly(
        name: 'avatar.png',
        sizeBytes: 500,
      );

      final permissivePolicy = ValidationPolicy(
        allowedExtensions: {'png'},
        allowedMimeTypes: {'image/png'},
        maxSizeBytes: 1024,
        failOnUnsupported: false,
      );
      final permissiveReport = await FileGuard.validate(
        input: input,
        policy: permissivePolicy,
      );
      expect(permissiveReport.isValid, isTrue);
      expect(permissiveReport.hasUnsupported, isTrue);
      expect(
        permissiveReport.findingFor('mime_type')?.status,
        ValidationStatus.unsupported,
      );

      final strictPolicy = ValidationPolicy(
        allowedExtensions: {'png'},
        allowedMimeTypes: {'image/png'},
        maxSizeBytes: 1024,
        failOnUnsupported: true,
      );
      final strictReport = await FileGuard.validate(
        input: input,
        policy: strictPolicy,
      );
      expect(strictReport.isValid, isFalse);
      expect(strictReport.status, ValidationStatus.unsupported);
    });

    test('handles warning status according to failOnWarning policy', () async {
      final warningRule = CustomRule(
        id: 'large_ish',
        validator: (_) => ValidationFinding.warning(
          ruleId: 'large_ish',
          message: 'File is close to size limit.',
        ),
      );

      final allowWarnings = ValidationPolicy(
        rules: [warningRule],
        failOnWarning: false,
      );
      final allowedReport = await FileGuard.validate(
        input: SampleFixtures.validPngAvatar(),
        policy: allowWarnings,
      );
      expect(allowedReport.isValid, isTrue);
      expect(allowedReport.status, ValidationStatus.warning);
      expect(allowedReport.hasWarnings, isTrue);

      final rejectWarnings = ValidationPolicy(
        rules: [warningRule],
        failOnWarning: true,
      );
      final rejectedReport = await FileGuard.validate(
        input: SampleFixtures.validPngAvatar(),
        policy: rejectWarnings,
      );
      expect(rejectedReport.isValid, isFalse);
      expect(rejectedReport.status, ValidationStatus.warning);
    });

    test('catches exceptions thrown by rules and reports error finding',
        () async {
      final policy = ValidationPolicy(
        rules: [
          CustomRule(
            id: 'boom',
            validator: (_) => throw StateError('unexpected failure'),
          ),
        ],
      );

      final report = await FileGuard.validate(
        input: SampleFixtures.validPngAvatar(),
        policy: policy,
      );

      expect(report.isValid, isFalse);
      expect(report.status, ValidationStatus.error);
      expect(report.hasErrors, isTrue);
      expect(
        report.findings.single.code,
        FileGuardErrorCode.ruleExecutionError,
      );
    });

    test('reports fileReadFailed when stream fails during metadata extraction',
        () async {
      final policy = ValidationPolicy(maxSizeBytes: 100);
      final brokenStream = FileInput.fromStream(
        ([_, __]) => Stream<List<int>>.error(Exception('I/O failure')),
        name: 'broken.pdf',
      );

      final report = await FileGuard.validate(
        input: brokenStream,
        policy: policy,
      );
      expect(report.isValid, isFalse);
      expect(report.status, ValidationStatus.error);
      expect(report.findings.single.code, FileGuardErrorCode.fileReadFailed);
    });

    test('RuleRegistry registers, resolves, and prevents duplicate ids', () {
      final registry = RuleRegistry.withDefaults();
      expect(registry.contains(FileSizeRule.defaultId), isTrue);
      expect(registry.contains(ExtensionRule.defaultId), isTrue);
      expect(registry.contains(MimeTypeRule.defaultId), isTrue);

      expect(
        () => registry.register(FileSizeRule()),
        throwsStateError,
      );

      final custom = CustomRule.predicate(
        id: 'non_empty',
        predicate: (ctx) => (ctx.metadata.sizeBytes ?? 0) > 0,
        failureMessage: 'File cannot be empty.',
      );
      registry.register(custom);

      final resolved = registry.resolveAll(['file_size', 'non_empty']);
      expect(resolved.map((r) => r.id).toList(), ['file_size', 'non_empty']);
      expect(
        () => registry.resolveAll(['missing_rule']),
        throwsArgumentError,
      );
    });
  });
}
