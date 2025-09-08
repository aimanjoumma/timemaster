import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timemaster/main.dart';
import 'package:timemaster/screens/home_screen.dart';
import 'package:timemaster/screens/schedule_editor.dart';
import 'package:timemaster/screens/day_runner.dart';
import 'package:timemaster/screens/history_screen.dart';

void main() {
  testWidgets('TimeMaster app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame
    await tester.pumpWidget(const TimeMasterApp());

    // Verify that HomeScreen is the first screen we see
    expect(find.byType(HomeScreen), findsOneWidget);

    // Verify that the current day is shown
    final today = DateTime.now();
    final weekday = today.weekday - 1; // Converting to 0-based index
    final weekdayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    expect(find.text(weekdayNames[weekday]), findsOneWidget);

    // Verify navigation buttons are present
    expect(find.byIcon(Icons.edit_calendar), findsOneWidget); // Schedule Editor
    expect(find.byIcon(Icons.play_arrow), findsOneWidget); // Day Runner
    expect(find.byIcon(Icons.history), findsOneWidget); // History
  });

  testWidgets('Navigation test', (WidgetTester tester) async {
    await tester.pumpWidget(const TimeMasterApp());

    // Navigate to Schedule Editor
    await tester.tap(find.byIcon(Icons.edit_calendar));
    await tester.pumpAndSettle();
    expect(find.byType(ScheduleEditor), findsOneWidget);

    // Navigate back to Home
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    // Navigate to Day Runner
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pumpAndSettle();
    expect(find.byType(DayRunner), findsOneWidget);

    // Navigate back to Home
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    // Navigate to History
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    expect(find.byType(HistoryScreen), findsOneWidget);
  });
}
