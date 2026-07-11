import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class LocalStorageService {
  static const String _keyMatchLogs = 'match_logs';
  static const String _keyTournamentNodes = 'tournament_nodes';

  // Fetch all saved match logs
  Future<List<MatchLog>> getMatchLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final String? matchLogsJson = prefs.getString(_keyMatchLogs);
    if (matchLogsJson == null) return [];

    try {
      final List<dynamic> decoded = jsonDecode(matchLogsJson) as List<dynamic>;
      return decoded.map((item) => MatchLog.fromJson(item as Map<String, dynamic>)).toList();
    } catch (e) {
      print('Error parsing match logs: $e');
      return [];
    }
  }

  // Save a match log
  Future<void> saveMatchLog(MatchLog matchLog) async {
    final prefs = await SharedPreferences.getInstance();
    final logs = await getMatchLogs();
    
    // Remove if already exists (updating a match)
    logs.removeWhere((log) => log.id == matchLog.id);
    logs.add(matchLog);

    final String encoded = jsonEncode(logs.map((log) => log.toJson()).toList());
    await prefs.setString(_keyMatchLogs, encoded);
  }

  // Fetch tournament nodes. If none are stored, it returns an empty list (caller can initialize it).
  Future<List<TournamentNode>> getTournamentNodes() async {
    final prefs = await SharedPreferences.getInstance();
    final String? nodesJson = prefs.getString(_keyTournamentNodes);
    if (nodesJson == null) return [];

    try {
      final List<dynamic> decoded = jsonDecode(nodesJson) as List<dynamic>;
      return decoded.map((item) => TournamentNode.fromJson(item as Map<String, dynamic>)).toList();
    } catch (e) {
      print('Error parsing tournament nodes: $e');
      return [];
    }
  }

  // Save all tournament nodes
  Future<void> saveTournamentNodes(List<TournamentNode> nodes) async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(nodes.map((node) => node.toJson()).toList());
    await prefs.setString(_keyTournamentNodes, encoded);
  }

  // Clear tournament state
  Future<void> clearTournament() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyTournamentNodes);
  }
}
