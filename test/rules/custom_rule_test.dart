import 'package:fileguard/fileguard.dart';
import 'package:test/test.dart';

void main() {
  group('CustomRule', () {
    test('supports predicate-based custom validation', () async {
      final policy = ValidationPolicy(
        rules: [
          CustomRule.predicate(
            id: 'no_spaces',
            predicate: (ctx) => !(ctx.metadata.name?.contains(' ') ?? false),
            failureMessage: 'File name must not contain spaces.',
            errorCode: 'FILENAME_CONTAINS_SPACES',
          ),
        ],
      );

      final bad = await FileGuard.validate(
        input: const FileInput.metadataOnly(name: 'my file.pdf'),
        policy: policy,
      );
      expect(bad.isValid, isFalse);
      expect(bad.findings.single.code, 'FILENAME_CONTAINS_SPACES');

      final good = await FileGuard.validate(
        input: const FileInput.metadataOnly(name: 'my_file.pdf'),
        policy: policy,
      );
      expect(good.isValid, isTrue);
    });

    test('supports async validator and sharedState across rules', () async {
      final policy = ValidationPolicy(
        rules: [
          CustomRule(
            id: 'read_header',
            validator: (ctx) async {
              final firstChunk = await ctx.input.openRead(0, 4).first;
              ctx.sharedState['header'] = firstChunk;
              return ValidationFinding.passed(ruleId: 'read_header');
            },
          ),
          CustomRule.predicate(
            id: 'check_header',
            predicate: (ctx) {
              final header = ctx.sharedState['header'] as List<int>?;
              return header != null && header.length == 4 && header[0] == 0x25;
            },
            failureMessage: 'Unexpected file header.',
          ),
        ],
      );

      final report = await FileGuard.validate(
        input: FileInput.fromBytes([0x25, 0x50, 0x44, 0x46], name: 'doc.pdf'),
        policy: policy,
      );
      expect(report.isValid, isTrue);
      expect(report.findings.length, 2);
    });
  });
}
