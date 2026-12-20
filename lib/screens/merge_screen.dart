import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:uuid/uuid.dart';

import '../models/pdf_item.dart';
import '../models/processing_options.dart';
import '../services/pdf_service.dart';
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
  double _progress = 0.0;
  String _statusText = '';
  ProcessedResult? _lastResult;

  final Uuid _uuid = const Uuid();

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
      _progress = 0.0;
      _statusText = 'Starting merge...';
      _lastResult = null;
    });

    try {
      final inputPaths = _selectedFiles.map((e) => e.filePath).toList();
      final result = await widget.pdfService.mergePdfs(
        inputPaths: inputPaths,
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
            content: Text('Failed to merge PDFs: $e'),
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
          // Header card
          Card(
            color: theme.colorScheme.primaryContainer,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Icon(
                    Icons.merge_type_rounded,
                    size: 36,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Merge PDF Files',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Combine multiple PDF documents into a single unified file. Drag to reorder.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer.withValues(alpha: 0.8),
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

          // File selection bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Selected Files (${_selectedFiles.length})',
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              Row(
                children: [
                  if (_selectedFiles.isNotEmpty)
                    TextButton.icon(
                      onPressed: _clearAll,
                      icon: const Icon(Icons.clear_all_rounded, size: 18),
                      label: const Text('Clear All'),
                      style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                    ),
                  ElevatedButton.icon(
                    onPressed: _isProcessing ? null : _pickFiles,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add PDFs'),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Empty state or file list
          if (_selectedFiles.isEmpty)
            InkWell(
              onTap: _pickFiles,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 160,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: theme.colorScheme.outline.withValues(alpha: 0.5),
                    style: BorderStyle.solid,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.upload_file_rounded, size: 48, color: theme.colorScheme.primary),
                      const SizedBox(height: 8),
                      Text(
                        'Tap to select PDF files',
                        style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Select 2 or more PDFs to combine',
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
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
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                        onPressed: () => _removeFile(index),
                      ),
                      const Icon(Icons.drag_handle_rounded),
                    ],
                  ),
                );
              },
            ),

          const SizedBox(height: 16),

          // Options Card
          OptionsCard(
            options: _options,
            onOptionsChanged: (newOptions) {
              setState(() {
                _options = newOptions;
              });
            },
          ),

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

          // Last result success card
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
                          'Merged PDF Ready!',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.green.shade900,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _lastResult!.outputFiles.first.fileName,
                      style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      'Size: ${_lastResult!.formattedProcessedSize}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () {
                        OpenFilex.open(_lastResult!.outputFiles.first.filePath);
                      },
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: const Text('Open Merged PDF'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade700,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Action Button
          FilledButton.icon(
            onPressed: (_selectedFiles.length >= 2 && !_isProcessing) ? _processMerge : null,
            icon: const Icon(Icons.merge_type_rounded),
            label: Text(_isProcessing ? 'Merging...' : 'Merge PDFs (${_selectedFiles.length} files)'),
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
