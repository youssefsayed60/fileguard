import '../core/error_codes.dart';
import '../core/validation_finding.dart';
import '../engine/execution_context.dart';
import '../utils/mime_utils.dart';
import 'validation_rule.dart';

/// Validates that a file's leading bytes match a known signature and the
/// policy's allowed formats.
///
/// Signature checks identify a small set of formats. They do not prove that a
/// file is harmless or structurally complete.
final class SignatureRule extends ValidationRule {
  /// Default rule identifier for [SignatureRule].
  static const String defaultId = 'signature';

  /// Number of leading bytes inspected by this rule.
  static const int headerLength = 32;

  @override
  final String id;

  /// Creates a [SignatureRule].
  const SignatureRule({this.id = defaultId});

  @override
  Future<ValidationFinding> validate(ExecutionContext context) async {
    if (!context.input.supportsByteStream) {
      return ValidationFinding.unsupported(
        ruleId: id,
        code: FileGuardErrorCode.ruleUnsupported,
        message: 'File bytes are unavailable for signature inspection.',
      );
    }

    final header = <int>[];
    await for (final chunk in context.input.openRead(0, headerLength)) {
      header.addAll(chunk);
      if (header.length >= headerLength) {
        break;
      }
    }

    final detected = MimeUtils.refineDetectedMimeType(
      MimeUtils.detectFromHeader(header),
      context.metadata.extension,
    );
    final expectedFromExtension =
        MimeUtils.mimeTypeForExtension(context.metadata.extension);
    final declared = context.metadata.declaredMimeType;
    final expectsKnownSignature = MimeUtils.isDetectableMimeType(
          expectedFromExtension,
        ) ||
        MimeUtils.isDetectableMimeType(declared);

    if (detected == null) {
      if (!expectsKnownSignature) {
        return ValidationFinding.passed(
          ruleId: id,
          message:
              'No signature check is defined for this format; declared type was not contradicted.',
        );
      }
      return ValidationFinding.failed(
        ruleId: id,
        code: FileGuardErrorCode.signatureMismatch,
        message: 'File signature does not match a supported format.',
        parameters: {
          'detectedMimeType': null,
          'declaredMimeType': declared,
          'extension': context.metadata.extension,
        },
      );
    }

    final allowedMimeTypes = context.policy.allowedMimeTypes;
    if (allowedMimeTypes != null &&
        !allowedMimeTypes
            .any((pattern) => MimeUtils.matches(detected, pattern))) {
      return ValidationFinding.failed(
        ruleId: id,
        code: FileGuardErrorCode.signatureMismatch,
        message: 'Detected file type "$detected" is not allowed.',
        parameters: {
          'detectedMimeType': detected,
          'allowedMimeTypes': allowedMimeTypes.toList()..sort(),
        },
      );
    }

    if (context.metadata.extension != null &&
        expectedFromExtension != detected) {
      return ValidationFinding.failed(
        ruleId: id,
        code: FileGuardErrorCode.signatureMismatch,
        message:
            'File signature "$detected" does not match extension ".${context.metadata.extension}".',
        parameters: {
          'detectedMimeType': detected,
          'expectedMimeType': expectedFromExtension,
          'extension': context.metadata.extension,
        },
      );
    }

    if (declared != null &&
        MimeUtils.isDetectableMimeType(declared) &&
        declared != detected) {
      return ValidationFinding.failed(
        ruleId: id,
        code: FileGuardErrorCode.signatureMismatch,
        message:
            'File signature "$detected" does not match declared MIME type "$declared".',
        parameters: {
          'detectedMimeType': detected,
          'declaredMimeType': declared,
        },
      );
    }

    return ValidationFinding.passed(
      ruleId: id,
      message: 'File signature matches "$detected".',
      parameters: {
        'detectedMimeType': detected,
      },
    );
  }
}
