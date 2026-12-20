import 'package:flutter/material.dart';
import '../models/pdf_item.dart';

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

    return Card(
      elevation: 1,
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Icon(
              Icons.picture_as_pdf_rounded,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ),
        title: Text(
          pdfItem.fileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Row(
          children: [
            Text(
              pdfItem.formattedSize,
              style: theme.textTheme.bodySmall,
            ),
            if (pdfItem.pageCount != null) ...[
              const SizedBox(width: 12),
              Icon(Icons.pages_outlined, size: 14, color: theme.colorScheme.outline),
              const SizedBox(width: 4),
              Text(
                '${pdfItem.pageCount} page${pdfItem.pageCount == 1 ? '' : 's'}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
        trailing: trailing ??
            (onDelete != null
                ? IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                    onPressed: onDelete,
                    tooltip: 'Remove',
                  )
                : null),
      ),
    );
  }
}
