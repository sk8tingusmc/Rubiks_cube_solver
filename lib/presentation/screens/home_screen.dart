import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/theme/app_theme.dart';
import '../providers/cube_provider.dart';
import '../widgets/shared/app_button.dart';
import 'input_screen.dart';
import 'settings_screen.dart';

/// Home screen - entry point of the app
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rubix Cube Solver'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: ListView(
            children: [
              const SizedBox(height: AppTheme.spacingXl),
              // App logo/icon
              Center(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: const Icon(
                    Icons.view_in_ar,
                    size: 64,
                    color: AppTheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spacingLg),
              // Title
              Text(
                'Rubix Cube Solver',
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Text(
                'Input your cube colors and get step-by-step solution',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.spacingXl),
              // Action buttons
              PrimaryButton(
                text: 'Input Cube Colors',
                icon: Icons.palette,
                onPressed: () {
                  context.read<CubeProvider>().resetCube();
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const InputScreen()),
                  );
                },
              ),
              const SizedBox(height: AppTheme.spacingMd),
              SecondaryButton(
                text: 'Try with Random Scramble',
                icon: Icons.shuffle,
                onPressed: () {
                  context.read<CubeProvider>().generateScramble();
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const InputScreen()),
                  );
                },
              ),
              const SizedBox(height: AppTheme.spacingXl),
              // Info
              Container(
                padding: const EdgeInsets.all(AppTheme.spacingMd),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  children: [
                    _buildFeatureRow(
                      Icons.check_circle_outline,
                      '3x3 Cube Support',
                    ),
                    const Divider(color: AppTheme.border),
                    _buildFeatureRow(
                      Icons.offline_bolt_outlined,
                      'Works Offline',
                    ),
                    const Divider(color: AppTheme.border),
                    _buildFeatureRow(
                      Icons.animation,
                      'Step-by-Step Animation',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.spacingLg),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingXs),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.success, size: 20),
          const SizedBox(width: AppTheme.spacingSm),
          Text(
            text,
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }
}
