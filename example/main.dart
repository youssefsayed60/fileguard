import 'package:fileguard/fileguard.dart';

Future<void> main() async {
  // Define a reusable validation policy (for example, profile avatar upload).
  final avatarPolicy = ValidationPolicy(
    allowedExtensions: {'png', 'jpg', 'jpeg', 'webp'},
    allowedMimeTypes: {'image/png', 'image/jpeg', 'image/webp'},
    minSizeBytes: 1,
    maxSizeBytes: 5 * 1024 * 1024, // 5 MiB
    rules: [
      FileSizeRule(),
      const ExtensionRule(),
      const MimeTypeRule(),
      const SignatureRule(),
      CustomRule.predicate(
        id: 'no_spaces_in_filename',
        predicate: (ctx) => !(ctx.metadata.name?.contains(' ') ?? false),
        failureMessage: 'File name should not contain spaces.',
        errorCode: 'FILENAME_CONTAINS_SPACES',
      ),
    ],
  );

  // 1. Valid input example.
  final validInput = FileInput.fromBytes(
    <int>[
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      ...List<int>.filled(1016, 1),
    ],
    name: 'profile_avatar.png',
    declaredMimeType: 'image/png',
  );

  final validReport = await FileGuard.validate(
    input: validInput,
    policy: avatarPolicy,
  );
  _printReport('Valid Avatar', validReport);

  // 2. Invalid input example (collects all failures).
  final invalidInput = FileInput.fromBytes(
    List<int>.filled(6 * 1024 * 1024, 1),
    name: 'my script.exe',
    declaredMimeType: 'application/x-msdownload',
  );

  final invalidReport = await FileGuard.validate(
    input: invalidInput,
    policy: avatarPolicy,
  );
  _printReport('Invalid Upload', invalidReport);
}

void _printReport(String label, ValidationReport report) {
  print('=== $label ===');
  print('isValid: ${report.isValid} (status: ${report.status.name})');
  for (final finding in report.findings) {
    final code = finding.code ?? 'OK';
    print(
        '  [${finding.status.name}] ${finding.ruleId} ($code): ${finding.message}');
  }
}
