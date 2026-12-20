/// Color output choices for PDF operations
enum ColorOutputMode {
  color,
  grayscale,
}

/// Compression preset levels
enum PdfCompressionLevel {
  none,
  low,
  medium,
  high,
}

extension ColorOutputModeExtension on ColorOutputMode {
  String get label {
    switch (this) {
      case ColorOutputMode.color:
        return 'Full Color';
      case ColorOutputMode.grayscale:
        return 'Black & White (Grayscale)';
    }
  }

  String get description {
    switch (this) {
      case ColorOutputMode.color:
        return 'Preserves original document colors and vector quality';
      case ColorOutputMode.grayscale:
        return 'Converts pages into clear black & white / grayscale images';
    }
  }
}

extension PdfCompressionLevelExtension on PdfCompressionLevel {
  String get label {
    switch (this) {
      case PdfCompressionLevel.none:
        return 'Original / Uncompressed';
      case PdfCompressionLevel.low:
        return 'Low (Best Quality)';
      case PdfCompressionLevel.medium:
        return 'Medium (Balanced)';
      case PdfCompressionLevel.high:
        return 'High (Smallest File Size)';
    }
  }

  String get description {
    switch (this) {
      case PdfCompressionLevel.none:
        return 'Preserve exact vector text and fonts without re-encoding';
      case PdfCompressionLevel.low:
        return 'Slight optimization of PDF object streams';
      case PdfCompressionLevel.medium:
        return 'Moderate compression (~150 DPI, 70% quality)';
      case PdfCompressionLevel.high:
        return 'Maximum compression (~100 DPI, 50% quality)';
    }
  }

  double get scaleFactor {
    switch (this) {
      case PdfCompressionLevel.none:
        return 2.0;
      case PdfCompressionLevel.low:
        return 1.8;
      case PdfCompressionLevel.medium:
        return 1.4;
      case PdfCompressionLevel.high:
        return 1.0;
    }
  }

  int get jpegQuality {
    switch (this) {
      case PdfCompressionLevel.none:
        return 95;
      case PdfCompressionLevel.low:
        return 85;
      case PdfCompressionLevel.medium:
        return 70;
      case PdfCompressionLevel.high:
        return 50;
    }
  }
}

/// Immutable configuration settings passed to PDF processing tasks
class ProcessingOptions {
  final ColorOutputMode colorMode;
  final PdfCompressionLevel compressionLevel;
  final String outputFileName;

  const ProcessingOptions({
    this.colorMode = ColorOutputMode.color,
    this.compressionLevel = PdfCompressionLevel.none,
    this.outputFileName = 'output.pdf',
  });

  ProcessingOptions copyWith({
    ColorOutputMode? colorMode,
    PdfCompressionLevel? compressionLevel,
    String? outputFileName,
  }) {
    return ProcessingOptions(
      colorMode: colorMode ?? this.colorMode,
      compressionLevel: compressionLevel ?? this.compressionLevel,
      outputFileName: outputFileName ?? this.outputFileName,
    );
  }
}
