import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../models/processing_options.dart';
import '../services/settings_service.dart';
import '../stylekit.dart';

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

  void _updateOptions(ProcessingOptions newOptions) {
    onOptionsChanged(newOptions);
    SettingsService().saveProcessingOptions(newOptions);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: StyleKit.iconCircleDecoration,
                  child: const Center(
                    child: FaIcon(FontAwesomeIcons.sliders, color: StyleKit.primaryRed, size: 16),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Output Settings',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 2),
                    StyleKit.redAccentLine,
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Color / Black & White Mode Toggle
            Text(
              'COLOR MODE',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<ColorOutputMode>(
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: StyleKit.primaryRed,
                selectedForegroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              ),
              segments: const [
                ButtonSegment<ColorOutputMode>(
                  value: ColorOutputMode.color,
                  label: Text('Full Color', style: TextStyle(fontWeight: FontWeight.bold)),
                  icon: FaIcon(FontAwesomeIcons.palette, size: 14),
                ),
                ButtonSegment<ColorOutputMode>(
                  value: ColorOutputMode.grayscale,
                  label: Text('Black & White', style: TextStyle(fontWeight: FontWeight.bold)),
                  icon: FaIcon(FontAwesomeIcons.circleHalfStroke, size: 14),
                ),
              ],
              selected: {options.colorMode},
              onSelectionChanged: (Set<ColorOutputMode> newSelection) {
                _updateOptions(
                  options.copyWith(colorMode: newSelection.first),
                );
              },
            ),
            const SizedBox(height: 6),
            Text(
              options.colorMode.description,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),

            const SizedBox(height: 20),

            // Compression Level Dropdown
            Text(
              'COMPRESSION LEVEL',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<PdfCompressionLevel>(
              initialValue: options.compressionLevel,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: StyleKit.lightBorderColor),
                ),
              ),
              items: PdfCompressionLevel.values.map((level) {
                return DropdownMenuItem<PdfCompressionLevel>(
                  value: level,
                  child: Text(
                    level.label,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                );
              }).toList(),
              onChanged: (PdfCompressionLevel? newLevel) {
                if (newLevel != null) {
                  _updateOptions(options.copyWith(compressionLevel: newLevel));
                }
              },
            ),
            const SizedBox(height: 6),
            Text(
              options.compressionLevel.description,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),

            if (showOutputNameField) ...[
              const SizedBox(height: 20),
              Text(
                'OUTPUT FILE NAME',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                initialValue: options.outputFileName,
                style: const TextStyle(fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  hintText: 'output.pdf',
                  prefixIcon: const Padding(
                    padding: EdgeInsets.all(12.0),
                    child: FaIcon(FontAwesomeIcons.fileLines, color: StyleKit.primaryRed, size: 18),
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                ),
                onChanged: (value) {
                  _updateOptions(options.copyWith(outputFileName: value));
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
