import 'package:flutter/material.dart';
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
    this.textAlign = TextAlign.start,
  });

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;

  static final RegExp _formulaPattern = RegExp(r'\$\$(.*?)\$\$', dotAll: true);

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
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Math.tex(
            formula,
            mathStyle: MathStyle.text,
            textStyle: style,
            onErrorFallback: (_) => Text(r'$$' + formula + r'$$', style: style),
          ),
        ),
      );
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
    if (!text.contains(r'$$')) {
      return Text(text, style: style, textAlign: textAlign);
    }
    final effectiveStyle = style ?? DefaultTextStyle.of(context).style;
    return Text.rich(
      TextSpan(
        style: effectiveStyle,
        children: spansFor(text, style: effectiveStyle),
      ),
      textAlign: textAlign,
    );
  }
}
