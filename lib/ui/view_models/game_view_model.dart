import 'dart:async';
import 'package:flutter/material.dart';
import '../../data/models.dart';

class GameViewModel extends ChangeNotifier {
  late MatchLog _match;
  MatchLog get match => _match;

  // Timer states
  Timer? _timer;
  int _elapsedSeconds = 0;
  int get elapsedSeconds => _elapsedSeconds;
  
  int _totalDurationSeconds = 0;
  int get totalDurationSeconds => _totalDurationSeconds;

  bool _isRunning = false;
  bool get isRunning => _isRunning;

  bool _hasPausedForHalfTime = false;
  bool get hasPausedForHalfTime => _hasPausedForHalfTime;

  bool get isHalfTime => _elapsedSeconds == (_totalDurationSeconds ~/ 2) && _hasPausedForHalfTime && !_isRunning;

  // For linking with tournament
  final String? tournamentNodeId;

  GameViewModel({
    required List<Team> teams,
    required int durationMinutes,
    this.tournamentNodeId,
  }) {
    _totalDurationSeconds = durationMinutes * 60;
    
    // Initialize scores map
    final Map<String, int> initialScores = {};
    for (final team in teams) {
      initialScores[team.name] = 0;
    }

    _match = MatchLog(
      id: 'match_${DateTime.now().millisecondsSinceEpoch}',
      date: DateTime.now().toIso8601String(),
      teams: teams,
      playTimeMinutes: durationMinutes,
      events: [],
      scores: initialScores,
      status: 'in_progress',
    );
  }

  void startTimer() {
    if (_isRunning) return;
    _isRunning = true;
    notifyListeners();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_elapsedSeconds >= _totalDurationSeconds) {
        pauseTimer();
        // Match finished
        notifyListeners();
      } else {
        _elapsedSeconds++;
        
        // Auto-pause at exactly half-time
        final halfTime = _totalDurationSeconds ~/ 2;
        if (_elapsedSeconds == halfTime && !_hasPausedForHalfTime) {
          _hasPausedForHalfTime = true;
          pauseTimer();
        }
        
        notifyListeners();
      }
    });
  }

  void pauseTimer() {
    if (!_isRunning) return;
    _isRunning = false;
    _timer?.cancel();
    _timer = null;
    notifyListeners();
  }

  void resetTimer() {
    pauseTimer();
    _elapsedSeconds = 0;
    _hasPausedForHalfTime = false;
    notifyListeners();
  }

  // Record a goal event
  void recordGoal({required String teamName, required String scorerName}) {
    // 1. Create event
    final event = MatchEvent(
      type: 'goal',
      timeInSeconds: _elapsedSeconds,
      scorerName: scorerName,
      teamName: teamName,
    );

    // 2. Update match scores
    final currentScore = _match.scores[teamName] ?? 0;
    final updatedScores = Map<String, int>.from(_match.scores);
    updatedScores[teamName] = currentScore + 1;

    // 3. Update player goals count in teams list
    final updatedTeams = _match.teams.map((team) {
      if (team.name == teamName) {
        final updatedPlayers = team.players.map((player) {
          if (player.name == scorerName) {
            return player.copyWith(goals: player.goals + 1);
          }
          return player;
        }).toList();
        return team.copyWith(players: updatedPlayers);
      }
      return team;
    }).toList();

    // 4. Update match object
    final updatedEvents = List<MatchEvent>.from(_match.events)..add(event);

    _match = _match.copyWith(
      scores: updatedScores,
      events: updatedEvents,
      teams: updatedTeams,
    );

    notifyListeners();
  }

  // Select MVP and complete the match
  MatchLog completeMatch({required String mvpPlayerName, required String mvpTeamName}) {
    pauseTimer();
    _match = _match.copyWith(
      mvpPlayerName: mvpPlayerName,
      mvpTeamName: mvpTeamName,
      status: 'completed',
    );
    notifyListeners();
    return _match;
  }

  String get formattedTime {
    final int minutes = (_totalDurationSeconds - _elapsedSeconds) ~/ 60;
    final int seconds = (_totalDurationSeconds - _elapsedSeconds) % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  bool get isGameOver => _elapsedSeconds >= _totalDurationSeconds;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
