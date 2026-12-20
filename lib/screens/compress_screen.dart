import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:open_filex/open_filex.dart';
import 'package:uuid/uuid.dart';

import '../models/pdf_item.dart';
import '../models/processing_options.dart';
import '../services/pdf_service.dart';
import '../services/settings_service.dart';
import '../stylekit.dart';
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
  ProcessedResult? _lastResult;

  final Uuid _uuid = const Uuid();

  @override
  void initState() {
    super.initState();
    _loadSavedOptions();
  }

  Future<void> _loadSavedOptions() async {
    final opts = await SettingsService().loadProcessingOptions();
    if (mounted) {
      setState(() {
        _options = opts.copyWith(outputFileName: '');
      });
    }
  }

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
      _lastResult = null;
    });

    double currentProgress = 0.1;
    String currentStatus = 'Analyzing PDF document...';
    void Function(void Function())? updateDialogState;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return StatefulBuilder(
          builder: (context, setDialogState) {
            updateDialogState = setDialogState;
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              contentPadding: const EdgeInsets.all(24),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: StyleKit.iconCircleDecoration,
                    child: const Center(
                      child: FaIcon(FontAwesomeIcons.fileZipper, color: StyleKit.primaryRed, size: 22),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Compressing PDF...',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 16),
                  LinearProgressIndicator(
                    value: currentProgress > 0 ? currentProgress : null,
                    color: StyleKit.primaryRed,
                    backgroundColor: StyleKit.primaryRedLight,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    currentStatus,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    try {
      final result = await widget.pdfService.compressPdf(
        inputPath: _selectedFile!.filePath,
        options: _options,
        onProgress: (progress, status) {
          currentProgress = progress;
          currentStatus = status;
          updateDialogState?.call(() {});
        },
      );

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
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
            backgroundColor: StyleKit.primaryRed,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        setState(() {
          _isProcessing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to compress PDF: $e'),
            backgroundColor: Colors.black,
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
          // Header Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: StyleKit.iconCircleDecoration,
                    child: const Center(
                      child: FaIcon(
                        FontAwesomeIcons.fileZipper,
                        size: 22,
                        color: StyleKit.primaryRed,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Compress PDF File',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Reduce PDF file size for easy sharing. Convert to black & white for extra savings.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // File Pick Section
          if (_selectedFile == null)
            InkWell(
              onTap: _pickFile,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                height: 160,
                decoration: StyleKit.dropzoneDecoration(),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: StyleKit.iconCircleDecoration,
                        child: const Center(
                          child: FaIcon(FontAwesomeIcons.folderOpen, size: 22, color: StyleKit.primaryRed),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Select PDF to compress',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: StyleKit.primaryRed,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap to pick a PDF document',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF666666),
                        ),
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
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
                TextButton.icon(
                  onPressed: _pickFile,
                  icon: const FaIcon(FontAwesomeIcons.arrowRotateRight, size: 14, color: StyleKit.primaryRed),
                  label: const Text('Change File', style: TextStyle(color: StyleKit.primaryRed, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            PdfTile(
              pdfItem: _selectedFile!,
              index: 0,
            ),

            const SizedBox(height: 20),

            // Options Card
            OptionsCard(
              options: _options,
              onOptionsChanged: (newOpts) => setState(() => _options = newOpts),
            ),
          ],

          const SizedBox(height: 20),

          // Compression size comparison summary
          if (_lastResult != null && _lastResult!.outputFiles.isNotEmpty) ...[
            Card(
              color: StyleKit.primaryRedLight,
              shape: StyleKit.activeCardShape,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const FaIcon(FontAwesomeIcons.circleCheck, color: StyleKit.primaryRed, size: 20),
                        const SizedBox(width: 10),
                        Text(
                          'Compression Complete!',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: StyleKit.primaryRed,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            const Text(
                              'Original',
                              style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF555555)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _lastResult!.formattedOriginalSize,
                              style: theme.textTheme.titleMedium?.copyWith(
                                decoration: TextDecoration.lineThrough,
                                color: const Color(0xFF333333),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const FaIcon(FontAwesomeIcons.arrowRight, color: StyleKit.primaryRed, size: 18),
                        Column(
                          children: [
                            const Text(
                              'Compressed',
                              style: TextStyle(fontWeight: FontWeight.bold, color: StyleKit.primaryRed),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _lastResult!.formattedProcessedSize,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: StyleKit.primaryRed,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (_lastResult!.sizeReductionPercentage > 0) ...[
                      const SizedBox(height: 16),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: StyleKit.primaryRed,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Saved ${_lastResult!.sizeReductionPercentage.toStringAsFixed(1)}% of file size!',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => OpenFilex.open(_lastResult!.outputFiles.first.filePath),
                        icon: const FaIcon(FontAwesomeIcons.upRightFromSquare, size: 14),
                        label: const Text('Open Compressed PDF'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Compress Action Button
          FilledButton(
            onPressed: (_selectedFile != null && !_isProcessing) ? _processCompress : null,
            child: Text(_isProcessing ? 'Compressing...' : 'Compress PDF'),
          ),
        ],
      ),
    );
  }
}
