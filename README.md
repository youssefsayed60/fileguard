# FileGuard

A modular file validation engine for Dart and Flutter. Validate file types, sizes, and metadata through one extensible, platform-neutral pipeline, with structured and localization-friendly results.

> **Version `0.1.2` — Safer defaults and content checks**
>
> This release keeps the platform-neutral core engine and adds signature checks, stricter defaults, and measured file sizes. The core package depends on neither `dart:io` nor Flutter.

## Why FileGuard?

Any app that accepts uploads or imports (avatars, PDFs, CSVs, chat attachments, documents) tends to run into the same problems:

- **Duplicated validation logic**: size, extension, and MIME checks get rewritten in every screen, form, or service.
- **Unreliable client metadata**: file names, extensions, and declared MIME types can be missing, malformed, inconsistent across platforms, or spoofed.
- **Inconsistent limits and errors**: different screens enforce slightly different byte limits or use ad-hoc error strings.
- **Platform coupling**: importing `dart:io` or Flutter types into validation code breaks web and pure-Dart reuse.
- **Poor diagnostics**: a plain `bool` hides which rule failed, why, and with which values, which makes localization and user feedback hard.
- **Memory pressure on large files**: reading a whole file into a `Uint8List` just to check its size risks slowdowns or out-of-memory crashes.
- **Hard-to-test flows**: validation tied to file pickers, widgets, and upload clients is slow and fragile to test.

FileGuard solves these with a single reusable policy pipeline: describe your constraints once in a `ValidationPolicy`, then validate any `FileInput` against it and get back a structured `ValidationReport`.

## Features

- **Platform-neutral core**: pure Dart, zero runtime dependencies, no `dart:io` and no Flutter UI imports. The same code runs in Flutter (mobile, web, desktop), Dart CLI tools, and Dart backends.
- **Composable pipeline**: configure a `ValidationPolicy` with built-in rules and your own custom `ValidationRule`s.
- **Structured reporting**: immutable `ValidationReport`s with an overall `ValidationStatus` (`passed`, `failed`, `warning`, `unsupported`, `error`), stable `FileGuardErrorCode`s, and localization-friendly `parameters`.
- **Streaming-ready input**: validate in-memory bytes, chunked streams, or metadata-only inputs. File size can be measured from a stream without buffering the whole file.
- **Explicit capabilities**: a check that cannot run (for example, missing metadata) is reported as `unsupported`, never silently treated as `passed`.
- **Safe failure handling**: unexpected exceptions inside a rule are isolated into `error` findings instead of crashing your app.

## Installation

Add FileGuard to your `pubspec.yaml`:

```yaml
dependencies:
  fileguard: ^0.1.2
```

Then run:

```bash
dart pub get
# or, in a Flutter project
flutter pub get
```

## Quick Start

```dart
import 'package:fileguard/fileguard.dart';

Future<void> main() async {
  final policy = ValidationPolicy(
    allowedExtensions: {'pdf', 'png', 'jpg'},
    allowedMimeTypes: {'application/pdf', 'image/png', 'image/jpeg'},
    maxSizeBytes: 10 * 1024 * 1024, // 10 MiB
    rules: [
      FileSizeRule(),
      ExtensionRule(),
      MimeTypeRule(),
      SignatureRule(),
    ],
  );

  final fileInput = FileInput.fromBytes(
    [0x25, 0x50, 0x44, 0x46, 0x2D], // %PDF-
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

If you omit `rules`, the policy automatically builds `FileSizeRule`, `ExtensionRule`, `MimeTypeRule`, and `SignatureRule` for whichever constraints you configured. An empty policy with no rules or constraints throws an `ArgumentError`.

## Core Concepts

### `FileInput`

`FileInput` decouples validation from `dart:io` `File` and browser `Blob` types. Three constructors are available:

| Constructor | Use it when |
| --- | --- |
| `FileInput.fromBytes` | You already have the bytes in memory. The bytes are defensively copied, `sizeBytes` is known, and data can be read in 64 KiB chunks. |
| `FileInput.fromStream` | The file is large or comes from a stream. Wraps a stream factory so several rules can each open a fresh stream, and supports bounded reads that cancel the upstream early. |
| `FileInput.metadataOnly` | You only have metadata (name, size, declared MIME type) and no byte access. Reading bytes throws `UnsupportedError`, so rules can tell "cannot check" apart from "passed". |

Each input exposes its capabilities (`byteStream`, `knownSize`, `randomAccessSlice`) so rules know what they can rely on.

### Metadata normalization

Before any rule runs, FileGuard builds an immutable `FileMetadata` from the input:

- **Name and extension**: `/` and `\` paths are reduced to the basename, and the extension is lowercased without the leading dot. Hidden files such as `.gitignore` and names ending in a dot such as `readme.` produce no extension.
- **MIME type**: parameters are stripped and the value is lowercased, so `Text/CSV; charset=utf-8` becomes `text/csv`.
- **Size**: if a byte stream is available and a size rule needs the size, FileGuard measures the actual byte count even when a declared size was supplied. Measurement stops once the counted size exceeds the configured maximum.
- **Detected MIME type**: when bytes are available, FileGuard inspects a short header and fills `detectedMimeType` for PNG, JPEG, GIF, WebP, PDF, ZIP, and Office Open XML files.

### `ValidationPolicy`

An immutable description of what is acceptable and how strict validation should be.

**Constraints**

- `allowedExtensions`: normalized to lowercase, leading dots removed.
- `allowedMimeTypes`: normalized to lowercase, with wildcard support (`image/*`, `*/*`).
- `minSizeBytes` / `maxSizeBytes`: negative values, or a minimum greater than the maximum, throw an `ArgumentError`.

**Execution controls**

| Option | Default | Effect |
| --- | --- | --- |
| `stopOnFirstFailure` | `false` | `true` stops at the first `failed` or `error` finding; `false` collects all findings. |
| `failOnUnsupported` | `true` | `true` makes any `unsupported` finding invalidate the report. |
| `failOnWarning` | `false` | `true` makes `warning` findings invalidate the report. |
| `measureSizeFromStream` | `true` | Measures size from the byte stream and rejects a declared size that does not match. |

### Built-in rules

| Rule | What it checks | Error codes |
| --- | --- | --- |
| `FileSizeRule` | Size against per-rule overrides or the policy's min / max bytes. | `FILE_SIZE_BELOW_MINIMUM`, `FILE_SIZE_EXCEEDED` |
| `ExtensionRule` | Extension against `allowedExtensions`, rejects dangerous inner extensions such as `.exe.pdf`, and rejects unexpected multiple extensions. Known compounds such as `.tar.gz` are allowed. | `EXTENSION_NOT_ALLOWED` |
| `MimeTypeRule` | Detected MIME type if available, otherwise the declared one, against exact or wildcard patterns. | `MIME_TYPE_NOT_ALLOWED` |
| `SignatureRule` | Leading bytes against known signatures for PNG, JPEG, GIF, WebP, PDF, ZIP, Office Open XML, and Windows PE executables. Formats with no known signature, such as CSV, pass unless the bytes match a different known format. | `SIGNATURE_MISMATCH` |
| `CustomRule` | Anything you define, sync or async. | Your own codes |

When the data a rule needs is missing (no size, no file name, no MIME type), the rule reports `ValidationStatus.unsupported` with `METADATA_UNAVAILABLE` rather than passing.

### `ValidationReport`

Every call to `FileGuard.validate` returns an immutable report containing:

- `isValid` and the overall `status`
- `elapsed` time and the normalized `metadata`
- all `findings`, plus filtered views: `failures`, `warnings`, `unsupportedFindings`, `passedFindings`
- for each finding, a stable error `code`, a `message`, and a `parameters` map, for example `{'actualBytes': 6291456, 'maxBytes': 5242880}`

The overall status follows this precedence: `error` > `failed` > `unsupported` (when `failOnUnsupported` is set, or when every finding is unsupported) > `warning` > `passed`.

Other codes you may encounter: `FILE_SIZE_MISMATCH` (declared size differs from the measured stream size), `FILE_READ_FAILED` (the input could not be read while measuring metadata), and `RULE_EXECUTION_ERROR` (a rule threw unexpectedly).

## Localization-Friendly Errors

Match on the stable error code and format the message yourself, using `parameters` for the values:

```dart
final report = await FileGuard.validate(input: fileInput, policy: policy);

for (final finding in report.failures) {
  switch (finding.code) {
    case 'FILE_SIZE_EXCEEDED':
      final maxBytes = finding.parameters['maxBytes'];
      // Show a translated message such as "File must be under $maxBytes bytes".
      break;
    case 'EXTENSION_NOT_ALLOWED':
      // Show a translated message.
      break;
  }
}
```

## Validating Large Files with Streams

`FileInput.fromStream` takes a factory that returns a fresh byte stream each time, so multiple rules can read the file independently. Size is counted chunk by chunk, so even very large files are never fully buffered in memory.

```dart
final input = FileInput.fromStream(
  ([start, end]) => openMyByteStream(start, end), // Stream<List<int>>
  name: 'video.mp4',
  declaredMimeType: 'video/mp4',
);

final report = await FileGuard.validate(
  input: input,
  policy: ValidationPolicy(
    allowedExtensions: {'mp4'},
    maxSizeBytes: 500 * 1024 * 1024,
  ),
);
```

## Custom Rules

Use `CustomRule.predicate` for a simple yes/no check:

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

`CustomRule.predicate` accepts these parameters (the predicate may be sync or async):

| Parameter | Required | Description |
| --- | --- | --- |
| `id` | Yes | Unique rule id, reported in each finding as `ruleId`. |
| `predicate` | Yes | Receives the `ExecutionContext` and returns `bool` (or `Future<bool>`). |
| `failureMessage` | Yes | Message used when the predicate returns `false`. |
| `errorCode` | No | Code for the failed finding. Defaults to `FileGuardErrorCode.customRuleFailed`. |
| `successMessage` | No | Message used on success. Defaults to `'Custom validation passed.'`. |
| `requiresSize` | No | Set to `true` if the rule needs `metadata.sizeBytes`, so FileGuard measures it from the stream when unknown. Defaults to `false`. |

Use the full `CustomRule(...)` constructor when you need complete control over the finding, for example to return an `unsupported` or `warning` result or to attach `parameters`. The `validator` receives the `ExecutionContext` and returns a `ValidationFinding` (or a `Future` of one):

```dart
final rule = CustomRule(
  id: 'min_name_length',
  validator: (ctx) {
    final name = ctx.metadata.name;
    if (name != null && name.length >= 3) {
      return ValidationFinding.passed(
        ruleId: 'min_name_length',
        message: 'File name length is valid.',
      );
    }
    return ValidationFinding.failed(
      ruleId: 'min_name_length',
      code: 'FILENAME_TOO_SHORT',
      message: 'File name must be at least 3 characters.',
    );
  },
);
```

Each rule receives an `ExecutionContext` with the `input`, the normalized `metadata`, the `policy`, and a mutable `sharedState` map for passing data between rules.

## Rule Registry

`RuleRegistry` stores rules by id, which is useful when you want to assemble policies from configuration. `RuleRegistry.withDefaults()` pre-registers the built-in rules, and `resolveAll` turns a list of ids into rule instances.

## Platform & Security Limitations

- **Not an antivirus or malware scanner**: FileGuard validates policy constraints and metadata. It does not scan for malware or guarantee that a file is harmless or structurally valid.
- **Declared metadata is untrusted**: file names, extensions, declared MIME types, and declared sizes are client-supplied signals that can be missing, inaccurate, or spoofed. When bytes are available, FileGuard measures size and checks a small set of file signatures.
- **Signature checks are limited**: `SignatureRule` recognizes PNG, JPEG, GIF, WebP, PDF, ZIP, Office Open XML, and Windows PE headers. A matching signature does not prove that a file is complete or harmless.
- **Metadata-only inputs cannot prove content**: `FileInput.metadataOnly` has no bytes, so signature checks report `unsupported`.
- **Server validation remains authoritative**: always repeat critical size, type, authorization, and content checks on the backend before storing or processing uploaded files.
- **Unsupported checks are explicit**: when an input cannot provide required metadata (for example a missing `declaredMimeType` or `sizeBytes` on a `FileInput.metadataOnly`), rules emit `ValidationStatus.unsupported` (`METADATA_UNAVAILABLE`) rather than silently passing.

## License

See the `LICENSE` file for details.