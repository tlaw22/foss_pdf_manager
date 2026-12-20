import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:uuid/uuid.dart';

import '../models/pdf_item.dart';
import '../models/processing_options.dart';
import '../services/pdf_service.dart';
import '../widgets/options_card.dart';
import '../widgets/pdf_tile.dart';

enum SplitMode {
  individualPages,
  customRange,
  everyNPages,
}

class SplitScreen extends StatefulWidget {
  final PdfService pdfService;
  final ValueChanged<PdfItem>? onFileGenerated;

  const SplitScreen({
    super.key,
    required this.pdfService,
    this.onFileGenerated,
  });

  @override
  State<SplitScreen> createState() => _SplitScreenState();
}

class _SplitScreenState extends State<SplitScreen> {
  PdfItem? _selectedFile;
  int _totalPages = 0;
  SplitMode _splitMode = SplitMode.individualPages;
  String _rangeText = '';
  int _chunkSize = 1;
  final Set<int> _selectedPageNumbers = {};

  ProcessingOptions _options = const ProcessingOptions(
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
          _totalPages = pageCount;
          _selectedPageNumbers.clear();
          for (int i = 1; i <= pageCount; i++) {
            _selectedPageNumbers.add(i);
          }
          _rangeText = '1-$pageCount';
          _lastResult = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error selecting PDF: $e')),
        );
      }
    }
  }

  List<List<int>> _generatePageGroups() {
    if (_selectedFile == null || _totalPages <= 0) return [];

    switch (_splitMode) {
      case SplitMode.individualPages:
        return _selectedPageNumbers.map((p) => [p]).toList();

      case SplitMode.everyNPages:
        final groups = <List<int>>[];
        final sortedPages = _selectedPageNumbers.toList()..sort();
        for (int i = 0; i < sortedPages.length; i += _chunkSize) {
          final end = (i + _chunkSize < sortedPages.length) ? i + _chunkSize : sortedPages.length;
          groups.add(sortedPages.sublist(i, end));
        }
        return groups;

      case SplitMode.customRange:
        return _parseCustomRanges(_rangeText, _totalPages);
    }
  }

  List<List<int>> _parseCustomRanges(String text, int maxPages) {
    final result = <List<int>>[];
    final parts = text.split(',');

    for (final rawPart in parts) {
      final part = rawPart.trim();
      if (part.isEmpty) continue;

      if (part.contains('-')) {
        final sub = part.split('-');
        if (sub.length == 2) {
          final start = int.tryParse(sub[0].trim());
          final end = int.tryParse(sub[1].trim());
          if (start != null && end != null && start >= 1 && end <= maxPages && start <= end) {
            final rangeList = <int>[];
            for (int i = start; i <= end; i++) {
              rangeList.add(i);
            }
            if (rangeList.isNotEmpty) {
              result.add(rangeList);
            }
          }
        }
      } else {
        final single = int.tryParse(part);
        if (single != null && single >= 1 && single <= maxPages) {
          result.add([single]);
        }
      }
    }
    return result;
  }

  Future<void> _processSplit() async {
    if (_selectedFile == null) return;

    final pageGroups = _generatePageGroups();
    if (pageGroups.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid page selection or ranges.')),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
      _progress = 0.0;
      _statusText = 'Preparing split...';
      _lastResult = null;
    });

    try {
      final result = await widget.pdfService.splitPdf(
        inputPath: _selectedFile!.filePath,
        pageGroups: pageGroups,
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

        if (widget.onFileGenerated != null) {
          for (final f in result.outputFiles) {
            widget.onFileGenerated!(f);
          }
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
            content: Text('Failed to split PDF: $e'),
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
            color: theme.colorScheme.secondaryContainer,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Icon(
                    Icons.call_split_rounded,
                    size: 36,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Split PDF File',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSecondaryContainer,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Extract specific pages or split document into multiple smaller PDF files.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSecondaryContainer.withValues(alpha: 0.8),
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

          // Pick PDF section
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
                      Icon(Icons.picture_as_pdf_rounded, size: 48, color: theme.colorScheme.secondary),
                      const SizedBox(height: 8),
                      Text(
                        'Select PDF file to split',
                        style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.secondary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap to choose a document from device',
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

            // Split mode options
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Splitting Method',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Column(
                      children: [
                        _buildSplitOptionCard(
                          mode: SplitMode.individualPages,
                          title: 'Split into single pages',
                          subtitle: 'Create a separate 1-page PDF for each page',
                          icon: Icons.pages_outlined,
                        ),
                        const SizedBox(height: 8),
                        _buildSplitOptionCard(
                          mode: SplitMode.everyNPages,
                          title: 'Split into chunks',
                          subtitle: 'Group pages into fixed page sizes',
                          icon: Icons.grid_view_rounded,
                        ),
                        const SizedBox(height: 8),
                        _buildSplitOptionCard(
                          mode: SplitMode.customRange,
                          title: 'Extract custom page ranges',
                          subtitle: 'Specify custom pages like "1-3, 5, 8-10"',
                          icon: Icons.tune_rounded,
                        ),
                      ],
                    ),

                    if (_splitMode == SplitMode.everyNPages) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Text('Pages per file: ', style: theme.textTheme.bodyMedium),
                          const SizedBox(width: 8),
                          DropdownButton<int>(
                            value: _chunkSize,
                            items: [1, 2, 3, 5, 10, 20].map((count) {
                              return DropdownMenuItem(
                                value: count,
                                child: Text('$count pages'),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _chunkSize = val);
                            },
                          ),
                        ],
                      ),
                    ],

                    if (_splitMode == SplitMode.customRange) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        initialValue: _rangeText,
                        decoration: InputDecoration(
                          labelText: 'Page Range Syntax',
                          hintText: 'e.g. 1-3, 5, 7-10',
                          helperText: 'Available pages: 1 to $_totalPages',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onChanged: (val) {
                          setState(() => _rangeText = val);
                        },
                      ),
                    ],

                    const SizedBox(height: 16),
                    Text(
                      'Page Selection Grid ($_totalPages pages)',
                      style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(_totalPages, (index) {
                        final pageNum = index + 1;
                        final isSelected = _selectedPageNumbers.contains(pageNum);
                        return FilterChip(
                          label: Text('P $pageNum'),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedPageNumbers.add(pageNum);
                              } else {
                                _selectedPageNumbers.remove(pageNum);
                              }
                            });
                          },
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Options Card
            OptionsCard(
              options: _options,
              onOptionsChanged: (newOpts) => setState(() => _options = newOpts),
            ),
          ],

          const SizedBox(height: 16),

          // Progress indicator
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

          // Split Results summary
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
                          'Split Finished (${_lastResult!.outputFiles.length} file(s))',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.green.shade900,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ..._lastResult!.outputFiles.map((fileItem) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          children: [
                            const Icon(Icons.picture_as_pdf, size: 20, color: Colors.green),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                fileItem.fileName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            TextButton(
                              onPressed: () => OpenFilex.open(fileItem.filePath),
                              child: const Text('Open'),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Split Action button
          FilledButton.icon(
            onPressed: (_selectedFile != null && !_isProcessing) ? _processSplit : null,
            icon: const Icon(Icons.call_split_rounded),
            label: Text(_isProcessing ? 'Splitting...' : 'Split PDF'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSplitOptionCard({
    required SplitMode mode,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final isSelected = _splitMode == mode;
    final theme = Theme.of(context);
    return Card(
      elevation: isSelected ? 2 : 0,
      color: isSelected ? theme.colorScheme.primaryContainer.withValues(alpha: 0.5) : theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? theme.colorScheme.primary : theme.colorScheme.outline.withValues(alpha: 0.3),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: () => setState(() => _splitMode = mode),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(
                isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: isSelected ? theme.colorScheme.primary : theme.colorScheme.outline,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
