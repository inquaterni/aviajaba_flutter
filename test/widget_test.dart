import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aviajaba_flutter/main.dart';

void main() {
  testWidgets('App launches', (WidgetTester tester) async {
    await tester.pumpWidget(const AviaJabaApp());
    expect(find.text('Aircraft Fleet'), findsOneWidget);
  });
}
