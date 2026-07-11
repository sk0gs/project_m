
class Player {
  final String name;
  final int goals;

  Player({required this.name, this.goals = 0});

  Player copyWith({String? name, int? goals}) {
    return Player(
      name: name ?? this.name,
      goals: goals ?? this.goals,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'goals': goals,
      };

  factory Player.fromJson(Map<String, dynamic> json) => Player(
        name: json['name'] as String,
        goals: json['goals'] as int? ?? 0,
      );
}

class Team {
  final String name;
  final List<Player> players;

  Team({required this.name, required this.players});

  Team copyWith({String? name, List<Player>? players}) {
    return Team(
      name: name ?? this.name,
      players: players ?? this.players,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'players': players.map((p) => p.toJson()).toList(),
      };

  factory Team.fromJson(Map<String, dynamic> json) => Team(
        name: json['name'] as String,
        players: (json['players'] as List<dynamic>?)
                ?.map((p) => Player.fromJson(p as Map<String, dynamic>))
                .toList() ??
            [],
      );
}

class MatchEvent {
  final String type; // 'goal'
  final int timeInSeconds;
  final String scorerName;
  final String teamName;

  MatchEvent({
    required this.type,
    required this.timeInSeconds,
    required this.scorerName,
    required this.teamName,
  });

  Map<String, dynamic> toJson() => {
        'type': type,
        'timeInSeconds': timeInSeconds,
        'scorerName': scorerName,
        'teamName': teamName,
      };

  factory MatchEvent.fromJson(Map<String, dynamic> json) => MatchEvent(
        type: json['type'] as String,
        timeInSeconds: json['timeInSeconds'] as int,
        scorerName: json['scorerName'] as String,
        teamName: json['teamName'] as String,
      );
}

class MatchLog {
  final String id;
  final String date;
  final List<Team> teams;
  final int playTimeMinutes;
  final List<MatchEvent> events;
  final Map<String, int> scores;
  final String? mvpPlayerName;
  final String? mvpTeamName;
  final String status; // 'completed', 'in_progress'

  MatchLog({
    required this.id,
    required this.date,
    required this.teams,
    required this.playTimeMinutes,
    required this.events,
    required this.scores,
    this.mvpPlayerName,
    this.mvpTeamName,
    required this.status,
  });

  MatchLog copyWith({
    String? id,
    String? date,
    List<Team>? teams,
    int? playTimeMinutes,
    List<MatchEvent>? events,
    Map<String, int>? scores,
    String? mvpPlayerName,
    String? mvpTeamName,
    String? status,
  }) {
    return MatchLog(
      id: id ?? this.id,
      date: date ?? this.date,
      teams: teams ?? this.teams,
      playTimeMinutes: playTimeMinutes ?? this.playTimeMinutes,
      events: events ?? this.events,
      scores: scores ?? this.scores,
      mvpPlayerName: mvpPlayerName ?? this.mvpPlayerName,
      mvpTeamName: mvpTeamName ?? this.mvpTeamName,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'teams': teams.map((t) => t.toJson()).toList(),
        'playTimeMinutes': playTimeMinutes,
        'events': events.map((e) => e.toJson()).toList(),
        'scores': scores,
        'mvpPlayerName': mvpPlayerName,
        'mvpTeamName': mvpTeamName,
        'status': status,
      };

  factory MatchLog.fromJson(Map<String, dynamic> json) => MatchLog(
        id: json['id'] as String,
        date: json['date'] as String,
        teams: (json['teams'] as List<dynamic>)
            .map((t) => Team.fromJson(t as Map<String, dynamic>))
            .toList(),
        playTimeMinutes: json['playTimeMinutes'] as int,
        events: (json['events'] as List<dynamic>?)
                ?.map((e) => MatchEvent.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        scores: Map<String, int>.from(json['scores'] as Map),
        mvpPlayerName: json['mvpPlayerName'] as String?,
        mvpTeamName: json['mvpTeamName'] as String?,
        status: json['status'] as String,
      );
}

class TournamentNode {
  final String id;
  final String stage; // 'Round of 16', 'Quarter-Finals', 'Semi-Finals', 'Final'
  final String? teamAName;
  final String? teamBName;
  final String? matchLogId;
  final String? winnerTeamName;
  final String? nextNodeId;

  TournamentNode({
    required this.id,
    required this.stage,
    this.teamAName,
    this.teamBName,
    this.matchLogId,
    this.winnerTeamName,
    this.nextNodeId,
  });

  TournamentNode copyWith({
    String? id,
    String? stage,
    String? teamAName,
    String? teamBName,
    String? matchLogId,
    String? winnerTeamName,
    String? nextNodeId,
  }) {
    return TournamentNode(
      id: id ?? this.id,
      stage: stage ?? this.stage,
      teamAName: teamAName ?? this.teamAName,
      teamBName: teamBName ?? this.teamBName,
      matchLogId: matchLogId ?? this.matchLogId,
      winnerTeamName: winnerTeamName ?? this.winnerTeamName,
      nextNodeId: nextNodeId ?? this.nextNodeId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'stage': stage,
        'teamAName': teamAName,
        'teamBName': teamBName,
        'matchLogId': matchLogId,
        'winnerTeamName': winnerTeamName,
        'nextNodeId': nextNodeId,
      };

  factory TournamentNode.fromJson(Map<String, dynamic> json) => TournamentNode(
        id: json['id'] as String,
        stage: json['stage'] as String,
        teamAName: json['teamAName'] as String?,
        teamBName: json['teamBName'] as String?,
        matchLogId: json['matchLogId'] as String?,
        winnerTeamName: json['winnerTeamName'] as String?,
        nextNodeId: json['nextNodeId'] as String?,
      );
}
