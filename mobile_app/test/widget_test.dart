import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:epilepsi_takip/main.dart';

void main() {
  testWidgets('App starts and shows splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const EpilepsiTakipApp());
    expect(find.text('Epilepsi Takip'), findsOneWidget);
  });
}
