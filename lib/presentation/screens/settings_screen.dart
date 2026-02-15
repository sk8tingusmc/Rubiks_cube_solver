import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/theme/app_theme.dart';
import '../providers/settings_provider.dart';

/// Settings screen
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return ListView(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            children: [
              // Animation Speed
              _buildSectionHeader('Playback'),
              _buildCard([
                _buildSpeedSlider(context, settings),
              ]),
              const SizedBox(height: AppTheme.spacingLg),

              // Display Options
              _buildSectionHeader('Display'),
              _buildCard([
                SwitchListTile(
                  title: const Text('Show Move Notation'),
                  subtitle: const Text('Display moves like R, U, R\''),
                  value: settings.showNotation,
                  onChanged: (_) => settings.toggleNotation(),
                  activeColor: AppTheme.primary,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Show Description'),
                  subtitle: const Text('Display move descriptions'),
                  value: settings.showDescription,
                  onChanged: (_) => settings.toggleDescription(),
                  activeColor: AppTheme.primary,
                ),
              ]),
              const SizedBox(height: AppTheme.spacingLg),

              // Premium (Placeholder)
              _buildSectionHeader('Premium'),
              _buildCard([
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.star, color: AppTheme.primary),
                  ),
                  title: const Text('Upgrade to Premium'),
                  subtitle: const Text('Remove ads, unlock themes'),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text(
                      '\$2.99',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  onTap: () {
                    _showPremiumDialog(context);
                  },
                ),
              ]),
              const SizedBox(height: AppTheme.spacingLg),

              // About
              _buildSectionHeader('About'),
              _buildCard([
                const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('Version'),
                  trailing: Text('1.0.0', style: TextStyle(color: AppTheme.textSecondary)),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.bug_report_outlined),
                  title: const Text('Report Issue'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () {
                    // Open issue tracker
                  },
                ),
              ]),
              const SizedBox(height: AppTheme.spacingXl),

              // Ad placeholder
              if (!settings.isPremium) ...[
                Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: const Center(
                    child: Text(
                      '[ Ad Placeholder ]',
                      style: TextStyle(color: AppTheme.textTertiary),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppTheme.spacingSm,
        bottom: AppTheme.spacingSm,
      ),
      child: Text(
        title,
        style: const TextStyle(
          color: AppTheme.textSecondary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildSpeedSlider(BuildContext context, SettingsProvider settings) {
    final speedLabels = {
      0.25: 'Very Slow',
      0.5: 'Slow',
      1.0: 'Normal',
      2.0: 'Fast',
      4.0: 'Very Fast',
    };

    return Padding(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Animation Speed'),
              Text(
                speedLabels[settings.animationSpeed] ??
                    '${settings.animationSpeed}x',
                style: const TextStyle(
                  color: AppTheme.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingSm),
          Slider(
            value: settings.animationSpeed,
            min: 0.25,
            max: 4.0,
            divisions: 15,
            activeColor: AppTheme.primary,
            onChanged: (value) {
              settings.setAnimationSpeed(value);
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Slower',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textTertiary,
                ),
              ),
              Text(
                'Faster',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showPremiumDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Premium Features'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Upgrade to unlock:'),
            SizedBox(height: 12),
            _FeatureItem('Ad-free experience'),
            _FeatureItem('Custom themes'),
            _FeatureItem('Solution history'),
            _FeatureItem('Advanced timer'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Later'),
          ),
          ElevatedButton(
            onPressed: () {
              // TODO: Implement IAP
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Coming soon! In-app purchase not yet configured.'),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
            ),
            child: const Text('Upgrade \$2.99'),
          ),
        ],
      ),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  final String text;

  const _FeatureItem(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: AppTheme.success, size: 18),
          const SizedBox(width: 8),
          Text(text),
        ],
      ),
    );
  }
}
