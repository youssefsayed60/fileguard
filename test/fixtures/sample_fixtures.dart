import 'package:fileguard/fileguard.dart';

/// Small synthetic fixtures for testing FileGuard without real user files.
abstract final class SampleFixtures {
  static FileInput validPngAvatar() {
    return FileInput.fromBytes(
      // Minimal synthetic PNG-like header + padding (not a real image decoder test)
      <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 1, 2, 3],
      name: 'avatar.png',
      declaredMimeType: 'image/png',
    );
  }

  static FileInput oversizedPdf() {
    return FileInput.fromBytes(
      List<int>.filled(2048, 0x20),
      name: 'lecture_notes.pdf',
      declaredMimeType: 'application/pdf',
    );
  }

  static FileInput misleadingExecutable() {
    return FileInput.fromBytes(
      <int>[0x4D, 0x5A, 0x90, 0x00],
      name: 'invoice.pdf.exe',
      declaredMimeType: 'application/x-msdownload',
    );
  }
}
