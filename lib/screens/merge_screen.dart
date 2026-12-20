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

class MergeScreen extends StatefulWidget {
  final PdfService pdfService;
  final ValueChanged<PdfItem>? onFileGenerated;

  const MergeScreen({
    super.key,
    required this.pdfService,
    this.onFileGenerated,
  });

  @override
  State<MergeScreen> createState() => _MergeScreenState();
}

class _MergeScreenState extends State<MergeScreen> {
  final List<PdfItem> _selectedFiles = [];
  ProcessingOptions _options = const ProcessingOptions(
    outputFileName: 'merged_document.pdf',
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
        _options = opts.copyWith(outputFileName: 'merged_document.pdf');
      });
    }
  }

  Future<void> _pickFiles() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (files.isNotEmpty) {
        for (final file in files) {
          if (file.path != null) {
            final pageCount = await widget.pdfService.getPageCount(file.path!);
            setState(() {
              _selectedFiles.add(
                PdfItem(
                  id: _uuid.v4(),
                  filePath: file.path!,
                  fileName: file.name,
                  fileSizeBytes: file.lengthSync() ?? 0,
                  pageCount: pageCount,
                ),
              );
            });
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking files: $e')),
        );
      }
    }
  }

  void _removeFile(int index) {
    setState(() {
      _selectedFiles.removeAt(index);
    });
  }

  void _clearAll() {
    setState(() {
      _selectedFiles.clear();
      _lastResult = null;
    });
  }

  Future<void> _processMerge() async {
    if (_selectedFiles.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least 2 PDF files to merge.')),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
      _lastResult = null;
    });

    double currentProgress = 0.05;
    String currentStatus = 'Preparing files...';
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
                      child: FaIcon(FontAwesomeIcons.objectGroup, color: StyleKit.primaryRed, size: 22),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Merging PDFs...',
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
      final inputPaths = _selectedFiles.map((e) => e.filePath).toList();
      final result = await widget.pdfService.mergePdfs(
        inputPaths: inputPaths,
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
            content: Text('Failed to merge PDFs: $e'),
            backgroundColor: Colors.black,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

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
                        FontAwesomeIcons.objectGroup,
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
                          'Merge PDFs',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Combine multiple PDF files into one document. Drag items to reorder.',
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

          // Section Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    'Selected Files',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: StyleKit.primaryRedLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_selectedFiles.length}',
                      style: const TextStyle(
                        color: StyleKit.primaryRed,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  if (_selectedFiles.isNotEmpty)
                    TextButton(
                      onPressed: _clearAll,
                      style: TextButton.styleFrom(foregroundColor: StyleKit.primaryRed),
                      child: const Text('Clear All', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ElevatedButton.icon(
                    onPressed: _isProcessing ? null : _pickFiles,
                    icon: const FaIcon(FontAwesomeIcons.plus, size: 14, color: StyleKit.primaryRed),
                    label: const Text('Add PDFs'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? const Color(0xFF2C2C2C) : StyleKit.softGrey,
                      foregroundColor: theme.colorScheme.onSurface,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 10),

          // File List or Empty Dropzone
          if (_selectedFiles.isEmpty)
            InkWell(
              onTap: _pickFiles,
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
                          child: FaIcon(FontAwesomeIcons.fileArrowUp, size: 22, color: StyleKit.primaryRed),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Tap to select PDF files',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: StyleKit.primaryRed,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Select 2 or more PDFs to combine',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF666666),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _selectedFiles.length,
              onReorderItem: (oldIndex, newIndex) {
                setState(() {
                  final item = _selectedFiles.removeAt(oldIndex);
                  _selectedFiles.insert(newIndex, item);
                });
              },
              itemBuilder: (context, index) {
                final file = _selectedFiles[index];
                return PdfTile(
                  key: ValueKey(file.id),
                  pdfItem: file,
                  index: index,
                  onDelete: () => _removeFile(index),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const FaIcon(FontAwesomeIcons.xmark, color: Color(0xFF888888), size: 16),
                        onPressed: () => _removeFile(index),
                      ),
                      const FaIcon(FontAwesomeIcons.gripLines, color: Color(0xFFAAAAAA), size: 14),
                    ],
                  ),
                );
              },
            ),

          const SizedBox(height: 20),

          // Options Card
          OptionsCard(
            options: _options,
            onOptionsChanged: (newOptions) {
              setState(() {
                _options = newOptions;
              });
            },
          ),

          const SizedBox(height: 20),

          // Last Result Success Card (Ensure dark readable text inside light red container)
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
                          'Merged PDF Ready!',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: StyleKit.primaryRed,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _lastResult!.outputFiles.first.fileName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1E1E1E), // Dark text on light red background
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Size: ${_lastResult!.formattedProcessedSize}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF424242), // Dark text on light red background
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          OpenFilex.open(_lastResult!.outputFiles.first.filePath);
                        },
                        icon: const FaIcon(FontAwesomeIcons.upRightFromSquare, size: 14),
                        label: const Text('Open Merged PDF'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Primary Pill Action Button
          FilledButton(
            onPressed: (_selectedFiles.length >= 2 && !_isProcessing) ? _processMerge : null,
            child: Text(
              _isProcessing ? 'Merging...' : 'Merge PDFs (${_selectedFiles.length} files)',
            ),
          ),
        ],
      ),
    );
  }
}
