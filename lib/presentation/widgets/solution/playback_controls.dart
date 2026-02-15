import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_theme.dart';
import '../../providers/cube_provider.dart';
import '../../providers/settings_provider.dart';

/// Playback controls for solution animation
class PlaybackControls extends StatefulWidget {
  const PlaybackControls({super.key});

  @override
  State<PlaybackControls> createState() => _PlaybackControlsState();
}

class _PlaybackControlsState extends State<PlaybackControls> {
  Timer? _playTimer;

  @override
  void dispose() {
    _playTimer?.cancel();
    super.dispose();
  }

  void _startAutoPlay(CubeProvider cubeProvider, SettingsProvider settings) {
    _playTimer?.cancel();
    _playTimer = Timer.periodic(settings.moveDuration, (_) {
      if (cubeProvider.isAtEnd) {
        cubeProvider.stopPlay();
        _playTimer?.cancel();
      } else {
        cubeProvider.nextStep();
      }
    });
  }

  void _stopAutoPlay() {
    _playTimer?.cancel();
    _playTimer = null;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<CubeProvider, SettingsProvider>(
      builder: (context, cubeProvider, settings, _) {
        final solution = cubeProvider.solution;
        if (solution == null) return const SizedBox.shrink();

        // Handle auto-play state changes
        if (cubeProvider.isPlaying && _playTimer == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _startAutoPlay(cubeProvider, settings);
          });
        } else if (!cubeProvider.isPlaying && _playTimer != null) {
          _stopAutoPlay();
        }

        return Container(
          padding: const EdgeInsets.all(AppTheme.spacingMd),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Progress bar
              _buildProgressBar(cubeProvider),
              const SizedBox(height: AppTheme.spacingMd),
              // Move display
              _buildMoveDisplay(cubeProvider, settings),
              const SizedBox(height: AppTheme.spacingMd),
              // Control buttons
              _buildControlButtons(cubeProvider),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProgressBar(CubeProvider cubeProvider) {
    final total = cubeProvider.totalSteps;
    final current = cubeProvider.currentStep;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Step $current of $total',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
              ),
            ),
            Text(
              total > 0 ? '${((current / total) * 100).toStringAsFixed(0)}%' : '0%',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingSm),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 8,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
          ),
          child: Slider(
            value: current.toDouble(),
            min: 0,
            max: total.toDouble(),
            divisions: total > 0 ? total : 1,
            activeColor: AppTheme.primary,
            inactiveColor: AppTheme.border,
            onChanged: (value) {
              cubeProvider.goToStep(value.round());
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMoveDisplay(CubeProvider cubeProvider, SettingsProvider settings) {
    final move = cubeProvider.currentMove;

    if (move == null && cubeProvider.isAtEnd) {
      return Container(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        decoration: BoxDecoration(
          color: AppTheme.success.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, color: AppTheme.success),
            SizedBox(width: AppTheme.spacingSm),
            Text(
              'Cube Solved!',
              style: TextStyle(
                color: AppTheme.success,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    if (move == null) {
      return const Text(
        'Tap play to start',
        style: TextStyle(color: AppTheme.textSecondary),
      );
    }

    return Column(
      children: [
        if (settings.showNotation)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spacingLg,
              vertical: AppTheme.spacingSm,
            ),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Text(
              move.notation,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
                fontFamily: 'monospace',
              ),
            ),
          ),
        if (settings.showNotation && settings.showDescription)
          const SizedBox(height: AppTheme.spacingSm),
        if (settings.showDescription)
          Text(
            move.description,
            style: const TextStyle(
              fontSize: 16,
              color: AppTheme.textSecondary,
            ),
          ),
      ],
    );
  }

  Widget _buildControlButtons(CubeProvider cubeProvider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // First step
        IconButton(
          onPressed: cubeProvider.isAtStart
              ? null
              : () => cubeProvider.goToStep(0),
          icon: const Icon(Icons.skip_previous),
          iconSize: 32,
          color: AppTheme.textPrimary,
          disabledColor: AppTheme.textTertiary,
        ),
        // Previous step
        IconButton(
          onPressed: cubeProvider.isAtStart
              ? null
              : cubeProvider.previousStep,
          icon: const Icon(Icons.navigate_before),
          iconSize: 32,
          color: AppTheme.textPrimary,
          disabledColor: AppTheme.textTertiary,
        ),
        const SizedBox(width: AppTheme.spacingMd),
        // Play/Pause
        Container(
          decoration: BoxDecoration(
            color: AppTheme.primary,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            onPressed: cubeProvider.isAtEnd
                ? () => cubeProvider.goToStep(0)
                : cubeProvider.togglePlay,
            icon: Icon(
              cubeProvider.isAtEnd
                  ? Icons.replay
                  : cubeProvider.isPlaying
                      ? Icons.pause
                      : Icons.play_arrow,
            ),
            iconSize: 40,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: AppTheme.spacingMd),
        // Next step
        IconButton(
          onPressed: cubeProvider.isAtEnd
              ? null
              : cubeProvider.nextStep,
          icon: const Icon(Icons.navigate_next),
          iconSize: 32,
          color: AppTheme.textPrimary,
          disabledColor: AppTheme.textTertiary,
        ),
        // Last step
        IconButton(
          onPressed: cubeProvider.isAtEnd
              ? null
              : () => cubeProvider.goToStep(cubeProvider.totalSteps),
          icon: const Icon(Icons.skip_next),
          iconSize: 32,
          color: AppTheme.textPrimary,
          disabledColor: AppTheme.textTertiary,
        ),
      ],
    );
  }
}

/// Compact move list view
class MoveListView extends StatelessWidget {
  const MoveListView({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<CubeProvider>(
      builder: (context, cubeProvider, _) {
        final solution = cubeProvider.solution;
        if (solution == null) return const SizedBox.shrink();

        return Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingMd),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: solution.moveCount,
            itemBuilder: (context, index) {
              final move = solution.moves[index];
              final isCurrent = index == cubeProvider.currentStep;
              final isPast = index < cubeProvider.currentStep;

              return GestureDetector(
                onTap: () => cubeProvider.goToStep(index),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isCurrent
                        ? AppTheme.primary
                        : isPast
                            ? AppTheme.success.withValues(alpha: 0.3)
                            : AppTheme.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    border: Border.all(
                      color: isCurrent ? AppTheme.primary : AppTheme.border,
                    ),
                  ),
                  child: Text(
                    move.notation,
                    style: TextStyle(
                      color: isCurrent ? Colors.white : AppTheme.textPrimary,
                      fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
