import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../models/pdf_item.dart';
import '../stylekit.dart';

class PdfTile extends StatelessWidget {
  final PdfItem pdfItem;
  final int index;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;
  final Widget? trailing;

  const PdfTile({
    super.key,
    required this.pdfItem,
    required this.index,
    this.onDelete,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final badgeBg = isDark ? const Color(0xFF2C2C2C) : StyleKit.softGrey;
    final badgeTextColor = isDark ? Colors.white70 : StyleKit.textDark;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 0),
      shape: StyleKit.cardShape,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 46,
          height: 46,
          decoration: StyleKit.iconCircleDecoration,
          child: const Center(
            child: FaIcon(
              FontAwesomeIcons.filePdf,
              color: StyleKit.primaryRed,
              size: 20,
            ),
          ),
        ),
        title: Text(
          pdfItem.fileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            color: theme.colorScheme.onSurface,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  pdfItem.formattedSize,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                    color: badgeTextColor,
                  ),
                ),
              ),
              if (pdfItem.pageCount != null) ...[
                const SizedBox(width: 8),
                FaIcon(FontAwesomeIcons.copy, size: 12, color: theme.colorScheme.outline),
                const SizedBox(width: 4),
                Text(
                  '${pdfItem.pageCount} page${pdfItem.pageCount == 1 ? '' : 's'}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: theme.colorScheme.outline,
                  ),
                ),
              ],
            ],
          ),
        ),
        trailing: trailing ??
            (onDelete != null
                ? Container(
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF2C2C2C) : StyleKit.softGrey,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        color: isDark ? Colors.white70 : const Color(0xFF555555),
                        size: 18,
                      ),
                      onPressed: onDelete,
                      tooltip: 'Remove',
                    ),
                  )
                : null),
      ),
    );
  }
}
