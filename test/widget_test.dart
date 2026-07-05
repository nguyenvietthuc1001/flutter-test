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
}

