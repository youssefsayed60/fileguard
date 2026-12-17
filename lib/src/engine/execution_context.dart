import '../core/file_input.dart';
import '../core/file_metadata.dart';
import '../core/validation_policy.dart';

/// Context passed to each [ValidationRule] during pipeline execution.
final class ExecutionContext {
  /// The file input currently being validated.
  final FileInput input;

  /// Normalized metadata resolved before rule execution.
  final FileMetadata metadata;

  /// The active policy governing this validation run.
  final ValidationPolicy policy;

  /// Mutable per-execution state map allowing rules to share cached derived
  /// values without re-reading streams.
  final Map<String, Object?> sharedState;

  /// Creates an [ExecutionContext].
  ExecutionContext({
    required this.input,
    required this.metadata,
    required this.policy,
    Map<String, Object?>? sharedState,
  }) : sharedState = sharedState ?? <String, Object?>{};
}
