import 'package:app2_unit_converter/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> openApp(WidgetTester tester) async {
  // Tall screen so the whole CGPA page is visible
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(
      home: DefaultTabController(length: 2, child: HomePage())));
}

Future<void> openCgpa(WidgetTester tester) async {
  await tester.tap(find.text('CGPA'));
  await tester.pumpAndSettle();
}

Future<void> addCourse(WidgetTester tester, String code, String units) async {
  await tester.enterText(
      find.widgetWithText(TextFormField, 'Course code'), code);
  await tester.enterText(
      find.widgetWithText(TextFormField, 'Credit units'), units);
  await tester.tap(find.text('Add course'));
  await tester.pump();
}

void main() {
  testWidgets('converts 100 °C to 212 °F', (tester) async {
    await openApp(tester);
    await tester.enterText(find.byType(TextField), '100');
    await tester.pump();
    expect(find.text('212.0000 °F'), findsOneWidget);
  });

  testWidgets('rejects text that is not a number', (tester) async {
    await openApp(tester);
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pump();
    expect(find.text('Enter a valid number'), findsOneWidget);
  });

  testWidgets('calculates GPA from two courses', (tester) async {
    await openApp(tester);
    await openCgpa(tester);
    await addCourse(tester, 'CSC301', '3'); // grade A

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('C').last);
    await tester.pumpAndSettle();
    await addCourse(tester, 'MTH301', '2'); // grade C

    expect(find.text('GPA: 4.20'), findsOneWidget);
  });

  testWidgets('rejects invalid credit units', (tester) async {
    await openApp(tester);
    await openCgpa(tester);
    await addCourse(tester, 'CSC301', '9');
    expect(find.text('Enter 1 to 6'), findsOneWidget);
  });
}
