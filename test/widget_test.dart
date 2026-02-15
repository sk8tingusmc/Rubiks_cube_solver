// Basic Flutter widget test for Rubix Cube Solver

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rubix_solver/main.dart';
import 'package:rubix_solver/presentation/providers/cube_provider.dart';
import 'package:rubix_solver/presentation/providers/settings_provider.dart';

void main() {
  testWidgets('App launches successfully', (WidgetTester tester) async {
    // Build our app with providers
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => CubeProvider()),
          ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ],
        child: const RubixSolverApp(),
      ),
    );

    // Verify that the app title is displayed
    expect(find.text('Rubix Cube Solver'), findsNWidgets(2));

    // Verify that the main buttons are present
    expect(find.text('Input Cube Colors'), findsOneWidget);
    expect(find.text('Try with Random Scramble'), findsOneWidget);
  });
}
