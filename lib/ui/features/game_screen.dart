import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models.dart';
import '../core/theme.dart';
import '../view_models/app_view_model.dart';
import '../view_models/game_view_model.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  // Goal animation state
  bool _showGoalBanner = false;
  String _animScorerName = '';
  String _animTeamName = '';
  Color _animTeamColor = AppColors.primary;

  Timer? _bannerTimer;

  void _triggerGoalAnimation(String scorerName, String teamName, Color teamColor) {
    _bannerTimer?.cancel();
    
    setState(() {
      _animScorerName = scorerName;
      _animTeamName = teamName;
      _animTeamColor = teamColor;
      _showGoalBanner = true;
    });

    // Hide banner after 3.5 seconds
    _bannerTimer = Timer(const Duration(milliseconds: 3500), () {
      if (mounted) {
        setState(() {
          _showGoalBanner = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    super.dispose();
  }

  void _showEndGameDialog(BuildContext context, GameViewModel gameVM) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      isScrollControlled: true,
      builder: (context) {
        return _EndGameSheet(gameVM: gameVM);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final gameVM = Provider.of<GameViewModel>(context);

    // If game has just ended, show completion sheet automatically if not already shown
    if (gameVM.isGameOver && gameVM.isRunning) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        gameVM.pauseTimer();
      });
    }

    final teamA = gameVM.match.teams[0];
    final teamB = gameVM.match.teams[1];
    final scoreA = gameVM.match.scores[teamA.name] ?? 0;
    final scoreB = gameVM.match.scores[teamB.name] ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(gameVM.tournamentNodeId != null ? 'Tournament Match' : 'Quick Match'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              _showConfirmResetDialog(context, gameVM);
            },
          )
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            // Main layout
            Column(
              children: [
                // Active Scoreboard
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Row(
                    children: [
                      // Team A Card
                      Expanded(
                        child: _buildTeamScoreCard(
                          name: teamA.name,
                          score: scoreA,
                          gradient: AppColors.primaryGradient,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12.0),
                        child: Text(
                          'VS',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      // Team B Card
                      Expanded(
                        child: _buildTeamScoreCard(
                          name: teamB.name,
                          score: scoreB,
                          gradient: AppColors.secondaryGradient,
                        ),
                      ),
                    ],
                  ),
                ),

                // Timer display
                const SizedBox(height: 8),
                _buildTimerWidget(gameVM),
                const SizedBox(height: 8),

                // Controls & End Match
                _buildControlButtons(context, gameVM),
                const SizedBox(height: 12),

                // Player List directly under the scoreboard
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Team A players
                      Expanded(
                        child: _buildPlayerGoalList(context, gameVM, teamA, AppColors.primary),
                      ),
                      const SizedBox(width: 16),
                      // Team B players
                      Expanded(
                        child: _buildPlayerGoalList(context, gameVM, teamB, AppColors.secondary),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Timeline Title
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'MATCH EVENTS TIMELINE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Event Timeline Log list
                Expanded(
                  child: gameVM.match.events.isEmpty
                      ? const Center(
                          child: Text(
                            'No events logged yet.\nTap a player\'s name to record a goal.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textSecondary, height: 1.5, fontSize: 13),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: gameVM.match.events.length,
                          itemBuilder: (context, index) {
                            // Show latest events first
                            final event = gameVM.match.events[gameVM.match.events.length - 1 - index];
                            return _buildTimelineNode(event);
                          },
                        ),
                ),
              ],
            ),

            // Half-Time Auto-Pause Overlay Info Alert
            if (gameVM.isHalfTime)
              Positioned(
                top: 170,
                left: 24,
                right: 24,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.warning.withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, color: AppColors.warning, size: 20),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Half-time auto-paused! Let the players rest. Tap play below to resume for 2nd half.',
                          style: TextStyle(fontSize: 12, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Premier League Goal Animation Overlay
            if (_showGoalBanner)
              Positioned(
                top: 240,
                left: 0,
                right: 0,
                child: _PremierLeagueGoalBanner(
                  scorerName: _animScorerName,
                  teamName: _animTeamName,
                  accentColor: _animTeamColor,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamScoreCard({
    required String name,
    required int score,
    required LinearGradient gradient,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            name,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          ShaderMask(
            shaderCallback: (bounds) => gradient.createShader(bounds),
            child: Text(
              score.toString(),
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerWidget(GameViewModel gameVM) {
    double progress = gameVM.totalDurationSeconds > 0
        ? gameVM.elapsedSeconds / gameVM.totalDurationSeconds
        : 0;

    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: 110,
          height: 110,
          child: CircularProgressIndicator(
            value: 1.0 - progress, // Countdown visual
            strokeWidth: 6,
            backgroundColor: AppColors.surface,
            valueColor: AlwaysStoppedAnimation<Color>(
              gameVM.isRunning ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              gameVM.formattedTime,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 2),
            Text(
              gameVM.isGameOver
                  ? 'FULL TIME'
                  : gameVM.isHalfTime
                      ? 'HALF TIME'
                      : gameVM.elapsedSeconds < (gameVM.totalDurationSeconds / 2)
                          ? '1ST HALF'
                          : '2ND HALF',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
                color: gameVM.isGameOver
                    ? AppColors.danger
                    : gameVM.isHalfTime
                        ? AppColors.warning
                        : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildControlButtons(BuildContext context, GameViewModel gameVM) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (!gameVM.isGameOver) ...[
          // Play/Pause button
          IconButton(
            iconSize: 44,
            padding: EdgeInsets.zero,
            icon: CircleAvatar(
              radius: 22,
              backgroundColor: gameVM.isRunning ? AppColors.danger.withOpacity(0.1) : AppColors.primary.withOpacity(0.1),
              child: Icon(
                gameVM.isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: gameVM.isRunning ? AppColors.danger : AppColors.primary,
                size: 24,
              ),
            ),
            onPressed: () {
              if (gameVM.isRunning) {
                gameVM.pauseTimer();
              } else {
                gameVM.startTimer();
              }
            },
          ),
        ],
        const SizedBox(width: 16),
        // End Match Button (Allows early finish/saving)
        OutlinedButton.icon(
          onPressed: () => _showEndGameDialog(context, gameVM),
          icon: const Icon(Icons.check_circle_outline_rounded, color: AppColors.danger, size: 18),
          label: const Text('END MATCH', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold, fontSize: 12)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: AppColors.danger),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
        ),
      ],
    );
  }

  Widget _buildPlayerGoalList(BuildContext context, GameViewModel gameVM, Team team, Color highlightColor) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
            decoration: BoxDecoration(
              color: highlightColor.withOpacity(0.1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
            ),
            child: const Text(
              'TAP WHO SCORED:',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 120),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: team.players.length,
              itemBuilder: (context, idx) {
                final player = team.players[idx];
                return InkWell(
                  onTap: () {
                    if (!gameVM.isRunning) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please start the match timer to log a goal'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                      return;
                    }
                    // 1. Record Goal
                    gameVM.recordGoal(teamName: team.name, scorerName: player.name);
                    // 2. Trigger animation
                    _triggerGoalAnimation(player.name, team.name, highlightColor);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: AppColors.border, width: 0.5)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            player.name,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(Icons.add_circle_outline_rounded, size: 14, color: highlightColor),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineNode(MatchEvent event) {
    final int min = event.timeInSeconds ~/ 60;
    final int sec = event.timeInSeconds % 60;
    final timeStr = '${min.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              timeStr,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
                fontSize: 10,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.sports_soccer_rounded, color: Colors.white, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.scorerName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Text(
                  event.teamName,
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
                ),
              ],
            ),
          ),
          const Text(
            '+1 GOAL',
            style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 11),
          ),
        ],
      ),
    );
  }

  void _showConfirmResetDialog(BuildContext context, GameViewModel gameVM) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Reset Match?'),
          content: const Text('This will delete all scored goals and reset the timer. Are you sure?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('CANCEL', style: TextStyle(color: Colors.white)),
            ),
            ElevatedButton(
              onPressed: () {
                gameVM.resetTimer();
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
              child: const Text('RESET', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }
}

// --- PREMIER LEAGUE STYLE GOAL BANNER ---
class _PremierLeagueGoalBanner extends StatefulWidget {
  final String scorerName;
  final String teamName;
  final Color accentColor;

  const _PremierLeagueGoalBanner({
    required this.scorerName,
    required this.teamName,
    required this.accentColor,
  });

  @override
  State<_PremierLeagueGoalBanner> createState() => _PremierLeagueGoalBannerState();
}

class _PremierLeagueGoalBannerState extends State<_PremierLeagueGoalBanner> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _slideAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _slideAnimation = Tween<double>(begin: -300.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOutBack,
      ),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOut,
      ),
    );

    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        return Opacity(
          opacity: _opacityAnimation.value,
          child: Transform.translate(
            offset: Offset(_slideAnimation.value, 0.0),
            child: Container(
              height: 70,
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: widget.accentColor.withOpacity(0.3),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Slanted ribbon design (Goal Label)
                  Container(
                    width: 100,
                    decoration: BoxDecoration(
                      color: widget.accentColor,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(8),
                        bottomLeft: Radius.circular(8),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'GOAL!',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  
                  // Scorer Info Ribbon
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF101412), Color(0xFF1E2823)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.only(
                          topRight: Radius.circular(8),
                          bottomRight: Radius.circular(8),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.scorerName.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.teamName.toUpperCase(),
                            style: TextStyle(
                              color: widget.accentColor,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// --- END GAME SHEET ---
class _EndGameSheet extends StatefulWidget {
  final GameViewModel gameVM;

  const _EndGameSheet({required this.gameVM});

  @override
  State<_EndGameSheet> createState() => _EndGameSheetState();
}

class _EndGameSheetState extends State<_EndGameSheet> {
  Player? _selectedMVPPlayer;
  Team? _selectedMVPTeam;

  @override
  void initState() {
    super.initState();
    _suggestMVP();
  }

  void _suggestMVP() {
    final match = widget.gameVM.match;
    
    // Find player with maximum goals in events
    final Map<String, int> playerGoals = {};
    final Map<String, String> playerTeams = {};

    for (final event in match.events) {
      if (event.type == 'goal') {
        final key = '${event.scorerName}##${event.teamName}';
        playerGoals[key] = (playerGoals[key] ?? 0) + 1;
        playerTeams[key] = event.teamName;
      }
    }

    if (playerGoals.isEmpty) {
      // Default to first player
      if (match.teams.isNotEmpty && match.teams[0].players.isNotEmpty) {
        _selectedMVPTeam = match.teams[0];
        _selectedMVPPlayer = match.teams[0].players[0];
      }
      return;
    }

    String? bestKey;
    int maxGoals = -1;
    playerGoals.forEach((key, goals) {
      if (goals > maxGoals) {
        maxGoals = goals;
        bestKey = key;
      }
    });

    if (bestKey != null) {
      final parts = bestKey!.split('##');
      final scorerName = parts[0];
      final teamName = parts[1];

      final team = match.teams.firstWhere((t) => t.name == teamName);
      final player = team.players.firstWhere((p) => p.name == scorerName);

      _selectedMVPTeam = team;
      _selectedMVPPlayer = player;
    }
  }

  @override
  Widget build(BuildContext context) {
    final match = widget.gameVM.match;
    final appVM = Provider.of<AppViewModel>(context, listen: false);

    return Padding(
      padding: EdgeInsets.only(
        left: 24.0,
        right: 24.0,
        top: 24.0,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24.0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Match MVP',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose a player as MVP to record in the history and rankings.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          
          // Players List across both teams
          Container(
            height: 180,
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: match.teams.expand((t) => t.players.map((p) => MapEntry(t, p))).length,
              itemBuilder: (context, index) {
                final list = match.teams.expand((t) => t.players.map((p) => MapEntry(t, p))).toList();
                final team = list[index].key;
                final player = list[index].value;

                bool isSelected = _selectedMVPPlayer == player && _selectedMVPTeam == team;

                return ListTile(
                  title: Text(player.name, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                  subtitle: Text(team.name, style: const TextStyle(fontSize: 11)),
                  trailing: isSelected ? const Icon(Icons.emoji_events_rounded, color: AppColors.primary) : null,
                  dense: true,
                  onTap: () {
                    setState(() {
                      _selectedMVPTeam = team;
                      _selectedMVPPlayer = player;
                    });
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 24),

          // Complete & Save Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _selectedMVPPlayer == null || _selectedMVPTeam == null
                  ? null
                  : () async {
                      // 1. Mark match completed in GameViewModel
                      final completedMatch = widget.gameVM.completeMatch(
                        mvpPlayerName: _selectedMVPPlayer!.name,
                        mvpTeamName: _selectedMVPTeam!.name,
                      );

                      // 2. Add to global AppViewModel
                      await appVM.addMatch(completedMatch);

                      // 3. If tournament match, propagate winner
                      if (widget.gameVM.tournamentNodeId != null) {
                        final teamA = completedMatch.teams[0].name;
                        final teamB = completedMatch.teams[1].name;
                        final scoreA = completedMatch.scores[teamA] ?? 0;
                        final scoreB = completedMatch.scores[teamB] ?? 0;
                        
                        String winner = teamA;
                        if (scoreB > scoreA) {
                          winner = teamB;
                        } else if (scoreA == scoreB) {
                          winner = _selectedMVPTeam!.name;
                        }

                        await appVM.updateTournamentMatchWinner(
                          widget.gameVM.tournamentNodeId!,
                          completedMatch.id,
                          winner,
                        );
                      }

                      // 4. Pop back to dashboard
                      if (context.mounted) {
                        Navigator.of(context).pop(); // pop sheet
                        Navigator.of(context).pop(); // pop game screen
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('SAVE & CLOSE MATCH', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
