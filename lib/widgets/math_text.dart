import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_math_fork/flutter_math.dart';

/// Renders paired `$$...$$` segments as TeX and leaves other text untouched.
///
/// The source string is never rewritten, so cards remain portable through CSV
/// import and sync. Unmatched delimiters remain visible as ordinary text.
class MathText extends StatelessWidget {
  const MathText({
    super.key,
    required this.text,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  static final RegExp _formulaPattern = RegExp(r'\$\$(.*?)\$\$', dotAll: true);

  static bool containsFormula(String text) => _formulaPattern
      .allMatches(text)
      .any((match) => match.group(1)!.trim().isNotEmpty);

  /// Returns a mixed set of text and math spans, useful when another rich-text
  /// widget (for example a cloze prompt) already owns the paragraph.
  static List<InlineSpan> spansFor(String text, {TextStyle? style}) {
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final match in _formulaPattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      final formula = match.group(1)!;
      final source = match.group(0)!;
      if (formula.trim().isEmpty || formula.length > 2000) {
        spans.add(TextSpan(text: source));
      } else {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: _FormulaBox(
              child: Math.tex(
                formula,
                mathStyle: MathStyle.text,
                textStyle: style,
                onErrorFallback: (_) => Text(source, style: style),
              ),
            ),
          ),
        );
      }
      cursor = match.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    // Keep the exact existing Text widget path for ordinary cards.
    if (!containsFormula(text)) {
      return Text(
        text,
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      );
    }
    final effectiveStyle = style ?? DefaultTextStyle.of(context).style;
    return Text.rich(
      TextSpan(
        style: effectiveStyle,
        children: spansFor(text, style: effectiveStyle),
      ),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

/// FittedBox's normal baseline is measured before the paint transform. Use
/// the painted baseline so long, scaled-down formulas still align inline.
class _FormulaBox extends FittedBox {
  const _FormulaBox({required Widget child})
    : super(fit: BoxFit.scaleDown, child: child);

  @override
  RenderFittedBox createRenderObject(BuildContext context) =>
      _RenderFormulaBox();
}

class _RenderFormulaBox extends RenderFittedBox {
  _RenderFormulaBox() : super(fit: BoxFit.scaleDown);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final content = child;
    final distance = super.computeDistanceToActualBaseline(baseline);
    if (content == null || distance == null) return distance;
    final transform = Matrix4.identity();
    applyPaintTransform(content, transform);
    return MatrixUtils.transformPoint(transform, Offset(0, distance)).dy;
  }
}
