import '../core/file_input.dart';
import '../core/validation_policy.dart';
import '../core/validation_report.dart';
import 'validation_engine.dart';

/// Primary public entry point for running FileGuard validation pipelines.
///
/// FileGuard validates file properties and policy compliance; it is not an
/// antivirus scanner and does not replace server-side security controls.
final class FileGuard {
  final ValidationEngine _engine;

  /// Creates a reusable [FileGuard] instance backed by [engine].
  const FileGuard({
    ValidationEngine engine = const ValidationEngine(),
  }) : _engine = engine;

  /// Default shared [FileGuard] instance.
  static const FileGuard instance = FileGuard();

  /// Validates [input] against [policy] using the default [ValidationEngine].
  static Future<ValidationReport> validate({
    required FileInput input,
    required ValidationPolicy policy,
  }) {
    return instance.run(input: input, policy: policy);
  }

  /// Validates [input] against [policy] using this instance's configured
  /// [ValidationEngine].
  Future<ValidationReport> run({
    required FileInput input,
    required ValidationPolicy policy,
  }) {
    return _engine.validate(input: input, policy: policy);
  }
}
