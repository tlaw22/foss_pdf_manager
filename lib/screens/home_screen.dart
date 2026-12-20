import 'dart:io';
import 'package:flutter/material.dart';

import '../models/pdf_item.dart';
import '../services/pdf_service.dart';
import 'compress_screen.dart';
import 'history_screen.dart';
import 'merge_screen.dart';
import 'split_screen.dart';

class HomeScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  const HomeScreen({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final PdfService _pdfService = PdfService();
  final List<PdfItem> _historyItems = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final dir = await _pdfService.getOutputDirectory();
      if (await dir.exists()) {
        final List<FileSystemEntity> files = dir.listSync();
        final List<PdfItem> loaded = [];

        for (final entity in files) {
          if (entity is File && entity.path.toLowerCase().endsWith('.pdf')) {
            final stat = entity.statSync();
            final name = entity.path.split(Platform.pathSeparator).last;
            final count = await _pdfService.getPageCount(entity.path);
            loaded.add(
              PdfItem(
                id: entity.path,
                filePath: entity.path,
                fileName: name,
                fileSizeBytes: stat.size,
                pageCount: count,
                dateAdded: stat.modified,
              ),
            );
          }
        }
        loaded.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));

        if (mounted) {
          setState(() {
            _historyItems.clear();
            _historyItems.addAll(loaded);
          });
        }
      }
    } catch (_) {}
  }

  void _addGeneratedFile(PdfItem item) {
    setState(() {
      _historyItems.removeWhere((i) => i.filePath == item.filePath);
      _historyItems.insert(0, item);
    });
  }

  void _removeHistoryItem(PdfItem item) {
    setState(() {
      _historyItems.removeWhere((i) => i.id == item.id || i.filePath == item.filePath);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDesktopOrWide = MediaQuery.of(context).size.width >= 700;

    final pages = [
      MergeScreen(
        pdfService: _pdfService,
        onFileGenerated: _addGeneratedFile,
      ),
      SplitScreen(
        pdfService: _pdfService,
        onFileGenerated: _addGeneratedFile,
      ),
      CompressScreen(
        pdfService: _pdfService,
        onFileGenerated: _addGeneratedFile,
      ),
      HistoryScreen(
        pdfService: _pdfService,
        historyItems: _historyItems,
        onRefresh: _loadHistory,
        onDeleteItem: _removeHistoryItem,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.picture_as_pdf_rounded,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'FOSS PDF Manager',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Merge • Split • Compress • B&W',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.outline,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              widget.themeMode == ThemeMode.dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
            tooltip: 'Toggle Theme',
            onPressed: () {
              widget.onThemeModeChanged(
                widget.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: isDesktopOrWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _currentIndex,
                  onDestinationSelected: (idx) {
                    setState(() {
                      _currentIndex = idx;
                    });
                  },
                  labelType: NavigationRailLabelType.all,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.merge_type_rounded),
                      selectedIcon: Icon(Icons.merge_type_rounded),
                      label: Text('Merge'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.call_split_rounded),
                      selectedIcon: Icon(Icons.call_split_rounded),
                      label: Text('Split'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.compress_rounded),
                      selectedIcon: Icon(Icons.compress_rounded),
                      label: Text('Compress'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.folder_outlined),
                      selectedIcon: Icon(Icons.folder_rounded),
                      label: Text('Files'),
                    ),
                  ],
                ),
                const VerticalDivider(thickness: 1, width: 1),
                Expanded(child: pages[_currentIndex]),
              ],
            )
          : pages[_currentIndex],
      bottomNavigationBar: isDesktopOrWide
          ? null
          : NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (idx) {
                setState(() {
                  _currentIndex = idx;
                });
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.merge_type_rounded),
                  label: 'Merge',
                ),
                NavigationDestination(
                  icon: Icon(Icons.call_split_rounded),
                  label: 'Split',
                ),
                NavigationDestination(
                  icon: Icon(Icons.compress_rounded),
                  label: 'Compress',
                ),
                NavigationDestination(
                  icon: Icon(Icons.folder_outlined),
                  selectedIcon: Icon(Icons.folder_rounded),
                  label: 'Files',
                ),
              ],
            ),
    );
  }
}
