## 0.1.2

- Measure actual stream size even when a declared `sizeBytes` is supplied, and fail on mismatch.
- Stop size measurement once the counted size exceeds the configured maximum.
- Default `failOnUnsupported` to `true`.
- Reject empty policies, dangerous inner extensions such as `invoice.exe.pdf`, and unexpected multiple extensions.
- Populate `detectedMimeType` from file signatures and add `SignatureRule` for PNG, JPEG, GIF, WebP, PDF, ZIP/Office containers, and Windows PE executables.
- Allow formats with no known signature, such as CSV, unless the bytes match a different known format.
- Return copied bytes from `MemoryFileInput.openRead`.
- Throw `ArgumentError` for invalid `FileSizeRule` bounds.
- Remove the leftover Flutter `.metadata` file and add CI for analyze and test.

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
