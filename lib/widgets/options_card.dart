import 'package:flutter/material.dart';

import '../models/processing_options.dart';

class OptionsCard extends StatelessWidget {
  final ProcessingOptions options;
  final ValueChanged<ProcessingOptions> onOptionsChanged;
  final bool showOutputNameField;

  const OptionsCard({
    super.key,
    required this.options,
    required this.onOptionsChanged,
    this.showOutputNameField = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.tune_rounded, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Output Settings',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),

            // Color / Black & White Mode Toggle
            Text(
              'Color Mode',
              style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            SegmentedButton<ColorOutputMode>(
              segments: const [
                ButtonSegment<ColorOutputMode>(
                  value: ColorOutputMode.color,
                  label: Text('Color'),
                  icon: Icon(Icons.palette_outlined),
                ),
                ButtonSegment<ColorOutputMode>(
                  value: ColorOutputMode.grayscale,
                  label: Text('Black & White'),
                  icon: Icon(Icons.monochrome_photos_outlined),
                ),
              ],
              selected: {options.colorMode},
              onSelectionChanged: (Set<ColorOutputMode> newSelection) {
                onOptionsChanged(
                  options.copyWith(colorMode: newSelection.first),
                );
              },
            ),
            const SizedBox(height: 4),
            Text(
              options.colorMode.description,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
            ),

            const SizedBox(height: 16),

            // Compression Level Dropdown
            Text(
              'Compression Level',
              style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<PdfCompressionLevel>(
              initialValue: options.compressionLevel,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              items: PdfCompressionLevel.values.map((level) {
                return DropdownMenuItem<PdfCompressionLevel>(
                  value: level,
                  child: Text(level.label),
                );
              }).toList(),
              onChanged: (PdfCompressionLevel? newLevel) {
                if (newLevel != null) {
                  onOptionsChanged(options.copyWith(compressionLevel: newLevel));
                }
              },
            ),
            const SizedBox(height: 4),
            Text(
              options.compressionLevel.description,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
            ),

            if (showOutputNameField) ...[
              const SizedBox(height: 16),
              Text(
                'Output File Name',
                style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              TextFormField(
                initialValue: options.outputFileName,
                decoration: InputDecoration(
                  hintText: 'output.pdf',
                  prefixIcon: const Icon(Icons.description_outlined),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onChanged: (value) {
                  onOptionsChanged(options.copyWith(outputFileName: value));
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
