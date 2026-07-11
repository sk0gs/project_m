import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models.dart';
import '../core/theme.dart';
import '../view_models/app_view_model.dart';
import 'match_wizard_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MATCHLOG DASHBOARD'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1),
          tabs: const [
            Tab(icon: Icon(Icons.history_rounded), text: 'MATCH LOG'),
            Tab(icon: Icon(Icons.leaderboard_rounded), text: 'STANDINGS'),
            Tab(icon: Icon(Icons.account_tree_rounded), text: 'TOURNAMENT'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          const _MatchLogTab(),
          const _StandingsTab(),
          const _TournamentTab(),
        ],
      ),
    );
  }
}

// --- MATCH LOG TAB ---
class _MatchLogTab extends StatelessWidget {
  const _MatchLogTab();

  void _showMatchDetails(BuildContext context, MatchLog match) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Match Details', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  )
                ],
              ),
              const SizedBox(height: 16),
              // Teams & Scores
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Text(match.teams[0].name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  Text(
                    '${match.scores[match.teams[0].name]} - ${match.scores[match.teams[1].name]}',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.primary),
                  ),
                  Text(match.teams[1].name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 24),
              
              // MVP Info
              if (match.mvpPlayerName != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.emoji_events_rounded, color: AppColors.primary),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('MATCH MVP', style: TextStyle(fontSize: 10, letterSpacing: 1.5, color: AppColors.primary, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text('${match.mvpPlayerName} (${match.mvpTeamName})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              
              const SizedBox(height: 20),
              // Goal Summary
              const Text('Scoring Events', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              if (match.events.isEmpty) ...[
                const Text('No goals scored in this match.', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
              ] else ...[
                Container(
                  height: 120,
                  child: ListView.builder(
                    itemCount: match.events.length,
                    itemBuilder: (context, idx) {
                      final event = match.events[idx];
                      final min = event.timeInSeconds ~/ 60;
                      final sec = event.timeInSeconds % 60;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Row(
                          children: [
                            Text('${min.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}', style: const TextStyle(color: AppColors.primary, fontFamily: 'monospace')),
                            const SizedBox(width: 12),
                            Text('${event.scorerName} (${event.teamName})', style: const TextStyle(fontSize: 13)),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appVM = Provider.of<AppViewModel>(context);
    final completedMatches = appVM.matches.where((m) => m.status == 'completed').toList();

    return Scaffold(
      body: completedMatches.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.sports_soccer_rounded, size: 64, color: AppColors.textSecondary),
                  const SizedBox(height: 16),
                  const Text('No matches logged yet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 8),
                  const Text('Launch a new match to start tracking logs', style: TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: completedMatches.length,
              itemBuilder: (context, index) {
                final match = completedMatches[completedMatches.length - 1 - index]; // latest first
                final teamA = match.teams[0].name;
                final teamB = match.teams[1].name;
                final scoreA = match.scores[teamA] ?? 0;
                final scoreB = match.scores[teamB] ?? 0;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    onTap: () => _showMatchDetails(context, match),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Match Log #${match.id.substring(match.id.length - 4)}',
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                match.date.substring(0, 10),
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  teamA,
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                margin: const EdgeInsets.symmetric(horizontal: 16),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '$scoreA - $scoreB',
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.primary),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  teamB,
                                  textAlign: TextAlign.left,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          if (match.mvpPlayerName != null) ...[
                            const SizedBox(height: 12),
                            const Divider(color: AppColors.border),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.emoji_events_rounded, color: AppColors.primary, size: 16),
                                const SizedBox(width: 8),
                                Text(
                                  'MVP: ${match.mvpPlayerName}',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => const MatchWizardScreen()),
          );
        },
        label: const Text('NEW MATCH', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        icon: const Icon(Icons.add_rounded, color: Colors.black),
      ),
    );
  }
}

// --- STANDINGS TAB ---
class _StandingsTab extends StatelessWidget {
  const _StandingsTab();

  @override
  Widget build(BuildContext context) {
    final appVM = Provider.of<AppViewModel>(context);
    final rankings = appVM.rankings;
    final mvpLeaderboard = appVM.mvpLeaderboard;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section 1: Team Standings
          const Text('TEAM STANDINGS', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
          const SizedBox(height: 16),
          
          if (rankings.isEmpty) ...[
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Center(
                  child: Text('Play matches to compute team standings', style: TextStyle(color: AppColors.textSecondary)),
                ),
              ),
            ),
          ] else ...[
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 20,
                  headingRowColor: MaterialStateProperty.all(AppColors.surface),
                  columns: const [
                    DataColumn(label: Text('Pos', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary))),
                    DataColumn(label: Text('Team', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('P', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('W', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('D', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('L', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('GF', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Pts', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary))),
                  ],
                  rows: List.generate(rankings.length, (index) {
                    final rank = rankings[index];
                    return DataRow(
                      cells: [
                        DataCell(Text((index + 1).toString(), style: const TextStyle(fontWeight: FontWeight.bold))),
                        DataCell(Text(rank.name, style: const TextStyle(fontWeight: FontWeight.bold))),
                        DataCell(Text(rank.played.toString())),
                        DataCell(Text(rank.wins.toString())),
                        DataCell(Text(rank.draws.toString())),
                        DataCell(Text(rank.losses.toString())),
                        DataCell(Text(rank.goalsFor.toString())),
                        DataCell(Text(rank.points.toString(), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary))),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ],
          
          const SizedBox(height: 36),
          
          // Section 2: MVP Leaderboard
          const Text('MVP LEADERBOARD', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
          const SizedBox(height: 16),
          
          if (mvpLeaderboard.isEmpty) ...[
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Center(
                  child: Text('Play matches and assign MVPs to populate leaderboard', style: TextStyle(color: AppColors.textSecondary)),
                ),
              ),
            ),
          ] else ...[
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: mvpLeaderboard.length,
              itemBuilder: (context, index) {
                final stats = mvpLeaderboard[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: index == 0 ? AppColors.primary.withOpacity(0.2) : AppColors.surface,
                      child: Text(
                        (index + 1).toString(),
                        style: TextStyle(
                          color: index == 0 ? AppColors.primary : Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(stats.playerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(stats.teamName, style: const TextStyle(fontSize: 12)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${stats.mvpCount} MVP',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                            ),
                            Text(
                              '${stats.goals} Goals',
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

// --- TOURNAMENT TAB ---
class _TournamentTab extends StatefulWidget {
  const _TournamentTab();

  @override
  State<_TournamentTab> createState() => _TournamentTabState();
}

class _TournamentTabState extends State<_TournamentTab> {
  final List<TextEditingController> _setupControllers = List.generate(16, (i) => TextEditingController(text: 'Team ${i + 1}'));

  @override
  void dispose() {
    for (var c in _setupControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _autofillTeams() {
    final names = [
      'Real Madrid', 'FC Barcelona', 'Manchester City', 'Bayern Munich',
      'Arsenal', 'Liverpool', 'Juventus', 'Inter Milan',
      'PSG', 'Dortmund', 'Atletico Madrid', 'Napoli',
      'Chelsea', 'AC Milan', 'Ajax', 'Porto'
    ];
    for (int i = 0; i < 16; i++) {
      _setupControllers[i].text = names[i];
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final appVM = Provider.of<AppViewModel>(context);
    final nodes = appVM.tournamentNodes;

    if (nodes.isEmpty) {
      // Show setup form
      return SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'SETUP TOURNAMENT (ROUND OF 16)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.5),
            ),
            const SizedBox(height: 8),
            const Text(
              'Input 16 teams to generate your tournament bracket structure.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _autofillTeams,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: const Text('AUTOFILL PRO TEAMS', style: TextStyle(color: AppColors.primary)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 2.5,
              ),
              itemCount: 16,
              itemBuilder: (context, idx) {
                return TextFormField(
                  controller: _setupControllers[idx],
                  decoration: InputDecoration(
                    labelText: 'Team ${idx + 1}',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                );
              },
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  final list = _setupControllers.map((c) => c.text.trim()).toList();
                  if (list.any((n) => n.isEmpty)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('All team names must be filled')),
                    );
                    return;
                  }
                  appVM.initializeTournament(list);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('GENERATE TOURNAMENT BRACKET', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      );
    }

    // Display Tournament Bracket columns (Round of 16 -> QF -> SF -> F)
    final r16 = nodes.where((n) => n.stage == 'Round of 16').toList();
    final qf = nodes.where((n) => n.stage == 'Quarter-Finals').toList();
    final sf = nodes.where((n) => n.stage == 'Semi-Finals').toList();
    final f = nodes.where((n) => n.stage == 'Final').toList();

    return Scaffold(
      body: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildBracketColumn(context, 'ROUND OF 16', r16),
            _buildBracketColumn(context, 'QUARTER-FINALS', qf),
            _buildBracketColumn(context, 'SEMI-FINALS', sf),
            _buildBracketColumn(context, 'FINALS', f),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: OutlinedButton.icon(
          onPressed: () {
            _showResetTournamentConfirm(context, appVM);
          },
          icon: const Icon(Icons.delete_sweep_rounded, color: AppColors.danger),
          label: const Text('RESET TOURNAMENT', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: AppColors.danger),
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
    );
  }

  Widget _buildBracketColumn(BuildContext context, String stageTitle, List<TournamentNode> stageNodes) {
    return Container(
      width: 260,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              stageTitle,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: stageNodes.length,
              itemBuilder: (context, index) {
                final node = stageNodes[index];
                return _buildNodeCard(context, node);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNodeCard(BuildContext context, TournamentNode node) {
    final teamA = node.teamAName ?? 'TBD';
    final teamB = node.teamBName ?? 'TBD';
    final isPlayable = node.teamAName != null && node.teamBName != null && node.winnerTeamName == null;
    final isPlayed = node.winnerTeamName != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPlayable
              ? AppColors.primary.withOpacity(0.5)
              : isPlayed
                  ? AppColors.border
                  : AppColors.border.withOpacity(0.3),
          width: isPlayable ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Team A
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  teamA,
                  style: TextStyle(
                    fontWeight: isPlayed && node.winnerTeamName == teamA ? FontWeight.bold : FontWeight.normal,
                    color: isPlayed && node.winnerTeamName == teamA ? AppColors.primary : Colors.white,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isPlayed && node.winnerTeamName == teamA)
                const Icon(Icons.check_rounded, color: AppColors.primary, size: 16),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4.0),
            child: Text('vs', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ),
          // Team B
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  teamB,
                  style: TextStyle(
                    fontWeight: isPlayed && node.winnerTeamName == teamB ? FontWeight.bold : FontWeight.normal,
                    color: isPlayed && node.winnerTeamName == teamB ? AppColors.primary : Colors.white,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isPlayed && node.winnerTeamName == teamB)
                const Icon(Icons.check_rounded, color: AppColors.primary, size: 16),
            ],
          ),
          
          if (isPlayable) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 36,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => MatchWizardScreen(
                        tournamentNodeId: node.id,
                        prefilledTeamA: teamA,
                        prefilledTeamB: teamB,
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('PLAY MATCH', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ),
          ] else if (!isPlayed) ...[
            const SizedBox(height: 12),
            Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'AWAITING TEAMS',
                style: TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.bold, letterSpacing: 1),
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.primary.withOpacity(0.2)),
              ),
              child: Text(
                'WINNER: ${node.winnerTeamName}',
                style: const TextStyle(fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.bold, letterSpacing: 1),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showResetTournamentConfirm(BuildContext context, AppViewModel appVM) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Reset Tournament?'),
          content: const Text('This will delete all bracket progress and teams. Are you sure?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('CANCEL', style: TextStyle(color: Colors.white)),
            ),
            ElevatedButton(
              onPressed: () {
                appVM.clearTournamentData();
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
