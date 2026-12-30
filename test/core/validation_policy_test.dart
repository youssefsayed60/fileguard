import 'package:fileguard/fileguard.dart';
import 'package:test/test.dart';

void main() {
  group('ValidationPolicy', () {
    test('normalizes extensions and MIME types and enforces immutability', () {
      final extensions = <String>{'.PDF', ' Jpg ', '..png'};
      final mimes = <String>{'Application/PDF; charset=utf-8', ' IMAGE/* '};
      final policy = ValidationPolicy(
        allowedExtensions: extensions,
        allowedMimeTypes: mimes,
        minSizeBytes: 10,
        maxSizeBytes: 1000,
      );

      extensions.add('exe');
      mimes.add('application/x-msdownload');

      expect(policy.allowedExtensions, {'pdf', 'jpg', 'png'});
      expect(policy.allowedMimeTypes, {'application/pdf', 'image/*'});
      expect(
        () => policy.allowedExtensions!.add('txt'),
        throwsUnsupportedError,
      );
      expect(
        () => policy.rules.add(FileSizeRule()),
        throwsUnsupportedError,
      );
      expect(
        policy.rules.map((r) => r.id).toList(),
        ['file_size', 'extension', 'mime_type', 'signature'],
      );
    });

    test('rejects an empty policy with no rules or constraints', () {
      expect(ValidationPolicy.new, throwsArgumentError);
    });

    test('validates size bounds in constructor', () {
      expect(
        () => ValidationPolicy(minSizeBytes: -1),
        throwsArgumentError,
      );
      expect(
        () => ValidationPolicy(maxSizeBytes: -5),
        throwsArgumentError,
      );
      expect(
        () => ValidationPolicy(minSizeBytes: 500, maxSizeBytes: 100),
        throwsArgumentError,
      );
    });
  });
}
