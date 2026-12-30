/// A modular, cross-platform file validation engine for Dart and Flutter.
///
/// FileGuard validates file properties and policy compliance; it is not an
/// antivirus scanner and does not guarantee that a file is safe or replace
/// server-side validation.
library;

export 'src/core/error_codes.dart' show FileGuardErrorCode;
export 'src/core/file_input.dart'
    show
        ByteStreamFactory,
        FileInput,
        FileInputCapability,
        MemoryFileInput,
        MetadataOnlyFileInput,
        StreamFileInput;
export 'src/core/file_metadata.dart' show FileMetadata;
export 'src/core/validation_finding.dart' show ValidationFinding;
export 'src/core/validation_policy.dart' show ValidationPolicy;
export 'src/core/validation_report.dart' show ValidationReport;
export 'src/core/validation_status.dart' show ValidationStatus;
export 'src/engine/execution_context.dart' show ExecutionContext;
export 'src/engine/file_guard.dart' show FileGuard;
export 'src/engine/rule_registry.dart' show RuleRegistry;
export 'src/engine/validation_engine.dart' show ValidationEngine;
export 'src/metadata/metadata_provider.dart'
    show DefaultMetadataProvider, MetadataProvider, MetadataReadException;
export 'src/rules/custom_rule.dart'
    show CustomRule, CustomRulePredicate, CustomRuleValidator;
export 'src/rules/extension_rule.dart' show ExtensionRule;
export 'src/rules/file_size_rule.dart' show FileSizeRule;
export 'src/rules/mime_type_rule.dart' show MimeTypeRule;
export 'src/rules/signature_rule.dart' show SignatureRule;
export 'src/rules/validation_rule.dart' show ValidationRule;
