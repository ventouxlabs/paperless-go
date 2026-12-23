import 'package:flutter/material.dart';

import '../../core/design_tokens.dart';
import '../../core/models/tag.dart';
import '../../l10n/l10n.dart';
import 'readable_color.dart';

class TagChip extends StatelessWidget {
  final Tag tag;
  const TagChip({super.key, required this.tag});

  @override
  Widget build(BuildContext context) {
    final bgColor = parseColor(tag.colour) ??
        Theme.of(context).colorScheme.secondaryContainer;
    final fgColor = contrastColor(bgColor);

    return Semantics(
      label: context.l10n.a11yTag(tag.name),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: 3),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Text(
          tag.name,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: fgColor,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  /// Compute a contrasting text color for a given background color.
  static Color contrastColor(Color bg) {
    if (contrastRatio(Colors.white, bg) >= minTextContrast) return Colors.white;
    final soft = Color.alphaBlend(Colors.black87, bg);
    return contrastRatio(soft, bg) >= minTextContrast
        ? Colors.black87
        : Colors.black;
  }

  static Color? parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    final cleaned = hex.replaceFirst('#', '');
    try {
      int r, g, b, a = 0xFF;
      if (cleaned.length == 6) {
        r = int.parse(cleaned.substring(0, 2), radix: 16);
        g = int.parse(cleaned.substring(2, 4), radix: 16);
        b = int.parse(cleaned.substring(4, 6), radix: 16);
      } else if (cleaned.length == 8) {
        a = int.parse(cleaned.substring(0, 2), radix: 16);
        r = int.parse(cleaned.substring(2, 4), radix: 16);
        g = int.parse(cleaned.substring(4, 6), radix: 16);
        b = int.parse(cleaned.substring(6, 8), radix: 16);
      } else {
        return null;
      }
      return Color.fromARGB(a, r, g, b);
    } catch (_) {
      return null;
    }
  }
}

class TagOverflowChip extends StatelessWidget {
  final int count;
  const TagOverflowChip({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.a11yMoreTags(count),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: 3),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Text(
          '+$count',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
