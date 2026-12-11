import 'package:flutter/material.dart';
import '/data/e555_contrast.dart';

/// Consistent transaction layout for History and Voice Verification.
/// Allocates the actual amount width before giving remaining space to the name.
/// Keeps the Edit target 48 logical pixels, even with a small visible icon.
class E555TransactionRow extends StatelessWidget {
  const E555TransactionRow({
    super.key,
    required this.leading,
    required this.leadingWidth,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.amountColor,
    required this.onEdit,
    required this.editTooltip,
    this.leadingGap = 5,
    this.titleSize = 17,
    this.amountSize = 17,
    this.titleColor,
  });

  final Widget leading;
  final double leadingWidth;
  final double leadingGap;
  final String title;
  final String subtitle;
  final String amount;
  final Color amountColor;
  final Color? titleColor;
  final double titleSize;
  final double amountSize;
  final VoidCallback? onEdit;
  final String editTooltip;

  static double measureText(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width.ceilToDouble();
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final enlarged = scaler.scale(16) > 16.5;
    final titleStyle = TextStyle(
      color: titleColor ?? E555Contrast.text,
      fontSize: titleSize,
      fontWeight: FontWeight.w700,
      height: 1.15,
    );
    final amountStyle = TextStyle(
      color: amountColor,
      fontSize: amountSize,
      fontWeight: FontWeight.w700,
      height: 1.15,
    );
    final subtitleStyle = TextStyle(
      color: E555Contrast.secondaryText,
      fontSize: 12,
      height: 1.2,
    );
    final editButton = SizedBox(
      width: 48,
      height: 48,
      child: IconButton(
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
        padding: const EdgeInsets.only(right: 4),
        alignment: Alignment.centerRight,
        tooltip: editTooltip,
        onPressed: onEdit,
        icon: Icon(Icons.edit_outlined, size: 22, color: onEdit == null ? E555Contrast.disabledText : E555Contrast.text),
      ),
    );

    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final amountWidth = measureText(context, amount, amountStyle) + 2;
      final bodyWidth = width - 48 - leadingWidth - leadingGap;
      final nameWidth = bodyWidth - amountWidth - 8;
      final separateLeading = bodyWidth < 70;
      // On narrow screens or with large accessibility text, stack the amount
      // instead of clipping text or reducing the system's chosen text scale.
      final stacked = separateLeading || nameWidth < 82 || scaler.scale(16) > 22 ||
          (enlarged && measureText(context, title, titleStyle) > nameWidth);
      var chosenTitleStyle = titleStyle;
      if (!stacked && !enlarged) {
        // Keep ordinary labels on one line where possible, without shrinking
        // below 14sp. Longer labels wrap; no ellipsis or lost quantity.
        for (var size = titleSize; size >= 14 && size >= titleSize - 3; size -= 1) {
          final candidate = titleStyle.copyWith(fontSize: size);
          if (measureText(context, title, candidate) <= nameWidth) {
            chosenTitleStyle = candidate;
            break;
          }
        }
      }
      final details = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: chosenTitleStyle, softWrap: true),
          const SizedBox(height: 2),
          Text(subtitle, style: subtitleStyle, softWrap: true),
          if (stacked) ...[
            const SizedBox(height: 4),
            Text(amount, style: amountStyle, softWrap: true),
          ],
        ],
      );
      final leadingBox = SizedBox(
        width: leadingWidth,
        child: Align(alignment: Alignment.centerLeft, child: leading),
      );
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (!separateLeading) ...[leadingBox, SizedBox(width: leadingGap)],
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: separateLeading
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // The category stays visible above the item when a
                          // large text setting needs more horizontal space.
                          leading,
                          const SizedBox(height: 4),
                          details,
                        ],
                      )
                    : details,
              ),
            ),
            if (!stacked) ...[
              const SizedBox(width: 8),
              SizedBox(
                width: amountWidth,
                child: Text(amount, style: amountStyle, textAlign: TextAlign.right),
              ),
            ],
            editButton,
          ],
        ),
      );
    });
  }
}
