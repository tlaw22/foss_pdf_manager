import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart' as pdf_lib;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfx/pdfx.dart' as pdfx;
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;
import 'package:uuid/uuid.dart';

import '../models/pdf_item.dart';
import '../models/processing_options.dart';

typedef ProgressCallback = void Function(double progress, String status);

class PdfService {
  final Uuid _uuid = const Uuid();

  /// Gets total page count of a PDF file.
  Future<int> getPageCount(String filePath) async {
    try {
      final file = File(filePath);
      final bytes = await file.readAsBytes();
      final sfDoc = sf.PdfDocument(inputBytes: bytes);
      final count = sfDoc.pages.count;
      sfDoc.dispose();
      return count;
    } catch (e) {
      // Fallback with pdfx
      final pdfxDoc = await pdfx.PdfDocument.openFile(filePath);
      final count = pdfxDoc.pagesCount;
      await pdfxDoc.close();
      return count;
    }
  }

  /// Get output directory for saved PDFs (works cross-platform on Windows and Android).
  Future<Directory> getOutputDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final pdfDir = Directory(p.join(appDir.path, 'PDF_Manager_Files'));
    if (!await pdfDir.exists()) {
      await pdfDir.create(recursive: true);
    }
    return pdfDir;
  }

  /// Merges multiple PDF files into one output PDF.
  Future<ProcessedResult> mergePdfs({
    required List<String> inputPaths,
    required ProcessingOptions options,
    ProgressCallback? onProgress,
  }) async {
    if (inputPaths.isEmpty) {
      throw Exception('No input PDF files provided for merge.');
    }

    onProgress?.call(0.05, 'Preparing files...');
    int totalInputSize = 0;
    for (final path in inputPaths) {
      final f = File(path);
      if (await f.exists()) {
        totalInputSize += await f.length();
      }
    }

    final outputDir = await getOutputDirectory();
    final fileName = _ensurePdfExtension(
      options.outputFileName.trim().isEmpty
          ? 'merged_${DateTime.now().millisecondsSinceEpoch}.pdf'
          : options.outputFileName,
    );
    final outputPath = p.join(outputDir.path, fileName);

    final needsRasterization = options.colorMode == ColorOutputMode.grayscale ||
        options.compressionLevel == PdfCompressionLevel.medium ||
        options.compressionLevel == PdfCompressionLevel.high;

    List<int> resultBytes;

    if (!needsRasterization) {
      onProgress?.call(0.20, 'Merging vector pages...');
      final outputDoc = sf.PdfDocument();
      if (options.compressionLevel == PdfCompressionLevel.low) {
        outputDoc.compressionLevel = sf.PdfCompressionLevel.best;
      }

      int processedCount = 0;
      for (int i = 0; i < inputPaths.length; i++) {
        final path = inputPaths[i];
        final bytes = await File(path).readAsBytes();
        final inputDoc = sf.PdfDocument(inputBytes: bytes);

        for (int pIndex = 0; pIndex < inputDoc.pages.count; pIndex++) {
          final page = inputDoc.pages[pIndex];
          outputDoc.pages.add().graphics.drawPdfTemplate(
                page.createTemplate(),
                const ui.Offset(0, 0),
              );
        }
        inputDoc.dispose();
        processedCount++;
        onProgress?.call(
          0.20 + (processedCount / inputPaths.length) * 0.70,
          'Merged file $processedCount of ${inputPaths.length}...',
        );
      }

      resultBytes = await outputDoc.save();
      outputDoc.dispose();
    } else {
      resultBytes = await _rasterProcessPdfPages(
        sourceFilesWithRanges: inputPaths.map((path) => _SourceWithAllPages(path)).toList(),
        options: options,
        onProgress: onProgress,
      );
    }

    final outputFile = File(outputPath);
    await outputFile.writeAsBytes(resultBytes);

    onProgress?.call(1.0, 'Merge completed!');

    final pageCount = await getPageCount(outputPath);
    final pdfItem = PdfItem(
      id: _uuid.v4(),
      filePath: outputPath,
      fileName: fileName,
      fileSizeBytes: resultBytes.length,
      pageCount: pageCount,
    );

    return ProcessedResult(
      outputFiles: [pdfItem],
      totalOriginalSizeBytes: totalInputSize,
      totalProcessedSizeBytes: resultBytes.length,
      message: 'Successfully merged ${inputPaths.length} PDF files into $fileName',
    );
  }

  /// Splits a PDF file according to ranges or into individual pages.
  Future<ProcessedResult> splitPdf({
    required String inputPath,
    required List<List<int>> pageGroups,
    required ProcessingOptions options,
    ProgressCallback? onProgress,
  }) async {
    final inputFile = File(inputPath);
    if (!await inputFile.exists()) {
      throw Exception('Input file does not exist: $inputPath');
    }

    final originalSize = await inputFile.length();
    final outputDir = await getOutputDirectory();
    final baseName = p.basenameWithoutExtension(inputPath);

    final needsRasterization = options.colorMode == ColorOutputMode.grayscale ||
        options.compressionLevel == PdfCompressionLevel.medium ||
        options.compressionLevel == PdfCompressionLevel.high;

    List<PdfItem> outputItems = [];
    int totalOutputBytes = 0;

    for (int i = 0; i < pageGroups.length; i++) {
      final pages = pageGroups[i];
      if (pages.isEmpty) continue;

      final progressBase = i / pageGroups.length;
      onProgress?.call(progressBase, 'Processing split document ${i + 1} of ${pageGroups.length}...');

      String fileName;
      if (pageGroups.length == 1) {
        fileName = _ensurePdfExtension(
          options.outputFileName.trim().isEmpty ? '${baseName}_split.pdf' : options.outputFileName,
        );
      } else {
        fileName = '${baseName}_page_${pages.first}-${pages.last}.pdf';
      }

      final outputPath = p.join(outputDir.path, fileName);
      List<int> resultBytes;

      if (!needsRasterization) {
        final inputBytes = await inputFile.readAsBytes();
        final inputDoc = sf.PdfDocument(inputBytes: inputBytes);
        final outputDoc = sf.PdfDocument();
        if (options.compressionLevel == PdfCompressionLevel.low) {
          outputDoc.compressionLevel = sf.PdfCompressionLevel.best;
        }

        for (final pNum in pages) {
          if (pNum >= 1 && pNum <= inputDoc.pages.count) {
            final page = inputDoc.pages[pNum - 1];
            outputDoc.pages.add().graphics.drawPdfTemplate(
                  page.createTemplate(),
                  const ui.Offset(0, 0),
                );
          }
        }
        inputDoc.dispose();
        resultBytes = await outputDoc.save();
        outputDoc.dispose();
      } else {
        resultBytes = await _rasterProcessPdfPages(
          sourceFilesWithRanges: [_SourceWithPageList(inputPath, pages)],
          options: options,
          onProgress: (p, s) {
            onProgress?.call(
              progressBase + (p * (1.0 / pageGroups.length)),
              'Doc ${i + 1}/${pageGroups.length}: $s',
            );
          },
        );
      }

      final outputFile = File(outputPath);
      await outputFile.writeAsBytes(resultBytes);
      totalOutputBytes += resultBytes.length;

      final count = pages.length;
      outputItems.add(
        PdfItem(
          id: _uuid.v4(),
          filePath: outputPath,
          fileName: fileName,
          fileSizeBytes: resultBytes.length,
          pageCount: count,
        ),
      );
    }

    onProgress?.call(1.0, 'Split completed!');

    return ProcessedResult(
      outputFiles: outputItems,
      totalOriginalSizeBytes: originalSize,
      totalProcessedSizeBytes: totalOutputBytes,
      message: 'Created ${outputItems.length} split PDF file(s)',
    );
  }

  /// Compresses a PDF file and optional color/grayscale conversion.
  Future<ProcessedResult> compressPdf({
    required String inputPath,
    required ProcessingOptions options,
    ProgressCallback? onProgress,
  }) async {
    final inputFile = File(inputPath);
    if (!await inputFile.exists()) {
      throw Exception('Input file does not exist: $inputPath');
    }

    final originalSize = await inputFile.length();
    final outputDir = await getOutputDirectory();
    final baseName = p.basenameWithoutExtension(inputPath);
    final fileName = _ensurePdfExtension(
      options.outputFileName.trim().isEmpty ? '${baseName}_compressed.pdf' : options.outputFileName,
    );
    final outputPath = p.join(outputDir.path, fileName);

    onProgress?.call(0.1, 'Analyzing PDF document...');

    List<int> resultBytes;

    if (options.compressionLevel == PdfCompressionLevel.none && options.colorMode == ColorOutputMode.color) {
      final bytes = await inputFile.readAsBytes();
      resultBytes = bytes;
    } else if (options.compressionLevel == PdfCompressionLevel.low && options.colorMode == ColorOutputMode.color) {
      final bytes = await inputFile.readAsBytes();
      final inputDoc = sf.PdfDocument(inputBytes: bytes);
      inputDoc.compressionLevel = sf.PdfCompressionLevel.best;
      resultBytes = await inputDoc.save();
      inputDoc.dispose();
    } else {
      resultBytes = await _rasterProcessPdfPages(
        sourceFilesWithRanges: [_SourceWithAllPages(inputPath)],
        options: options,
        onProgress: onProgress,
      );
    }

    final outputFile = File(outputPath);
    await outputFile.writeAsBytes(resultBytes);

    onProgress?.call(1.0, 'Compression completed!');

    final pageCount = await getPageCount(outputPath);
    final pdfItem = PdfItem(
      id: _uuid.v4(),
      filePath: outputPath,
      fileName: fileName,
      fileSizeBytes: resultBytes.length,
      pageCount: pageCount,
    );

    return ProcessedResult(
      outputFiles: [pdfItem],
      totalOriginalSizeBytes: originalSize,
      totalProcessedSizeBytes: resultBytes.length,
      message: 'Compression finished (${_calculateSavings(originalSize, resultBytes.length)})',
    );
  }

  /// Raster rendering & re-encoding helper for Grayscale and Compression options.
  Future<List<int>> _rasterProcessPdfPages({
    required List<_SourceSpec> sourceFilesWithRanges,
    required ProcessingOptions options,
    ProgressCallback? onProgress,
  }) async {
    final newPdfDoc = pw.Document();
    final isGrayscale = options.colorMode == ColorOutputMode.grayscale;
    final scale = options.compressionLevel.scaleFactor;
    final jpegQuality = options.compressionLevel.jpegQuality;

    int totalPages = 0;
    for (final source in sourceFilesWithRanges) {
      final docCount = await source.getPageCount(this);
      totalPages += docCount;
    }

    if (totalPages == 0) {
      return await newPdfDoc.save();
    }

    int processedPages = 0;

    for (final source in sourceFilesWithRanges) {
      final pdfxDoc = await pdfx.PdfDocument.openFile(source.filePath);
      final pageNumbers = await source.getPagesToProcess(pdfxDoc.pagesCount);

      for (final pNum in pageNumbers) {
        if (pNum < 1 || pNum > pdfxDoc.pagesCount) continue;

        processedPages++;
        onProgress?.call(
          0.10 + (processedPages / totalPages) * 0.85,
          'Processing page $processedPages of $totalPages${isGrayscale ? " (Black & White)" : ""}...',
        );

        final page = await pdfxDoc.getPage(pNum);

        final renderWidth = page.width * scale;
        final renderHeight = page.height * scale;

        final pageImage = await page.render(
          width: renderWidth,
          height: renderHeight,
          format: pdfx.PdfPageImageFormat.jpeg,
        );

        final pageW = page.width;
        final pageH = page.height;
        await page.close();

        if (pageImage != null) {
          final decodedImage = img.decodeImage(pageImage.bytes);
          if (decodedImage != null) {
            img.Image finalImg = decodedImage;
            if (isGrayscale) {
              finalImg = img.grayscale(decodedImage);
            }

            final encodedJpeg = img.encodeJpg(finalImg, quality: jpegQuality);
            final pdfImage = pw.MemoryImage(Uint8List.fromList(encodedJpeg));

            newPdfDoc.addPage(
              pw.Page(
                pageFormat: pdf_lib.PdfPageFormat(pageW, pageH),
                margin: pw.EdgeInsets.zero,
                build: (pw.Context context) {
                  return pw.FullPage(
                    ignoreMargins: true,
                    child: pw.Image(pdfImage, fit: pw.BoxFit.fill),
                  );
                },
              ),
            );
          }
        }
      }
      await pdfxDoc.close();
    }

    onProgress?.call(0.98, 'Finalizing output PDF...');
    return await newPdfDoc.save();
  }

  String _ensurePdfExtension(String fileName) {
    if (!fileName.toLowerCase().endsWith('.pdf')) {
      return '$fileName.pdf';
    }
    return fileName;
  }

  String _calculateSavings(int orig, int processed) {
    if (orig <= 0) return '0%';
    final diff = orig - processed;
    if (diff <= 0) {
      return 'File size unchanged';
    }
    final pct = (diff / orig * 100).toStringAsFixed(1);
    return '$pct% size reduction';
  }
}

abstract class _SourceSpec {
  String get filePath;
  Future<int> getPageCount(PdfService service);
  Future<List<int>> getPagesToProcess(int maxPages);
}

class _SourceWithAllPages implements _SourceSpec {
  @override
  final String filePath;
  _SourceWithAllPages(this.filePath);

  @override
  Future<int> getPageCount(PdfService service) async {
    return await service.getPageCount(filePath);
  }

  @override
  Future<List<int>> getPagesToProcess(int maxPages) async {
    return List<int>.generate(maxPages, (i) => i + 1);
  }
}

class _SourceWithPageList implements _SourceSpec {
  @override
  final String filePath;
  final List<int> pages;
  _SourceWithPageList(this.filePath, this.pages);

  @override
  Future<int> getPageCount(PdfService service) async => pages.length;

  @override
  Future<List<int>> getPagesToProcess(int maxPages) async => pages;
}
