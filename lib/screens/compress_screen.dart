import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:uuid/uuid.dart';

import '../models/pdf_item.dart';
import '../models/processing_options.dart';
import '../services/pdf_service.dart';
import '../widgets/options_card.dart';
import '../widgets/pdf_tile.dart';

class CompressScreen extends StatefulWidget {
  final PdfService pdfService;
  final ValueChanged<PdfItem>? onFileGenerated;

  const CompressScreen({
    super.key,
    required this.pdfService,
    this.onFileGenerated,
  });

  @override
  State<CompressScreen> createState() => _CompressScreenState();
}

class _CompressScreenState extends State<CompressScreen> {
  PdfItem? _selectedFile;
  ProcessingOptions _options = const ProcessingOptions(
    compressionLevel: PdfCompressionLevel.medium,
    outputFileName: '',
  );

  bool _isProcessing = false;
  double _progress = 0.0;
  String _statusText = '';
  ProcessedResult? _lastResult;

  final Uuid _uuid = const Uuid();

  Future<void> _pickFile() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (file != null && file.path != null) {
        final path = file.path!;
        final pageCount = await widget.pdfService.getPageCount(path);

        setState(() {
          _selectedFile = PdfItem(
            id: _uuid.v4(),
            filePath: path,
            fileName: file.name,
            fileSizeBytes: file.lengthSync() ?? 0,
            pageCount: pageCount,
          );
          _lastResult = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking PDF: $e')),
        );
      }
    }
  }

  Future<void> _processCompress() async {
    if (_selectedFile == null) return;

    setState(() {
      _isProcessing = true;
      _progress = 0.0;
      _statusText = 'Starting PDF compression...';
      _lastResult = null;
    });

    try {
      final result = await widget.pdfService.compressPdf(
        inputPath: _selectedFile!.filePath,
        options: _options,
        onProgress: (progress, status) {
          if (mounted) {
            setState(() {
              _progress = progress;
              _statusText = status;
            });
          }
        },
      );

      if (mounted) {
        setState(() {
          _isProcessing = false;
          _lastResult = result;
        });

        if (result.outputFiles.isNotEmpty && widget.onFileGenerated != null) {
          widget.onFileGenerated!(result.outputFiles.first);
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to compress PDF: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header banner
          Card(
            color: theme.colorScheme.tertiaryContainer,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Icon(
                    Icons.compress_rounded,
                    size: 36,
                    color: theme.colorScheme.onTertiaryContainer,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Compress PDF File',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onTertiaryContainer,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Reduce PDF file size for easy sharing. Convert to black & white for extra savings.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onTertiaryContainer.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // File selection button/card
          if (_selectedFile == null)
            InkWell(
              onTap: _pickFile,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 160,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: theme.colorScheme.outline.withValues(alpha: 0.5),
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_zip_rounded, size: 48, color: theme.colorScheme.tertiary),
                      const SizedBox(height: 8),
                      Text(
                        'Select PDF to compress',
                        style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.tertiary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap to pick a PDF document',
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Selected PDF',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: _pickFile,
                  icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                  label: const Text('Change File'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            PdfTile(
              pdfItem: _selectedFile!,
              index: 0,
            ),

            const SizedBox(height: 16),

            // Options Card
            OptionsCard(
              options: _options,
              onOptionsChanged: (newOpts) => setState(() => _options = newOpts),
            ),
          ],

          const SizedBox(height: 16),

          // Processing progress indicator
          if (_isProcessing) ...[
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    LinearProgressIndicator(value: _progress > 0 ? _progress : null),
                    const SizedBox(height: 12),
                    Text(
                      _statusText,
                      style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Compression size comparison summary
          if (_lastResult != null && _lastResult!.outputFiles.isNotEmpty) ...[
            Card(
              color: Colors.green.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.green.shade300),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.check_circle_rounded, color: Colors.green),
                        const SizedBox(width: 8),
                        Text(
                          'Compression Complete!',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.green.shade900,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            Text(
                              'Original',
                              style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey.shade700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _lastResult!.formattedOriginalSize,
                              style: theme.textTheme.titleMedium?.copyWith(
                                decoration: TextDecoration.lineThrough,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ],
                        ),
                        const Icon(Icons.arrow_forward_rounded, color: Colors.green),
                        Column(
                          children: [
                            Text(
                              'Compressed',
                              style: theme.textTheme.bodySmall?.copyWith(color: Colors.green.shade800),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _lastResult!.formattedProcessedSize,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade900,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (_lastResult!.sizeReductionPercentage > 0) ...[
                      const SizedBox(height: 12),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.green.shade700,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Saved ${_lastResult!.sizeReductionPercentage.toStringAsFixed(1)}% of file size!',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Center(
                      child: ElevatedButton.icon(
                        onPressed: () => OpenFilex.open(_lastResult!.outputFiles.first.filePath),
                        icon: const Icon(Icons.open_in_new_rounded),
                        label: const Text('Open Compressed PDF'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade700,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Compress Action Button
          FilledButton.icon(
            onPressed: (_selectedFile != null && !_isProcessing) ? _processCompress : null,
            icon: const Icon(Icons.compress_rounded),
            label: Text(_isProcessing ? 'Compressing...' : 'Compress PDF'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }
}
