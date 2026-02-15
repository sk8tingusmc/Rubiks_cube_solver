import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/theme/app_theme.dart';
import '../../core/constants/cube_colors.dart';
import '../../domain/models/cube_model.dart';
import '../../domain/algorithms/all_solvers.dart';
import '../providers/cube_provider.dart';
import '../widgets/cube_net/color_palette.dart';
import '../widgets/cube_net/net_view.dart';
import '../widgets/cube_net/face_grid.dart';
import '../widgets/cube_3d/cube_renderer.dart';
import '../widgets/shared/app_button.dart';
import '../widgets/shared/face_selector.dart';
import 'solution_screen.dart';
import 'camera_scan_screen.dart';

/// Screen for inputting cube colors
class InputScreen extends StatefulWidget {
  const InputScreen({super.key});

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _currentTabIndex = 0;
  FacePosition _currentFacingFace = FacePosition.front;
  FacePosition? _targetFace; // For animating cube to selected face
  FacePosition _selected2DFace = FacePosition.front; // For 2D face selector
  final ScrollController _faceIndicatorController = ScrollController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    setState(() {
      _currentTabIndex = _tabController.index;
    });
  }

  void _scrollToFace(FacePosition face) {
    final index = FacePosition.values.indexOf(face);
    // Center the selected face (80 width per item, center in ~300 width viewport)
    final targetOffset = (index * 80.0 - 110).clamp(0.0, double.infinity);
    _faceIndicatorController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _faceIndicatorController.dispose();
    super.dispose();
  }

  void _handleMenuAction(BuildContext context, String action) async {
    final cubeProvider = context.read<CubeProvider>();

    switch (action) {
      case 'save':
        final name = await _showSaveDialog(context);
        if (name != null && name.isNotEmpty) {
          final success = await cubeProvider.saveCubeState(name: name);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(success ? 'Cube saved as "$name"' : 'Failed to save'),
                backgroundColor: success ? AppTheme.success : AppTheme.error,
              ),
            );
          }
        }
        break;
      case 'load':
        final names = await cubeProvider.getSavedCubeNames();
        if (names.isEmpty) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('No saved cubes found')),
            );
          }
          return;
        }
        if (context.mounted) {
          final selected = await _showLoadDialog(context, names);
          if (selected != null) {
            await cubeProvider.loadCubeState(name: selected);
          }
        }
        break;
      case 'debug':
        cubeProvider.debugPrintFaceletString();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Debug info printed to console (check adb logcat)')),
          );
        }
        break;
      case 'reset':
        cubeProvider.resetCube();
        break;
      case 'scramble':
        cubeProvider.generateScramble();
        break;
    }
  }

  Future<String?> _showSaveDialog(BuildContext context) {
    final controller = TextEditingController(text: 'cube1');
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save Cube'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Name',
            hintText: 'Enter a name for this cube',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<String?> _showLoadDialog(BuildContext context, List<String> names) {
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Load Cube'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: names.length,
            itemBuilder: (context, index) {
              return ListTile(
                title: Text(names[index]),
                onTap: () => Navigator.pop(context, names[index]),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: AppTheme.error),
                  onPressed: () async {
                    await context.read<CubeProvider>().deleteSavedCube(names[index]);
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Deleted "${names[index]}"')),
                      );
                    }
                  },
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Input Cube Colors'),
        actions: [
          IconButton(
            icon: const Icon(Icons.camera_alt),
            tooltip: 'Scan with Camera',
            onPressed: () => _navigateToCameraScan(context),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) => _handleMenuAction(context, value),
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'save',
                child: ListTile(
                  leading: Icon(Icons.save),
                  title: Text('Save Cube'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'load',
                child: ListTile(
                  leading: Icon(Icons.folder_open),
                  title: Text('Load Cube'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'debug',
                child: ListTile(
                  leading: Icon(Icons.bug_report),
                  title: Text('Debug Facelet'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'reset',
                child: ListTile(
                  leading: Icon(Icons.refresh),
                  title: Text('Reset'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'scramble',
                child: ListTile(
                  leading: Icon(Icons.shuffle),
                  title: Text('Random Scramble'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '2D Preview'),
            Tab(text: '3D Preview'),
          ],
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textSecondary,
          indicatorColor: AppTheme.primary,
        ),
      ),
      body: Consumer<CubeProvider>(
        builder: (context, cubeProvider, _) {
          return Column(
            children: [
              // Tab content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  // Disable swipe on 3D tab to allow cube rotation
                  physics: _currentTabIndex == 1
                      ? const NeverScrollableScrollPhysics()
                      : const AlwaysScrollableScrollPhysics(),
                  children: [
                    // 2D Preview View
                    _build2DPreview(cubeProvider),
                    // 3D Preview
                    _build3DPreview(cubeProvider),
                  ],
                ),
              ),
              // Color palette (always visible)
              Container(
                color: AppTheme.background,
                padding: const EdgeInsets.all(AppTheme.spacingMd),
                child: Column(
                  children: [
                    ColorPalette(
                      selectedColor: cubeProvider.selectedColor,
                      onColorSelected: cubeProvider.selectColor,
                    ),
                    const SizedBox(height: AppTheme.spacingMd),
                    // Validation status
                    _buildValidationStatus(cubeProvider),
                    const SizedBox(height: AppTheme.spacingMd),
                    // Algorithm selector and Solve button
                    Row(
                      children: [
                        // Algorithm selector button
                        Expanded(
                          child: _buildAlgorithmSelector(context, cubeProvider),
                        ),
                        const SizedBox(width: AppTheme.spacingSm),
                        // Solve button
                        Expanded(
                          flex: 2,
                          child: PrimaryButton(
                            text: 'Solve',
                            icon: Icons.lightbulb_outline,
                            isLoading: cubeProvider.isSolving,
                            onPressed: cubeProvider.canSolve
                                ? () => _onSolve(context, cubeProvider)
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _build2DPreview(CubeProvider cubeProvider) {
    return Column(
      children: [
        // Face selector banner (same style as 3D)
        Padding(
          padding: const EdgeInsets.all(AppTheme.spacingSm),
          child: FaceSelector(
            selectedFace: _selected2DFace,
            onFaceSelected: (face) {
              setState(() => _selected2DFace = face);
            },
          ),
        ),
        // Main content
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            child: Center(
              child: Column(
                children: [
                  const Text(
                    'Tap squares to add stickers with selected color',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: AppTheme.spacingMd),
                  // Selected face grid
                  FaceGrid(
                    cube: cubeProvider.cube,
                    face: _selected2DFace,
                    size: 200,
                    showLabel: true,
                    solverType: cubeProvider.selectedSolver,
                    onStickerTap: (row, col) {
                      cubeProvider.paintAt(_selected2DFace, row, col);
                    },
                  ),
                  const SizedBox(height: AppTheme.spacingMd),
                  // Mini preview of all faces
                  _buildMiniPreview(cubeProvider),
                  const SizedBox(height: AppTheme.spacingMd),
                  // Color counts display
                  _buildColorCounts(cubeProvider),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMiniPreview(CubeProvider cubeProvider) {
    return Wrap(
      spacing: AppTheme.spacingSm,
      runSpacing: AppTheme.spacingSm,
      alignment: WrapAlignment.center,
      children: FacePosition.values.map((face) {
        final isSelected = face == _selected2DFace;
        return GestureDetector(
          onTap: () => setState(() => _selected2DFace = face),
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              border: Border.all(
                color: isSelected ? AppTheme.primary : Colors.transparent,
                width: 2,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: FacePreview(
              cube: cubeProvider.cube,
              face: face,
              size: 40,
              solverType: cubeProvider.selectedSolver,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _build3DPreview(CubeProvider cubeProvider) {
    return Column(
      children: [
        // Face selector banner (same style as 2D, clickable to rotate cube)
        Padding(
          padding: const EdgeInsets.all(AppTheme.spacingSm),
          child: FaceSelector(
            selectedFace: _currentFacingFace,
            scrollController: _faceIndicatorController,
            onFaceSelected: (face) {
              // When user clicks a face, animate the cube to show that face
              setState(() {
                _targetFace = face;
                _currentFacingFace = face;
              });
            },
          ),
        ),
        // Main content
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            child: Center(
              child: Column(
                children: [
                  const Text(
                    'Tap squares to add stickers with selected color',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: AppTheme.spacingXs),
                  const Text(
                    'Drag to rotate cube',
                    style: TextStyle(color: AppTheme.textTertiary, fontSize: 12),
                  ),
                  const SizedBox(height: AppTheme.spacingMd),
                  // 3D cube - tap to place stickers, rotates to selected face
                  CubeRenderer(
                    cube: cubeProvider.cube,
                    size: 220, // Incrementally larger - tell me when it matches 2D
                    targetFace: _targetFace,
                    solverType: cubeProvider.selectedSolver,
                    onStickerTap: (face, row, col) {
                      cubeProvider.paintAt(face, row, col);
                    },
                    onFacingFaceChanged: (face) {
                      if (face != _currentFacingFace) {
                        setState(() {
                          _currentFacingFace = face;
                          _targetFace = null; // Clear target after rotation completes
                        });
                        _scrollToFace(face);
                      }
                    },
                  ),
                  const SizedBox(height: AppTheme.spacingMd),
                  // Mini preview of all faces (same as 2D)
                  _build3DMiniPreview(cubeProvider),
                  const SizedBox(height: AppTheme.spacingMd),
                  // Color counts
                  _buildColorCounts(cubeProvider),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _build3DMiniPreview(CubeProvider cubeProvider) {
    return Wrap(
      spacing: AppTheme.spacingSm,
      runSpacing: AppTheme.spacingSm,
      alignment: WrapAlignment.center,
      children: FacePosition.values.map((face) {
        final isSelected = face == _currentFacingFace;
        return GestureDetector(
          onTap: () {
            setState(() {
              _targetFace = face;
              _currentFacingFace = face;
            });
            _scrollToFace(face);
          },
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              border: Border.all(
                color: isSelected ? AppTheme.primary : Colors.transparent,
                width: 2,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: FacePreview(
              cube: cubeProvider.cube,
              face: face,
              size: 40,
              solverType: cubeProvider.selectedSolver,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildColorCounts(CubeProvider cubeProvider) {
    final counts = cubeProvider.cube.colorCounts;
    final expectedCount = 9; // For 3x3

    return Wrap(
      spacing: AppTheme.spacingSm,
      runSpacing: AppTheme.spacingSm,
      alignment: WrapAlignment.center,
      children: CubeColor.values.map((color) {
        final count = counts[color] ?? 0;
        final isValid = count == expectedCount;

        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spacingSm,
            vertical: AppTheme.spacingXs,
          ),
          decoration: BoxDecoration(
            color: color.color,
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            border: Border.all(
              color: isValid ? Colors.green : Colors.red,
              width: 2,
            ),
          ),
          child: Text(
            '$count/9',
            style: TextStyle(
              color: color == CubeColor.white || color == CubeColor.yellow
                  ? Colors.black
                  : Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildValidationStatus(CubeProvider cubeProvider) {
    if (!cubeProvider.cube.hasValidColorCounts) {
      return Container(
        padding: const EdgeInsets.all(AppTheme.spacingSm),
        decoration: BoxDecoration(
          color: AppTheme.warning.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.warning, color: AppTheme.warning, size: 18),
            SizedBox(width: AppTheme.spacingSm),
            Text(
              'Each color needs exactly 9 stickers',
              style: TextStyle(color: AppTheme.warning, fontSize: 13),
            ),
          ],
        ),
      );
    }

    if (cubeProvider.solveError != null) {
      return Container(
        padding: const EdgeInsets.all(AppTheme.spacingSm),
        decoration: BoxDecoration(
          color: AppTheme.error.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error, color: AppTheme.error, size: 18),
            const SizedBox(width: AppTheme.spacingSm),
            Flexible(
              child: Text(
                cubeProvider.solveError!,
                style: const TextStyle(color: AppTheme.error, fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingSm),
      decoration: BoxDecoration(
        color: AppTheme.success.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle, color: AppTheme.success, size: 18),
          SizedBox(width: AppTheme.spacingSm),
          Text(
            'Ready to solve!',
            style: TextStyle(color: AppTheme.success, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildAlgorithmSelector(BuildContext context, CubeProvider cubeProvider) {
    return OutlinedButton(
      onPressed: () => _showAlgorithmPicker(context, cubeProvider),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spacingMd,
          vertical: AppTheme.spacingMd,
        ),
        side: const BorderSide(color: AppTheme.primary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.tune, size: 18, color: AppTheme.primary),
          const SizedBox(width: AppTheme.spacingXs),
          Flexible(
            child: Text(
              cubeProvider.selectedSolver.displayName,
              style: const TextStyle(color: AppTheme.primary, fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Icon(Icons.arrow_drop_down, color: AppTheme.primary),
        ],
      ),
    );
  }

  void _showAlgorithmPicker(BuildContext context, CubeProvider cubeProvider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusLg)),
      ),
      builder: (context) {
        return _AlgorithmPickerContent(cubeProvider: cubeProvider);
      },
    );
  }
}

/// Stateful widget for algorithm picker to handle async move count loading
class _AlgorithmPickerContent extends StatefulWidget {
  final CubeProvider cubeProvider;

  const _AlgorithmPickerContent({required this.cubeProvider});

  @override
  State<_AlgorithmPickerContent> createState() => _AlgorithmPickerContentState();
}

class _AlgorithmPickerContentState extends State<_AlgorithmPickerContent> {
  Map<SolverType, int?>? _moveCounts;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMoveCounts();
  }

  Future<void> _loadMoveCounts() async {
    try {
      final counts = await SolverFactory.previewMoveCounts(widget.cubeProvider.cube);
      if (mounted) {
        setState(() {
          _moveCounts = counts;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _moveCounts = null;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(AppTheme.spacingMd),
            child: Text(
              'Select Algorithm',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: SolverType.values.length,
              itemBuilder: (context, index) {
                final solver = SolverType.values[index];
                final isSelected = solver == widget.cubeProvider.selectedSolver;
                final moveCount = _moveCounts?[solver];

                // Build subtitle with description and move counts
                String subtitle = '${solver.description} (${solver.moveRange} moves)';
                if (!_isLoading && moveCount != null) {
                  subtitle += '\nThis cube: $moveCount moves';
                } else if (!_isLoading) {
                  subtitle += '\nThis cube: N/A';
                } else {
                  subtitle += '\nCalculating...';
                }

                return ListTile(
                  leading: Icon(
                    isSelected ? Icons.check_circle : Icons.circle_outlined,
                    color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
                  ),
                  title: Text(
                    solver.displayName,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  isThreeLine: true,
                  onTap: () {
                    widget.cubeProvider.selectSolver(solver);
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// Extension methods for _InputScreenState (moved outside the nested class)
extension _InputScreenStateExtensions on _InputScreenState {
  Future<void> _onSolve(BuildContext context, CubeProvider cubeProvider) async {
    await cubeProvider.solveCube();

    if (cubeProvider.hasSolution && context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SolutionScreen()),
      );
    }
  }

  Future<void> _navigateToCameraScan(BuildContext context) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CameraScanScreen()),
    );

    // If scanning was completed, cube is already updated via provider
    if (result == true && mounted) {
      // Optionally show a success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cube colors scanned successfully!'),
          backgroundColor: AppTheme.success,
        ),
      );
    }
  }
}
