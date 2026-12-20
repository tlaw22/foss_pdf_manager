import 'dart:io';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../models/pdf_item.dart';
import '../services/pdf_service.dart';
import '../stylekit.dart';
import 'about_screen.dart';
import 'compress_screen.dart';
import 'history_screen.dart';
import 'merge_screen.dart';
import 'scan_screen.dart';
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
      ScanScreen(
        pdfService: _pdfService,
        onFileGenerated: _addGeneratedFile,
      ),
      const AboutScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'lib/assets/pdfmanager.png',
                width: 34,
                height: 34,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: StyleKit.primaryRed,
                    shape: BoxShape.circle,
                  ),
                  child: const FaIcon(
                    FontAwesomeIcons.filePdf,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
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
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                Row(
                  children: [
                    StyleKit.redAccentLine,
                    const SizedBox(width: 6),
                    Text(
                      'Merge • Split • Compress • Scan',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            decoration: StyleKit.softGreyCircleDecoration,
            child: IconButton(
              icon: FaIcon(
                widget.themeMode == ThemeMode.dark ? FontAwesomeIcons.sun : FontAwesomeIcons.moon,
                color: StyleKit.primaryRed,
                size: 16,
              ),
              tooltip: 'Toggle Theme',
              onPressed: () {
                widget.onThemeModeChanged(
                  widget.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
                );
              },
            ),
          ),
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
                  indicatorColor: StyleKit.primaryRedLight,
                  selectedIconTheme: const IconThemeData(color: StyleKit.primaryRed),
                  unselectedIconTheme: const IconThemeData(color: Color(0xFF757575)),
                  selectedLabelTextStyle: const TextStyle(color: StyleKit.primaryRed, fontWeight: FontWeight.bold),
                  unselectedLabelTextStyle: const TextStyle(color: Color(0xFF757575)),
                  destinations: const [
                    NavigationRailDestination(
                      icon: FaIcon(FontAwesomeIcons.objectGroup, size: 18),
                      selectedIcon: FaIcon(FontAwesomeIcons.objectGroup, size: 18),
                      label: Text('Merge'),
                    ),
                    NavigationRailDestination(
                      icon: FaIcon(FontAwesomeIcons.scissors, size: 18),
                      selectedIcon: FaIcon(FontAwesomeIcons.scissors, size: 18),
                      label: Text('Split'),
                    ),
                    NavigationRailDestination(
                      icon: FaIcon(FontAwesomeIcons.fileZipper, size: 18),
                      selectedIcon: FaIcon(FontAwesomeIcons.fileZipper, size: 18),
                      label: Text('Compress'),
                    ),
                    NavigationRailDestination(
                      icon: FaIcon(FontAwesomeIcons.folderOpen, size: 18),
                      selectedIcon: FaIcon(FontAwesomeIcons.folderOpen, size: 18),
                      label: Text('Files'),
                    ),
                    NavigationRailDestination(
                      icon: FaIcon(FontAwesomeIcons.camera, size: 18),
                      selectedIcon: FaIcon(FontAwesomeIcons.camera, size: 18),
                      label: Text('Scan'),
                    ),
                    NavigationRailDestination(
                      icon: FaIcon(FontAwesomeIcons.circleInfo, size: 18),
                      selectedIcon: FaIcon(FontAwesomeIcons.circleInfo, size: 18),
                      label: Text('About'),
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
                  icon: FaIcon(FontAwesomeIcons.objectGroup, size: 18),
                  label: 'Merge',
                ),
                NavigationDestination(
                  icon: FaIcon(FontAwesomeIcons.scissors, size: 18),
                  label: 'Split',
                ),
                NavigationDestination(
                  icon: FaIcon(FontAwesomeIcons.fileZipper, size: 18),
                  label: 'Compress',
                ),
                NavigationDestination(
                  icon: FaIcon(FontAwesomeIcons.folderOpen, size: 18),
                  label: 'Files',
                ),
                NavigationDestination(
                  icon: FaIcon(FontAwesomeIcons.camera, size: 18),
                  label: 'Scan',
                ),
                NavigationDestination(
                  icon: FaIcon(FontAwesomeIcons.circleInfo, size: 18),
                  label: 'About',
                ),
              ],
            ),
    );
  }
}
