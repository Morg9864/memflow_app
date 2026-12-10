import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:memflow/widgets/math_text.dart';

void main() {
  group('MathText', () {
    test('only turns complete double-dollar pairs into math spans', () {
      const source =
          r'Moyenne : $$x_1, x_2, \ldots, x_n$$ ; variance : $$s^2$$ ; '
          r'fin $$inachevee';
      final spans = MathText.spansFor(source, style: const TextStyle());

      expect(spans.whereType<WidgetSpan>(), hasLength(2));
      expect(
        spans.whereType<TextSpan>().map((span) => span.text ?? '').join(),
        contains(r'$$inachevee'),
      );
    });

    testWidgets('renders formulas inside ordinary text', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MathText(
              text: r'Question : $$x_1, x_2, \ldots, x_n$$ ?',
              style: TextStyle(fontSize: 20),
            ),
          ),
        ),
      );

      expect(find.byType(Math), findsOneWidget);
      expect(find.text('Question : '), findsOneWidget);
    });

    testWidgets('leaves normal card text on the regular Text path', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: MathText(text: 'Question ordinaire')),
        ),
      );

      expect(find.byType(Text), findsOneWidget);
      expect(find.byType(Math), findsNothing);
    });
  });
}
