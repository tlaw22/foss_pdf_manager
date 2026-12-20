import 'dart:io';
import 'package:flutter/material.dart';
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
          title: const Text('Delete File?'),
          content: Text('Are you sure you want to delete "${item.fileName}" from storage?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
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
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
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
            color: theme.colorScheme.surfaceContainerHighest,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Icon(
                    Icons.folder_outlined,
                    size: 36,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Processed PDF Files',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Access all merged, split, or compressed PDF files created by this app.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: widget.onRefresh,
                    tooltip: 'Refresh file list',
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Search Box
          TextField(
            decoration: InputDecoration(
              hintText: 'Search processed files...',
              prefixIcon: const Icon(Icons.search_rounded),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                        Icon(
                          Icons.picture_as_pdf_outlined,
                          size: 64,
                          color: theme.colorScheme.outline.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isNotEmpty ? 'No files match "$_searchQuery"' : 'No processed files yet',
                          style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.outline),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Merged, split, or compressed PDFs will appear here.',
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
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
                            IconButton(
                              icon: const Icon(Icons.open_in_new_rounded),
                              onPressed: () => _openFile(item),
                              tooltip: 'Open PDF',
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                              onPressed: () => _confirmDelete(item),
                              tooltip: 'Delete PDF',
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
