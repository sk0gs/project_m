import 'package:flutter/material.dart';
import '../../data/models.dart';
import '../../data/local_storage.dart';

class AppViewModel extends ChangeNotifier {
  final LocalStorageService _storage = LocalStorageService();

  List<MatchLog> _matches = [];
  List<MatchLog> get matches => _matches;

  List<TournamentNode> _tournamentNodes = [];
  List<TournamentNode> get tournamentNodes => _tournamentNodes;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  AppViewModel() {
    loadAllData();
  }

  Future<void> loadAllData() async {
    _isLoading = true;
    notifyListeners();

    try {
      _matches = await _storage.getMatchLogs();
      _tournamentNodes = await _storage.getTournamentNodes();
    } catch (e) {
      print('Error loading data in AppViewModel: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Add/Update match log
  Future<void> addMatch(MatchLog match) async {
    await _storage.saveMatchLog(match);
    await loadAllData();
  }

  // Compute Rankings: total matches, wins, losses, draws, goals scored
  List<TeamRanking> get rankings {
    final Map<String, TeamStats> statsMap = {};

    for (final match in _matches) {
      if (match.status != 'completed') continue;

      for (final team in match.teams) {
        statsMap.putIfAbsent(team.name, () => TeamStats(name: team.name));
      }

      if (match.teams.length == 2) {
        final teamA = match.teams[0].name;
        final teamB = match.teams[1].name;
        final scoreA = match.scores[teamA] ?? 0;
        final scoreB = match.scores[teamB] ?? 0;

        final statsA = statsMap[teamA]!;
        final statsB = statsMap[teamB]!;

        statsA.matchesPlayed++;
        statsB.matchesPlayed++;
        statsA.goalsFor += scoreA;
        statsB.goalsFor += scoreB;
        statsA.goalsAgainst += scoreB;
        statsB.goalsAgainst += scoreA;

        if (scoreA > scoreB) {
          statsA.wins++;
          statsB.losses++;
        } else if (scoreB > scoreA) {
          statsB.wins++;
          statsA.losses++;
        } else {
          statsA.draws++;
          statsB.draws++;
        }
      }
    }

    final list = statsMap.values.map((s) => TeamRanking(
      name: s.name,
      played: s.matchesPlayed,
      wins: s.wins,
      losses: s.losses,
      draws: s.draws,
      goalsFor: s.goalsFor,
      points: s.wins * 3 + s.draws,
    )).toList();

    // Sort by points, then goal difference (goalsFor - goalsAgainst isn't tracked but we can sort by points then goalsFor)
    list.sort((a, b) {
      if (b.points != a.points) return b.points.compareTo(a.points);
      return b.goalsFor.compareTo(a.goalsFor);
    });

    return list;
  }

  // Get MVP Leaderboard: players sorted by total goals
  List<PlayerMVPStats> get mvpLeaderboard {
    final Map<String, PlayerMVPStats> playerStats = {};

    for (final match in _matches) {
      if (match.status != 'completed') continue;

      for (final team in match.teams) {
        for (final player in team.players) {
          final uniqueKey = '${player.name} (${team.name})';
          playerStats.putIfAbsent(uniqueKey, () => PlayerMVPStats(
            playerName: player.name,
            teamName: team.name,
            goals: 0,
            mvpCount: 0,
          ));

          // Sum goals from match events
          final goalsInMatch = match.events
              .where((e) => e.type == 'goal' && e.scorerName == player.name && e.teamName == team.name)
              .length;

          final stats = playerStats[uniqueKey]!;
          stats.goals += goalsInMatch;

          // Check if this player was MVP of the match
          if (match.mvpPlayerName == player.name && match.mvpTeamName == team.name) {
            stats.mvpCount++;
          }
        }
      }
    }

    final list = playerStats.values.where((p) => p.goals > 0 || p.mvpCount > 0).toList();
    list.sort((a, b) {
      if (b.mvpCount != a.mvpCount) return b.mvpCount.compareTo(a.mvpCount);
      return b.goals.compareTo(a.goals);
    });

    return list;
  }

  // --- Tournament Bracket Generator (Round of 16) ---
  Future<void> initializeTournament(List<String> teamNames) async {
    _isLoading = true;
    notifyListeners();

    // Ensure we have exactly 16 teams. Fill defaults if less.
    final List<String> finalTeams = List.from(teamNames);
    while (finalTeams.length < 16) {
      finalTeams.add('Team ${finalTeams.length + 1}');
    }

    final List<TournamentNode> nodes = [];

    // Round of 16 (8 nodes)
    for (int i = 0; i < 8; i++) {
      nodes.add(TournamentNode(
        id: 'R16_${i + 1}',
        stage: 'Round of 16',
        teamAName: finalTeams[i * 2],
        teamBName: finalTeams[i * 2 + 1],
        nextNodeId: 'QF_${(i / 2).floor() + 1}',
      ));
    }

    // Quarter-Finals (4 nodes)
    for (int i = 0; i < 4; i++) {
      nodes.add(TournamentNode(
        id: 'QF_${i + 1}',
        stage: 'Quarter-Finals',
        nextNodeId: 'SF_${(i / 2).floor() + 1}',
      ));
    }

    // Semi-Finals (2 nodes)
    for (int i = 0; i < 2; i++) {
      nodes.add(TournamentNode(
        id: 'SF_${i + 1}',
        stage: 'Semi-Finals',
        nextNodeId: 'F_1',
      ));
    }

    // Final (1 node)
    nodes.add(TournamentNode(
      id: 'F_1',
      stage: 'Final',
    ));

    _tournamentNodes = nodes;
    await _storage.saveTournamentNodes(nodes);
    _isLoading = false;
    notifyListeners();
  }

  Future<void> updateTournamentMatchWinner(String nodeId, String matchLogId, String winnerName) async {
    final nodeIndex = _tournamentNodes.indexWhere((n) => n.id == nodeId);
    if (nodeIndex == -1) return;

    final currentNode = _tournamentNodes[nodeIndex];
    final updatedNode = currentNode.copyWith(
      matchLogId: matchLogId,
      winnerTeamName: winnerName,
    );

    _tournamentNodes[nodeIndex] = updatedNode;

    // Propagate to the next node if it exists
    if (currentNode.nextNodeId != null) {
      final nextNodeId = currentNode.nextNodeId!;
      final nextNodeIndex = _tournamentNodes.indexWhere((n) => n.id == nextNodeId);

      if (nextNodeIndex != -1) {
        final nextNode = _tournamentNodes[nextNodeIndex];
        
        // Determine whether to place in Team A or Team B
        // e.g., if coming from R16_1, it goes to QF_1 Team A. If R16_2, QF_1 Team B.
        // Let's determine based on the node's position:
        // Round of 16 -> Quarters:
        // R16_1, R16_3, R16_5, R16_7 are "even" indices relative to next node, go to Team A
        // R16_2, R16_4, R16_6, R16_8 are "odd", go to Team B
        
        final isEvenSourceNode = _isEvenSource(currentNode.id);

        final updatedNextNode = nextNode.copyWith(
          teamAName: isEvenSourceNode ? winnerName : nextNode.teamAName,
          teamBName: !isEvenSourceNode ? winnerName : nextNode.teamBName,
        );

        _tournamentNodes[nextNodeIndex] = updatedNextNode;
      }
    }

    await _storage.saveTournamentNodes(_tournamentNodes);
    notifyListeners();
  }

  bool _isEvenSource(String nodeId) {
    // Node IDs are like R16_1, QF_1, SF_1.
    // Parse the index.
    final parts = nodeId.split('_');
    if (parts.length < 2) return true;
    final index = int.tryParse(parts[1]) ?? 1;
    return index % 2 != 0; // 1, 3, 5, 7 are "odd" math numbers, representing even placements (Team A)
  }



  Future<void> clearTournamentData() async {
    await _storage.clearTournament();
    _tournamentNodes = [];
    notifyListeners();
  }
}

// Stats helper classes
class TeamStats {
  final String name;
  int matchesPlayed = 0;
  int wins = 0;
  int losses = 0;
  int draws = 0;
  int goalsFor = 0;
  int goalsAgainst = 0;

  TeamStats({required this.name});
}

class TeamRanking {
  final String name;
  final int played;
  final int wins;
  final int losses;
  final int draws;
  final int goalsFor;
  final int points;

  TeamRanking({
    required this.name,
    required this.played,
    required this.wins,
    required this.losses,
    required this.draws,
    required this.goalsFor,
    required this.points,
  });
}

class PlayerMVPStats {
  final String playerName;
  final String teamName;
  int goals;
  int mvpCount;

  PlayerMVPStats({
    required this.playerName,
    required this.teamName,
    required this.goals,
    required this.mvpCount,
  });
}
