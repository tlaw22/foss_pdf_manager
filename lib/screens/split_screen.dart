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
      _lastResult = null;
    });

    double currentProgress = 0.05;
    String currentStatus = 'Preparing split...';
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
                      child: FaIcon(FontAwesomeIcons.scissors, color: StyleKit.primaryRed, size: 22),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Splitting PDF...',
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
      final result = await widget.pdfService.splitPdf(
        inputPath: _selectedFile!.filePath,
        pageGroups: pageGroups,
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

        if (widget.onFileGenerated != null) {
          for (final f in result.outputFiles) {
            widget.onFileGenerated!(f);
          }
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
            content: Text('Failed to split PDF: $e'),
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
                        FontAwesomeIcons.scissors,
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
                          'Split PDF File',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Extract specific pages or split document into multiple smaller PDF files.',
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

          // File picker dropzone / card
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
                          child: FaIcon(FontAwesomeIcons.filePdf, size: 22, color: StyleKit.primaryRed),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Select PDF file to split',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: StyleKit.primaryRed,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap to choose a document from device',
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

            // Splitting Method Options
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SPLITTING METHOD',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Column(
                      children: [
                        _buildSplitOptionCard(
                          mode: SplitMode.individualPages,
                          title: 'Split into single pages',
                          subtitle: 'Create a separate 1-page PDF for each page',
                          icon: FontAwesomeIcons.copy,
                        ),
                        const SizedBox(height: 8),
                        _buildSplitOptionCard(
                          mode: SplitMode.everyNPages,
                          title: 'Split into chunks',
                          subtitle: 'Group pages into fixed page sizes',
                          icon: FontAwesomeIcons.layerGroup,
                        ),
                        const SizedBox(height: 8),
                        _buildSplitOptionCard(
                          mode: SplitMode.customRange,
                          title: 'Extract custom page ranges',
                          subtitle: 'Specify custom pages like "1-3, 5, 8-10"',
                          icon: FontAwesomeIcons.sliders,
                        ),
                      ],
                    ),

                    if (_splitMode == SplitMode.everyNPages) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Text('Pages per file: ', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(width: 12),
                          DropdownButton<int>(
                            value: _chunkSize,
                            borderRadius: BorderRadius.circular(16),
                            items: [1, 2, 3, 5, 10, 20].map((count) {
                              return DropdownMenuItem(
                                value: count,
                                child: Text('$count pages', style: const TextStyle(fontWeight: FontWeight.bold)),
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
                      const SizedBox(height: 16),
                      TextFormField(
                        initialValue: _rangeText,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        decoration: InputDecoration(
                          labelText: 'Page Range Syntax',
                          hintText: 'e.g. 1-3, 5, 7-10',
                          helperText: 'Available pages: 1 to $_totalPages',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                        ),
                        onChanged: (val) {
                          setState(() => _rangeText = val);
                        },
                      ),
                    ],

                    const SizedBox(height: 20),
                    Text(
                      'PAGE SELECTION GRID ($_totalPages PAGES)',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(_totalPages, (index) {
                        final pageNum = index + 1;
                        final isSelected = _selectedPageNumbers.contains(pageNum);
                        return FilterChip(
                          label: Text(
                            'P $pageNum',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isSelected ? Colors.white : (isDark ? StyleKit.primaryRed : StyleKit.primaryRed),
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: StyleKit.primaryRed,
                          backgroundColor: isDark ? const Color(0xFF2C2C2C) : StyleKit.primaryRedLight,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          side: BorderSide.none,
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

            const SizedBox(height: 20),

            // Options Card
            OptionsCard(
              options: _options,
              onOptionsChanged: (newOpts) => setState(() => _options = newOpts),
            ),
          ],

          const SizedBox(height: 20),

          // Split Results Summary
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
                          'Split Finished (${_lastResult!.outputFiles.length} file(s))',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: StyleKit.primaryRed,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ..._lastResult!.outputFiles.map((fileItem) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          children: [
                            const FaIcon(FontAwesomeIcons.filePdf, size: 16, color: StyleKit.primaryRed),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                fileItem.fileName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E1E1E), // Dark text on light container
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => OpenFilex.open(fileItem.filePath),
                              child: const Text('Open', style: TextStyle(color: StyleKit.primaryRed, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Action Button
          FilledButton(
            onPressed: (_selectedFile != null && !_isProcessing) ? _processSplit : null,
            child: Text(_isProcessing ? 'Splitting...' : 'Split PDF'),
          ),
        ],
      ),
    );
  }

  Widget _buildSplitOptionCard({
    required SplitMode mode,
    required String title,
    required String subtitle,
    required dynamic icon,
  }) {
    final isSelected = _splitMode == mode;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardBg = isSelected
        ? StyleKit.primaryRedLight
        : (isDark ? StyleKit.darkSurface : Colors.white);

    final titleColor = isSelected
        ? const Color(0xFF1E1E1E) // Dark text on light red container
        : theme.colorScheme.onSurface;

    final subtitleColor = isSelected
        ? const Color(0xFF555555)
        : theme.colorScheme.onSurface.withValues(alpha: 0.6);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? StyleKit.primaryRed : (isDark ? const Color(0xFF2D2D2D) : StyleKit.lightBorderColor),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: () => setState(() => _splitMode = mode),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              FaIcon(
                isSelected ? FontAwesomeIcons.circleDot : FontAwesomeIcons.circle,
                color: isSelected ? StyleKit.primaryRed : theme.colorScheme.outline,
                size: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800, color: titleColor)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: subtitleColor)),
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
