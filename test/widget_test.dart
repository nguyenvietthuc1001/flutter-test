// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:co_caro_new/main.dart';

void main() {
  setUpAll(() async {
    // Mock SharedPreferences values so that Supabase can initialize local storage
    SharedPreferences.setMockInitialValues({});

    // Initialize a mock/dummy Supabase instance before running tests
    await Supabase.initialize(
      url: 'https://placeholder.supabase.co',
      // ignore: deprecated_member_use
      anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.placeholder',
    );
  });

  testWidgets('Caro game startup login screen test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    // Verify that we are on the Login Screen since there is no session.
    expect(find.text('Sign in'), findsNWidgets(2)); // Title and Button label
    expect(find.byType(TextFormField), findsNWidgets(2)); // Email and Password fields
  });

  // ── Main Screen Widget Tests ─────────────────────────────────────────────────

  group('Main Screen UI', () {
    testWidgets('shows CARO KING title and CHƠI MỚI button after login', (WidgetTester tester) async {
      // Pump the CaroGameScreen directly with a dummy email (simulates logged-in state)
      await tester.pumpWidget(
        const MaterialApp(
          home: CaroGameScreen(userEmail: 'test@example.com'),
        ),
      );
      await tester.pump();

      // The main screen (non-started game) should show the brand title
      expect(find.text('CARO KING'), findsOneWidget);
      expect(find.text('CHƠI MỚI'), findsOneWidget);
    });

    testWidgets('shows Profile and Logout shortcut buttons', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: CaroGameScreen(userEmail: 'test@example.com'),
        ),
      );
      await tester.pump();

      // The two secondary shortcuts should be visible
      expect(find.text('Hồ sơ'), findsOneWidget);
      expect(find.text('Đăng xuất'), findsOneWidget);
    });

    testWidgets('shows user email at bottom of main screen', (WidgetTester tester) async {
      const email = 'hello@game.vn';
      await tester.pumpWidget(
        const MaterialApp(
          home: CaroGameScreen(userEmail: email),
        ),
      );
      await tester.pump();

      expect(find.text(email), findsOneWidget);
    });
  });

  // ── Setup Bottom Sheet Tests ─────────────────────────────────────────────────

  group('Setup Bottom Sheet', () {
    testWidgets('opens bottom sheet with game mode options when CHƠI MỚI is tapped', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: CaroGameScreen(userEmail: 'test@example.com'),
        ),
      );
      await tester.pump();

      // Tap the primary "CHƠI MỚI" card
      await tester.tap(find.text('CHƠI MỚI'));
      await tester.pumpAndSettle();

      // Bottom sheet should appear with its header and all 3 game mode options
      expect(find.text('Thiết lập trận đấu'), findsOneWidget);
      expect(find.text('2 Người'), findsOneWidget);
      expect(find.text('Với Máy'), findsOneWidget);
      expect(find.text('Online'), findsOneWidget);
    });

    testWidgets('bottom sheet shows board size sliders', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: CaroGameScreen(userEmail: 'test@example.com'),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('CHƠI MỚI'));
      await tester.pumpAndSettle();

      // Both dimension sliders should be visible
      expect(find.text('Chiều rộng:'), findsOneWidget);
      expect(find.text('Chiều cao:'), findsOneWidget);
    });

    testWidgets('switching to PvE mode reveals difficulty badges', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: CaroGameScreen(userEmail: 'test@example.com'),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('CHƠI MỚI'));
      await tester.pumpAndSettle();

      // Tap the "Với Máy" mode card
      await tester.tap(find.text('Với Máy'));
      await tester.pumpAndSettle();

      // Difficulty badges should now appear
      expect(find.text('Dễ'), findsOneWidget);
      expect(find.text('Vừa'), findsOneWidget);
      expect(find.text('Khó'), findsOneWidget);
    });

    testWidgets('switching to Online mode reveals room setup section', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: CaroGameScreen(userEmail: 'test@example.com'),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('CHƠI MỚI'));
      await tester.pumpAndSettle();

      // Tap the "Online" mode card
      await tester.tap(find.text('Online'));
      await tester.pumpAndSettle();

      // Online-specific controls should appear
      expect(find.text('TẠO PHÒNG MỚI'), findsOneWidget);
      expect(find.text('VÀO'), findsOneWidget);
      expect(find.text('Mã phòng'), findsOneWidget);
    });

    testWidgets('bottom sheet can be closed via close button', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: CaroGameScreen(userEmail: 'test@example.com'),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('CHƠI MỚI'));
      await tester.pumpAndSettle();

      // Sheet should be open
      expect(find.text('Thiết lập trận đấu'), findsOneWidget);

      // Close with the close (X) icon button
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // Sheet should be dismissed — back to main screen
      expect(find.text('CHƠI MỚI'), findsOneWidget);
      expect(find.text('Thiết lập trận đấu'), findsNothing);
    });
  });
}


