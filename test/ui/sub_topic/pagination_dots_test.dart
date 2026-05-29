import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/ui/sub_topic/pagination_dots.dart';

void main() {
  testWidgets('uses compact indicator when slide count exceeds maxDots',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 400,
              child: PaginationDots(count: 70, activeIndex: 11),
            ),
          ),
        ),
      ),
    );
    expect(find.text('12 of 70'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('uses dots for a small slide count', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 400,
              child: PaginationDots(count: 5, activeIndex: 2),
            ),
          ),
        ),
      ),
    );
    expect(find.textContaining(' of '), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });
}
