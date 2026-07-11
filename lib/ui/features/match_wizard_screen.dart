import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models.dart';
import '../core/theme.dart';
import '../view_models/game_view_model.dart';
import 'game_screen.dart';

class MatchWizardScreen extends StatefulWidget {
  final String? tournamentNodeId;
  final String? prefilledTeamA;
  final String? prefilledTeamB;

  const MatchWizardScreen({
    super.key,
    this.tournamentNodeId,
    this.prefilledTeamA,
    this.prefilledTeamB,
  });

  @override
  State<MatchWizardScreen> createState() => _MatchWizardScreenState();
}

class _MatchWizardScreenState extends State<MatchWizardScreen> {
  int _currentStep = 0;

  // Step 1 State
  int _numTeams = 2;
  int _playersPerTeam = 5;

  // Controllers
  final List<TextEditingController> _teamNameControllers = [];
  final List<List<TextEditingController>> _playerNameControllers = [];
  final TextEditingController _customTimeController = TextEditingController(text: '10');

  // Step 3 Duration State
  int _selectedDurationMinutes = 14; // default preset
  bool _isCustomDuration = false;

  @override
  void initState() {
    super.initState();
    if (widget.prefilledTeamA != null && widget.prefilledTeamB != null) {
      _numTeams = 2;
      _currentStep = 1; // Skip step 1 since teams are fixed by tournament
    }
    _initializeControllers();
  }

  void _initializeControllers() {
    // Clear old controllers
    for (var c in _teamNameControllers) {
      c.dispose();
    }
    for (var list in _playerNameControllers) {
      for (var c in list) {
        c.dispose();
      }
    }
    _teamNameControllers.clear();
    _playerNameControllers.clear();

    // Create new controllers
    for (int i = 0; i < _numTeams; i++) {
      String defaultTeamName = 'Team ${i + 1}';
      if (i == 0 && widget.prefilledTeamA != null) {
        defaultTeamName = widget.prefilledTeamA!;
      } else if (i == 1 && widget.prefilledTeamB != null) {
        defaultTeamName = widget.prefilledTeamB!;
      }

      _teamNameControllers.add(TextEditingController(text: defaultTeamName));
      
      final playerList = <TextEditingController>[];
      for (int j = 0; j < _playersPerTeam; j++) {
        playerList.add(TextEditingController(text: 'Player ${j + 1}'));
      }
      _playerNameControllers.add(playerList);
    }
  }

  @override
  void dispose() {
    for (var c in _teamNameControllers) {
      c.dispose();
    }
    for (var list in _playerNameControllers) {
      for (var c in list) {
        c.dispose();
      }
    }
    _customTimeController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep == 0) {
      // Validate Step 1
      if (_numTeams < 2) {
        _showErrorSnackBar('Teams must be 2 or more');
        return;
      }
      if (_playersPerTeam < 2 || _playersPerTeam > 11) {
        _showErrorSnackBar('Players per team must be between 2 and 11');
        return;
      }
      setState(() {
        _initializeControllers();
        _currentStep = 1;
      });
    } else if (_currentStep == 1) {
      // Validate Step 2: Ensure team names are not empty and unique
      final names = _teamNameControllers.map((c) => c.text.trim()).toList();
      if (names.any((n) => n.isEmpty)) {
        _showErrorSnackBar('All team names must be filled');
        return;
      }
      if (names.toSet().length != names.length) {
        _showErrorSnackBar('Team names must be unique');
        return;
      }

      // Check player names
      for (int i = 0; i < _numTeams; i++) {
        final pNames = _playerNameControllers[i].map((c) => c.text.trim()).toList();
        if (pNames.any((n) => n.isEmpty)) {
          _showErrorSnackBar('All player names must be filled for ${_teamNameControllers[i].text}');
          return;
        }
        if (pNames.toSet().length != pNames.length) {
          _showErrorSnackBar('Player names within a team must be unique');
          return;
        }
      }

      setState(() {
        _currentStep = 2;
      });
    } else if (_currentStep == 2) {
      // Validate Step 3
      int finalTime = _selectedDurationMinutes;
      if (_isCustomDuration) {
        final val = int.tryParse(_customTimeController.text) ?? 0;
        if (val < 2) {
          _showErrorSnackBar('Duration must be at least 6 minutes');
          return;
        }
        finalTime = val;
      }

      _startGame(finalTime);
    }
  }

  void _prevStep() {
    if (_currentStep == 1 && widget.prefilledTeamA != null) {
      // Cannot go back to step 0 if it is a tournament prefilled match
      Navigator.of(context).pop();
      return;
    }
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _startGame(int durationMinutes) {
    // 1. Build List of Teams
    final List<Team> teams = [];
    for (int i = 0; i < _numTeams; i++) {
      final teamName = _teamNameControllers[i].text.trim();
      final players = _playerNameControllers[i].map((c) => Player(name: c.text.trim())).toList();
      teams.add(Team(name: teamName, players: players));
    }

    // 2. Navigate to GameScreen with new GameViewModel
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => ChangeNotifierProvider(
          create: (context) => GameViewModel(
            teams: teams,
            durationMinutes: durationMinutes,
            tournamentNodeId: widget.tournamentNodeId,
          ),
          child: const GameScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.tournamentNodeId != null ? 'Tournament Match Setup' : 'New Match Setup'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: _prevStep,
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Progress Bar
            _buildProgressBar(),
            
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: _buildStepContent(),
              ),
            ),
            
            // Bottom Action buttons
            _buildBottomActions(),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressBar() {
    double progress = (_currentStep + 1) / 3.0;
    return Container(
      height: 4,
      width: double.infinity,
      color: AppColors.surface,
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: progress,
        child: Container(
          decoration: const BoxDecoration(
            gradient: AppColors.primaryGradient,
          ),
        ),
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildStep1();
      case 1:
        return _buildStep2();
      case 2:
        return _buildStep3();
      default:
        return const SizedBox();
    }
  }

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Match Settings',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 8),
        const Text(
          'Define the scale of this match. Teams and roster limits.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 32),
        
        // Number of Teams Selector
        _buildCounterCard(
          title: 'Number of Teams',
          subtitle: 'Flowchart: Must be 2 or more',
          value: _numTeams,
          onIncrement: () => setState(() => _numTeams++),
          onDecrement: () => setState(() {
            if (_numTeams > 2) _numTeams--;
          }),
        ),
        const SizedBox(height: 24),
        
        // Players Per Team Selector
        _buildCounterCard(
          title: 'Players Per Team',
          subtitle: 'Flowchart: 2 to 11 players',
          value: _playersPerTeam,
          onIncrement: () => setState(() {
            if (_playersPerTeam < 11) _playersPerTeam++;
          }),
          onDecrement: () => setState(() {
            if (_playersPerTeam > 2) _playersPerTeam--;
          }),
        ),
      ],
    );
  }

  Widget _buildCounterCard({
    required String title,
    required String subtitle,
    required int value,
    required VoidCallback onIncrement,
    required VoidCallback onDecrement,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
            Row(
              children: [
                _buildRoundButton(icon: Icons.remove, onTap: onDecrement),
                Container(
                  width: 48,
                  alignment: Alignment.center,
                  child: Text(
                    value.toString(),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                _buildRoundButton(icon: Icons.add, onTap: onIncrement),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoundButton({required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
      ),
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Roster Registry',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 8),
        const Text(
          'Fill in the team names and player roster details.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        
        ...List.generate(_numTeams, (teamIdx) {
          return Container(
            margin: const EdgeInsets.only(bottom: 32),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TEAM ${teamIdx + 1}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                
                // Team Name Input
                TextFormField(
                  controller: _teamNameControllers[teamIdx],
                  decoration: const InputDecoration(
                    labelText: 'Team Name',
                    hintText: 'Enter team name',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  enabled: widget.tournamentNodeId == null || teamIdx >= 2 ? true : false, // Don't edit prefilled team names of tournament matches
                ),
                const SizedBox(height: 20),
                const Text(
                  'Players List',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                
                // Players List Inputs
                ...List.generate(_playersPerTeam, (playerIdx) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: TextFormField(
                      controller: _playerNameControllers[teamIdx][playerIdx],
                      decoration: InputDecoration(
                        labelText: 'Player ${playerIdx + 1}',
                        hintText: 'Enter player name',
                        prefixIcon: const Icon(Icons.person_outline_rounded, size: 20, color: AppColors.textSecondary),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Match Duration',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 8),
        const Text(
          'Select the duration of this match. Minimum required is 6 minutes.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 32),
        
        // Preset cards
        _buildDurationPresetCard(
          title: '14 Minutes Match',
          subtitle: '7 minutes per half time',
          durationMinutes: 14,
        ),
        const SizedBox(height: 16),
        _buildDurationPresetCard(
          title: '20 Minutes Match',
          subtitle: '10 minutes per half time',
          durationMinutes: 20,
        ),
        const SizedBox(height: 16),
        
        // Custom preset selection
        Card(
          color: _isCustomDuration ? AppColors.primary.withOpacity(0.05) : AppColors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: _isCustomDuration ? AppColors.primary : AppColors.border,
              width: _isCustomDuration ? 1.5 : 1,
            ),
          ),
          child: InkWell(
            onTap: () {
              setState(() {
                _isCustomDuration = true;
              });
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Custom Match Duration', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          SizedBox(height: 4),
                          Text('Enter custom playtime (>= 6 min)', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                      Radio<bool>(
                        value: true,
                        groupValue: _isCustomDuration,
                        onChanged: (val) {
                          setState(() {
                            _isCustomDuration = true;
                          });
                        },
                        activeColor: AppColors.primary,
                      ),
                    ],
                  ),
                  if (_isCustomDuration) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _customTimeController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Minutes',
                        suffixText: 'mins',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDurationPresetCard({required String title, required String subtitle, required int durationMinutes}) {
    bool isSelected = !_isCustomDuration && _selectedDurationMinutes == durationMinutes;
    return Card(
      color: isSelected ? AppColors.primary.withOpacity(0.05) : AppColors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected ? AppColors.primary : AppColors.border,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedDurationMinutes = durationMinutes;
            _isCustomDuration = false;
          });
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
              Radio<int>(
                value: durationMinutes,
                groupValue: _isCustomDuration ? -1 : _selectedDurationMinutes,
                onChanged: (val) {
                  setState(() {
                    _selectedDurationMinutes = durationMinutes;
                    _isCustomDuration = false;
                  });
                },
                activeColor: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomActions() {
    final bool isFirstStep = _currentStep == 0 || (_currentStep == 1 && widget.prefilledTeamA != null);
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          if (!isFirstStep) ...[
            Expanded(
              child: OutlinedButton(
                onPressed: _prevStep,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: const Text('BACK', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(width: 16),
          ],
          Expanded(
            flex: 2,
            child: Container(
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _nextStep,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  _currentStep == 2 ? 'LAUNCH GAME' : 'CONTINUE',
                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, letterSpacing: 1),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
