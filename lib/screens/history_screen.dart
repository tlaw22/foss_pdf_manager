import 'dart:io';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:open_filex/open_filex.dart';

import '../models/pdf_item.dart';
import '../services/pdf_service.dart';
import '../widgets/pdf_tile.dart';

class HistoryScreen extends StatefulWidget {
  final PdfService pdfService;
  final List<PdfItem> historyItems;
  final VoidCallback onRefresh;
  final ValueChanged<PdfItem> onDeleteItem;

  const HistoryScreen({
    super.key,
    required this.pdfService,
    required this.historyItems,
    required this.onRefresh,
    required this.onDeleteItem,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _searchQuery = '';
  static const primaryRed = Color(0xFFEB1700);

  List<PdfItem> get _filteredItems {
    if (_searchQuery.trim().isEmpty) return widget.historyItems;
    final q = _searchQuery.toLowerCase();
    return widget.historyItems.where((item) => item.fileName.toLowerCase().contains(q)).toList();
  }

  Future<void> _openFile(PdfItem item) async {
    final result = await OpenFilex.open(item.filePath);
    if (result.type != ResultType.done && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open file: ${result.message}')),
      );
    }
  }

  void _confirmDelete(PdfItem item) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Delete File?', style: TextStyle(fontWeight: FontWeight.w800)),
          content: Text('Are you sure you want to delete "${item.fileName}" from storage?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.black54, fontWeight: FontWeight.bold)),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                try {
                  final file = File(item.filePath);
                  if (file.existsSync()) {
                    file.deleteSync();
                  }
                } catch (_) {}
                widget.onDeleteItem(item);
              },
              style: FilledButton.styleFrom(backgroundColor: primaryRed),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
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
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFEBE8),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: FaIcon(
                        FontAwesomeIcons.folderOpen,
                        size: 22,
                        color: primaryRed,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Processed Files',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Access all merged, split, or compressed PDF files created by this app.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    decoration: const BoxDecoration(
                      color: Color(0xFFF2F2F2),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const FaIcon(FontAwesomeIcons.arrowsRotate, color: primaryRed, size: 16),
                      onPressed: widget.onRefresh,
                      tooltip: 'Refresh file list',
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Search Box
          TextField(
            style: const TextStyle(fontWeight: FontWeight.bold),
            decoration: InputDecoration(
              hintText: 'Search processed files...',
              prefixIcon: const Padding(
                padding: EdgeInsets.all(12.0),
                child: FaIcon(FontAwesomeIcons.magnifyingGlass, color: primaryRed, size: 16),
              ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            ),
            onChanged: (val) {
              setState(() {
                _searchQuery = val;
              });
            },
          ),

          const SizedBox(height: 16),

          // File List
          Expanded(
            child: _filteredItems.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 70,
                          height: 70,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFFEBE8),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: FaIcon(
                              FontAwesomeIcons.filePdf,
                              size: 32,
                              color: primaryRed,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isNotEmpty ? 'No files match "$_searchQuery"' : 'No processed files yet',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Merged, split, or compressed PDFs will appear here.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _filteredItems.length,
                    itemBuilder: (context, index) {
                      final item = _filteredItems[index];
                      return PdfTile(
                        pdfItem: item,
                        index: index,
                        onTap: () => _openFile(item),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              decoration: const BoxDecoration(
                                color: Color(0xFFFFEBE8),
                                shape: BoxShape.circle,
                              ),
                              child: IconButton(
                                icon: const FaIcon(FontAwesomeIcons.upRightFromSquare, color: primaryRed, size: 14),
                                onPressed: () => _openFile(item),
                                tooltip: 'Open PDF',
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              decoration: const BoxDecoration(
                                color: Color(0xFFF7F7F7),
                                shape: BoxShape.circle,
                              ),
                              child: IconButton(
                                icon: const FaIcon(FontAwesomeIcons.trashCan, color: Color(0xFF666666), size: 14),
                                onPressed: () => _confirmDelete(item),
                                tooltip: 'Delete PDF',
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
