import 'dart:io';

/// Represents a PDF file item with its metadata (path, name, size, page count, and creation date).
class PdfItem {
  final String id;
  final String filePath;
  final String fileName;
  final int fileSizeBytes;
  final int? pageCount;
  final DateTime dateAdded;

  PdfItem({
    required this.id,
    required this.filePath,
    required this.fileName,
    required this.fileSizeBytes,
    this.pageCount,
    DateTime? dateAdded,
  }) : dateAdded = dateAdded ?? DateTime.now();

  /// Formats byte size into readable string (B, KB, MB)
  String get formattedSize {
    if (fileSizeBytes < 1024) {
      return '$fileSizeBytes B';
    } else if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
  }

  /// File instance reference
  File get file => File(filePath);

  /// Checks if file currently exists on disk
  bool get exists => File(filePath).existsSync();

  Map<String, dynamic> toJson() => {
        'id': id,
        'filePath': filePath,
        'fileName': fileName,
        'fileSizeBytes': fileSizeBytes,
        'pageCount': pageCount,
        'dateAdded': dateAdded.toIso8601String(),
      };

  factory PdfItem.fromJson(Map<String, dynamic> json) => PdfItem(
        id: json['id'] as String,
        filePath: json['filePath'] as String,
        fileName: json['fileName'] as String,
        fileSizeBytes: json['fileSizeBytes'] as int,
        pageCount: json['pageCount'] as int?,
        dateAdded: DateTime.parse(json['dateAdded'] as String),
      );
}

/// Represents the output result of a PDF operation (merge, split, compress, or scan)
class ProcessedResult {
  final List<PdfItem> outputFiles;
  final int totalOriginalSizeBytes;
  final int totalProcessedSizeBytes;
  final String message;

  ProcessedResult({
    required this.outputFiles,
    required this.totalOriginalSizeBytes,
    required this.totalProcessedSizeBytes,
    required this.message,
  });

  /// Calculates percentage size saved
  double get sizeReductionPercentage {
    if (totalOriginalSizeBytes <= 0) return 0.0;
    final diff = totalOriginalSizeBytes - totalProcessedSizeBytes;
    return (diff / totalOriginalSizeBytes) * 100;
  }

  String get formattedOriginalSize => _formatSize(totalOriginalSizeBytes);
  String get formattedProcessedSize => _formatSize(totalProcessedSizeBytes);

  static String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}
