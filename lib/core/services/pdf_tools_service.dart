import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'export_temp_files.dart';
import 'pdf_encryption/pdf_password.dart';
import 'pdf_encryption/standard_security_handler.dart';
import 'pdf_renderer_channel.dart';

/// Compression quality presets.
enum CompressionQuality {
  low(jpegQuality: 30, label: 'Low (smallest file)'),
  medium(jpegQuality: 60, label: 'Medium'),
  high(jpegQuality: 85, label: 'High (best quality)');

  final int jpegQuality;
  final String label;

  const CompressionQuality({required this.jpegQuality, required this.label});
}

/// Pixels per point in the rendered pages: 1.5 is 108 DPI.
const _renderScale = 1.5;

/// Estimates compressed file size in bytes.
int estimateCompressedSize({
  required int originalBytes,
  required CompressionQuality quality,
}) {
  return (originalBytes * quality.jpegQuality / 100).round();
}

/// Compresses a PDF by re-rendering pages as JPEG at the given quality.
/// Returns the path to the new compressed PDF.
///
/// Throws [FormatException], and writes nothing, if there are no pages or one
/// cannot be read.
Future<String> compressPdf({
  required String inputPath,
  required CompressionQuality quality,
}) async {
  final pageImages =
      await PdfRendererChannel.renderPages(inputPath, scale: _renderScale);
  final pdfBytes = await Isolate.run(() => _buildPdf(
        pageImages: pageImages,
        jpegQuality: quality.jpegQuality,
      ));

  return _writePdf('compressed', pdfBytes);
}

/// Writes [bytes] to a new file in the temp directory and returns its path.
/// Leaves no file behind if writing fails.
Future<String> _writePdf(String prefix, Uint8List bytes) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/${prefix}_${uniqueFileToken()}.pdf');
  try {
    await file.writeAsBytes(bytes, flush: true);
  } on FileSystemException {
    deleteTempExport(file.path);
    rethrow;
  }
  return file.path;
}

/// Writes a copy of a PDF that needs [password] to open, encrypted with
/// AES-256. Returns the path to the new PDF.
///
/// The pages are re-rendered as JPEG images, as in [compressPdf], because the
/// pdf package cannot rewrite an existing file. The copy therefore loses
/// selectable and searchable text, links, form fields, bookmarks and metadata,
/// and its pages have a fixed resolution. Any screen offering this must say so.
///
/// Throws [PdfPasswordException] if the password is empty or has characters
/// that PDF viewers treat differently.
Future<String> protectPdf({
  required String inputPath,
  required String password,
}) async {
  final passwordBytes = preparePdfPassword(password);
  try {
    final pageImages =
        await PdfRendererChannel.renderPages(inputPath, scale: _renderScale);
    final pdfBytes = await Isolate.run(() => _buildPdf(
          pageImages: pageImages,
          jpegQuality: CompressionQuality.high.jpegQuality,
          password: passwordBytes,
        ));

    return await _writePdf('protected', pdfBytes);
  } finally {
    passwordBytes.fillRange(0, passwordBytes.length, 0);
  }
}

/// Whether [bytes] end with the chunk that closes every PNG file.
bool _isWholePng(Uint8List bytes) {
  const end = [0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82];
  final start = bytes.length - end.length;
  if (start < 0) return false;
  for (var i = 0; i < end.length; i++) {
    if (bytes[start + i] != end[i]) return false;
  }
  return true;
}

/// A PDF page of the original size, filled with the image that
/// [PdfRendererChannel.renderPages] made of it at [renderScale].
///
/// Throws [FormatException] if the image cannot be read.
pw.Page pdfPageFromImage(
  Uint8List pngBytes, {
  required double renderScale,
  required int jpegQuality,
}) {
  // On some cut-off files the decoder throws a RangeError, which the screens
  // do not catch, so those never reach it.
  final decoded = _isWholePng(pngBytes) ? img.decodePng(pngBytes) : null;
  if (decoded == null) {
    throw const FormatException('A page could not be read');
  }

  final jpeg = Uint8List.fromList(img.encodeJpg(decoded, quality: jpegQuality));
  final image = pw.MemoryImage(jpeg);

  return pw.Page(
    // The renderer gives a page of w whole points floor(w * scale) pixels,
    // after applying its rotation. Rounding up gives back exactly w.
    pageFormat: PdfPageFormat(
      (decoded.width / renderScale).ceilToDouble(),
      (decoded.height / renderScale).ceilToDouble(),
    ),
    margin: pw.EdgeInsets.zero,
    build: (context) => pw.Center(child: pw.Image(image, fit: pw.BoxFit.fill)),
  );
}

/// Builds a PDF from page images, encrypted if [password] is given.
Future<Uint8List> _buildPdf({
  required List<Uint8List> pageImages,
  required int jpegQuality,
  Uint8List? password,
}) async {
  final doc = pw.Document();
  if (pageImages.isEmpty) {
    throw const FormatException('The PDF has no pages');
  }

  for (final pngBytes in pageImages) {
    doc.addPage(pdfPageFromImage(
      pngBytes,
      renderScale: _renderScale,
      jpegQuality: jpegQuality,
    ));
  }

  if (password == null) return doc.save();

  final encryption =
      StandardSecurityHandler(doc.document, userPassword: password);
  // This isolate has its own copy of the password.
  password.fillRange(0, password.length, 0);
  try {
    return await doc.save();
  } finally {
    encryption.dispose();
  }
}
