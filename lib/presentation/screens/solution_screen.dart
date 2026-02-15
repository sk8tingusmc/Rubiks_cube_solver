import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/theme/app_theme.dart';
import '../../core/constants/cube_colors.dart'; // For FacePosition
import '../../domain/models/move.dart';
import '../providers/cube_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/cube_3d/cube_renderer.dart';
import '../widgets/solution/playback_controls.dart';

/// Screen displaying the solution with animations
class SolutionScreen extends StatefulWidget {
  const SolutionScreen({super.key});

  @override
  State<SolutionScreen> createState() => _SolutionScreenState();
}

class _SolutionScreenState extends State<SolutionScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  Move? _animatingMove;
  bool _isPlayingBackward = false; // Track if animating backward (for double moves)
  int _lastStep = 0;
  FacePosition? _targetFace; // Face to rotate cube view towards
  FacePosition? _nextFaceAfterAnimation; // Face to rotate to after animation completes
  bool _initialFaceSet = false; // Track if we've set the initial face

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    )..addListener(() {
        setState(() {});
      });
    _animationController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          _animatingMove = null;
          // After animation completes, rotate to show the next move's face
          if (_nextFaceAfterAnimation != null) {
            _targetFace = _nextFaceAfterAnimation;
            _nextFaceAfterAnimation = null;
          }
        });
      }
    });

    // Set initial target face to first move's face after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _setInitialFace();
    });
  }

  void _setInitialFace() {
    if (_initialFaceSet) return;
    final cubeProvider = context.read<CubeProvider>();
    final solution = cubeProvider.solution;
    if (solution != null && solution.moveCount > 0) {
      final firstMove = solution.getMoveAt(0);
      if (firstMove != null) {
        setState(() {
          _targetFace = firstMove.face;
          _initialFaceSet = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onStepChanged(int newStep, int oldStep, CubeProvider cubeProvider) {
    if (newStep == oldStep) return;

    // Determine which move to animate
    if (newStep > oldStep && cubeProvider.solution != null) {
      // Moving forward - animate the move at oldStep
      final move = cubeProvider.solution!.getMoveAt(oldStep);
      if (move != null) {
        // Get the NEXT move (after the one we're about to animate)
        final nextMove = cubeProvider.solution!.getMoveAt(newStep);

        // Double moves take longer (180° vs 90°)
        _animationController.duration = move.direction == MoveDirection.double
            ? const Duration(milliseconds: 700)
            : const Duration(milliseconds: 400);

        setState(() {
          _animatingMove = move;
          _isPlayingBackward = false; // Forward direction
          _targetFace = move.face; // Rotate view to show the face being turned
          // After this animation, rotate to show the next move's face
          _nextFaceAfterAnimation = nextMove?.face;
        });
        _animationController.forward(from: 0);
      }
    } else if (newStep < oldStep && cubeProvider.solution != null) {
      // Moving backward - animate reverse of the move at newStep
      final move = cubeProvider.solution!.getMoveAt(newStep);
      if (move != null) {
        // Get the previous move (what we'll be at after going back)
        final prevMove = newStep > 0 ? cubeProvider.solution!.getMoveAt(newStep - 1) : null;

        // Double moves take longer (180° vs 90°)
        _animationController.duration = move.direction == MoveDirection.double
            ? const Duration(milliseconds: 700)
            : const Duration(milliseconds: 400);

        setState(() {
          _animatingMove = move.reversed;
          _isPlayingBackward = true; // Backward direction (for double moves)
          _targetFace = move.face; // Rotate view to show the face being turned
          // After this animation, rotate to show the previous move's face (or stay if at start)
          _nextFaceAfterAnimation = prevMove?.face;
        });
        _animationController.forward(from: 0);
      }
    }
    _lastStep = newStep;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Solution'),
        actions: [
          Consumer<SettingsProvider>(
            builder: (context, settings, _) {
              return PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                onSelected: (value) {
                  switch (value) {
                    case 'toggle_notation':
                      settings.toggleNotation();
                      break;
                    case 'toggle_description':
                      settings.toggleDescription();
                      break;
                    case 'copy_solution':
                      _copySolution(context);
                      break;
                  }
                },
                itemBuilder: (context) => [
                  CheckedPopupMenuItem(
                    value: 'toggle_notation',
                    checked: settings.showNotation,
                    child: const Text('Show Notation'),
                  ),
                  CheckedPopupMenuItem(
                    value: 'toggle_description',
                    checked: settings.showDescription,
                    child: const Text('Show Description'),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'copy_solution',
                    child: Text('Copy Solution'),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: Consumer<CubeProvider>(
        builder: (context, cubeProvider, _) {
          final solution = cubeProvider.solution;

          if (solution == null) {
            return const Center(
              child: Text('No solution available'),
            );
          }

          // Detect step changes and trigger animation
          if (cubeProvider.currentStep != _lastStep) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _onStepChanged(cubeProvider.currentStep, _lastStep, cubeProvider);
            });
          }

          return Column(
            children: [
              // Solution info
              _buildSolutionInfo(solution.moveCount, solution.algorithm),
              // Move list
              const MoveListView(),
              const SizedBox(height: AppTheme.spacingSm),
              // 3D Cube with animation
              Expanded(
                child: Center(
                  child: Consumer<CubeProvider>(
                    builder: (context, cubeProvider, _) {
                      return CubeRenderer(
                        cube: cubeProvider.getCubeAtCurrentStep(),
                        size: 240,
                        animatingMove: _animatingMove,
                        animationProgress: _animationController.value,
                        reverseDoubleMove: _isPlayingBackward,
                        targetFace: _targetFace,
                        solverType: cubeProvider.selectedSolver,
                      );
                    },
                  ),
                ),
              ),
              // Playback controls
              const Padding(
                padding: EdgeInsets.all(AppTheme.spacingMd),
                child: PlaybackControls(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSolutionInfo(int moveCount, String algorithm) {
    return Container(
      margin: const EdgeInsets.all(AppTheme.spacingMd),
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildInfoItem(
            Icons.format_list_numbered,
            '$moveCount moves',
          ),
          Container(
            width: 1,
            height: 30,
            color: AppTheme.border,
          ),
          _buildInfoItem(
            Icons.psychology,
            algorithm,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.primary, size: 20),
        const SizedBox(width: AppTheme.spacingSm),
        Text(
          text,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  void _copySolution(BuildContext context) {
    final solution = context.read<CubeProvider>().solution;
    if (solution != null) {
      // Copy to clipboard would go here
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Solution: ${solution.notation}'),
          action: SnackBarAction(
            label: 'OK',
            onPressed: () {},
          ),
        ),
      );
    }
  }
}
