import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tester_app/data/models.dart';
import 'package:tester_app/ui/view_models/app_view_model.dart';
import 'package:tester_app/ui/view_models/game_view_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  
  group('GameViewModel Tests', () {
    test('Initialization with teams, duration and initial state', () {
      final teams = [
        Team(name: 'Team A', players: [Player(name: 'P1'), Player(name: 'P2')]),
        Team(name: 'Team B', players: [Player(name: 'P3'), Player(name: 'P4')]),
      ];
      final vm = GameViewModel(teams: teams, durationMinutes: 14);

      expect(vm.match.teams.length, 2);
      expect(vm.match.status, 'in_progress');
      expect(vm.match.scores['Team A'], 0);
      expect(vm.match.scores['Team B'], 0);
      expect(vm.totalDurationSeconds, 14 * 60);
      expect(vm.elapsedSeconds, 0);
      expect(vm.isRunning, false);
      expect(vm.isGameOver, false);
    });

    test('Goal recording updates scores and events list', () {
      final teams = [
        Team(name: 'Team A', players: [Player(name: 'P1')]),
        Team(name: 'Team B', players: [Player(name: 'P2')]),
      ];
      final vm = GameViewModel(teams: teams, durationMinutes: 10);

      // Record goal
      vm.recordGoal(teamName: 'Team A', scorerName: 'P1');

      expect(vm.match.scores['Team A'], 1);
      expect(vm.match.scores['Team B'], 0);
      expect(vm.match.events.length, 1);
      expect(vm.match.events.first.scorerName, 'P1');
      expect(vm.match.events.first.teamName, 'Team A');
    });

    test('Match completion saves MVP and updates status', () {
      final teams = [
        Team(name: 'Team A', players: [Player(name: 'P1')]),
        Team(name: 'Team B', players: [Player(name: 'P2')]),
      ];
      final vm = GameViewModel(teams: teams, durationMinutes: 10);

      vm.recordGoal(teamName: 'Team A', scorerName: 'P1');
      final completedMatch = vm.completeMatch(mvpPlayerName: 'P1', mvpTeamName: 'Team A');

      expect(completedMatch.status, 'completed');
      expect(completedMatch.mvpPlayerName, 'P1');
      expect(completedMatch.mvpTeamName, 'Team A');
    });
  });

  group('AppViewModel Stands & Tournament Tests', () {
    test('Tournament bracket generator initializes 15 nodes for 16 teams', () async {
      // SharedPreferences is mocked in flutter tests by default
      final appVM = AppViewModel();
      
      final teamNames = List.generate(16, (i) => 'Team ${i + 1}');
      await appVM.initializeTournament(teamNames);

      expect(appVM.tournamentNodes.length, 15); // 8 R16 + 4 QF + 2 SF + 1 F = 15
      
      final r16Nodes = appVM.tournamentNodes.where((n) => n.stage == 'Round of 16').toList();
      expect(r16Nodes.length, 8);
      expect(r16Nodes.first.teamAName, 'Team 1');
      expect(r16Nodes.first.teamBName, 'Team 2');
    });

    test('Tournament match winner propagates to next round node', () async {
      final appVM = AppViewModel();
      final teamNames = List.generate(16, (i) => 'Team ${i + 1}');
      await appVM.initializeTournament(teamNames);

      // Play match R16_1 between Team 1 and Team 2, and Team 1 wins
      await appVM.updateTournamentMatchWinner('R16_1', 'dummy_match_1', 'Team 1');

      // Play match R16_2 between Team 3 and Team 4, and Team 4 wins
      await appVM.updateTournamentMatchWinner('R16_2', 'dummy_match_2', 'Team 4');

      // The winner of R16_1 and R16_2 should propagate to QF_1
      final qf1 = appVM.tournamentNodes.firstWhere((n) => n.id == 'QF_1');
      expect(qf1.teamAName, 'Team 1'); // from R16_1
      expect(qf1.teamBName, 'Team 4'); // from R16_2
    });
  });
}
