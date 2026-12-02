import 'package:flutter/material.dart';
import '../config/atlas_geometry_tokens.dart';

/// Certificate preview and confirmed deletion share one geometric button family.
class ExamCertificateActions extends StatelessWidget {
  const ExamCertificateActions({
    super.key,
    required this.certificateLabel,
    required this.deleteLabel,
    this.showCertificate = true,
    this.showDelete = true,
    this.onCertificate,
    this.onDelete,
  });

  final String certificateLabel, deleteLabel;
  final bool showCertificate, showDelete;
  final VoidCallback? onCertificate, onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: AtlasGeometryTokens.actionRadius.resolve(Directionality.of(context)),
    );
    const padding = EdgeInsets.symmetric(horizontal: 14, vertical: 10);
    final textStyle = Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (showCertificate)
          FilledButton.icon(
            onPressed: onCertificate,
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: Text(certificateLabel),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 48),
              padding: padding,
              textStyle: textStyle,
              shape: shape,
            ),
          ),
        if (showDelete)
          OutlinedButton.icon(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: Text(deleteLabel),
            style: OutlinedButton.styleFrom(
              foregroundColor: scheme.error,
              side: BorderSide(color: onDelete == null ? scheme.outlineVariant : scheme.error.withValues(alpha: .55)),
              minimumSize: const Size(48, 48),
              padding: padding,
              textStyle: textStyle,
              shape: shape,
            ),
          ),
      ],
    );
  }
}
