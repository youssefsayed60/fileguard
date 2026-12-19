## 0.1.1

- Improved `README.md` with a full overview, installation guide, usage examples, and security notes.
- Added repository metadata to `pubspec.yaml`.

## 0.1.0

- Initial core foundation release of `fileguard`:
  - Added `FileInput` (`FileInput.fromBytes`, `FileInput.fromStream`, `FileInput.metadataOnly`) and `FileInputCapability`.
  - Added `FileMetadata`, `DefaultMetadataProvider`, and `MetadataProvider` with streaming byte-size measurement.
  - Added `ValidationPolicy`, `ValidationReport`, `ValidationFinding`, `ValidationStatus`, and `FileGuardErrorCode`.
  - Added `ValidationEngine`, `ExecutionContext`, `RuleRegistry`, and `FileGuard.validate`.
  - Added built-in rules: `FileSizeRule`, `ExtensionRule`, `MimeTypeRule`, and `CustomRule`.
  - Added unit tests, synthetic fixtures, and runnable `example/main.dart`.