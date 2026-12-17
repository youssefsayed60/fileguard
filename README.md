# FileGuard

A modular file validation engine for Dart and Flutter — validate file types,
sizes, and metadata through one extensible pipeline.

> **Version `0.1.0` — Core Foundation & Basic Validation**
>
> This initial release provides the platform-neutral core engine, `FileInput`
> abstractions, metadata normalization, built-in size/extension/declared-MIME
> rules, and custom rule extensibility without depending on `dart:io` or Flutter.

## Features (v0.1.0)

- **Platform-neutral core**: No `dart:io` or Flutter UI dependencies in `fileguard`.
- **Composable pipeline**: Configure `ValidationPolicy` with built-in and custom `ValidationRule`s.
- **Structured reporting**: Receive immutable `ValidationReport`s with `ValidationStatus` (`passed`, `failed`, `warning`, `unsupported`, `error`), stable `FileGuardErrorCode`s, and localization-friendly `parameters`.
- **Streaming-ready `FileInput`**: Supports in-memory bytes (`FileInput.fromBytes`), chunked streams (`FileInput.fromStream`) that measure size without buffering entire files in memory, and metadata-only inputs (`FileInput.metadataOnly`).
- **Explicit capabilities**: Distinguishes `unsupported` checks (such as missing metadata) from `passed` checks, with `failOnUnsupported` policy control.

## Quick Start

```dart
import 'package:fileguard/fileguard.dart';

Future<void> main() async {
  final policy = ValidationPolicy(
    allowedExtensions: {'pdf', 'png', 'jpg'},
    allowedMimeTypes: {'application/pdf', 'image/png', 'image/jpeg'},
    maxSizeBytes: 10 * 1024 * 1024, // 10 MiB
    rules: const [
      FileSizeRule(),
      ExtensionRule(),
      MimeTypeRule(),
    ],
  );

  final fileInput = FileInput.fromBytes(
    [1, 2, 3, 4],
    name: 'invoice.pdf',
    declaredMimeType: 'application/pdf',
  );

  final report = await FileGuard.validate(
    input: fileInput,
    policy: policy,
  );

  if (report.isValid) {
    // Continue with upload or processing.
  } else {
    for (final finding in report.failures) {
      print('${finding.code}: ${finding.message}');
    }
  }
}
```

## Custom Rules

```dart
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
```

## Platform & Security Limitations

- **Not an antivirus or malware scanner**: FileGuard validates policy constraints and metadata; it does not scan for malware or guarantee that a file is harmless or structurally valid.
- **Declared metadata is untrusted**: File names, extensions, and declared MIME types (`MimeTypeRule`) are client-supplied signals that can be missing, inaccurate, or spoofed.
- **Server validation remains authoritative**: Always repeat critical size, type, authorization, and content checks on the backend before storing or processing uploaded files.
- **Unsupported checks**: When an input cannot provide required metadata (for example missing `declaredMimeType` or `sizeBytes` on a `FileInput.metadataOnly`), rules emit `ValidationStatus.unsupported` (`METADATA_UNAVAILABLE`) rather than silently passing.

## Roadmap

- **0.1.0** (current): Core foundation, `FileInput`, `ValidationPolicy`, `ValidationEngine`, `FileSizeRule`, `ExtensionRule`, `MimeTypeRule`, `CustomRule`.
- **0.2.0**: Magic-byte file signature checks, `fileguard_io` / `fileguard_web` / `fileguard_image` adapters.
- **0.3.0**: Streaming hashing/fingerprinting, resource-limited archive inspection, cancellation.
- **1.0.0**: Stabilized production API.
