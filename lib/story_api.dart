import 'dart:convert';
import 'package:http/http.dart' as http;

class StoryTurnResponse {
  final int statusCode;
  final String uid;
  final int coins;
  final int turn;
  final int nextTurn;
  final String story;
  final List<String> choices;
  final List<String> recentChoices;
  final String? error;

  StoryTurnResponse({
    required this.statusCode,
    required this.uid,
    required this.coins,
    required this.turn,
    required this.nextTurn,
    required this.story,
    required this.choices,
    required this.recentChoices,
    this.error,
  });

  bool get isInsufficientCoins => statusCode == 402;
  bool get isOk => statusCode == 200;}

class StoryApi {
  static const String baseUrl =
      'https://story-ka-safar-backend-1.onrender.com';

  static Future<Map<String, dynamic>> getStarter() async {
    final res = await http
        .get(Uri.parse('$baseUrl/story/starter'))
        .timeout(const Duration(seconds: 60));
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<int> getCoins(String uid) async {
    final res = await http
        .get(Uri.parse('$baseUrl/wallet/$uid'))
        .timeout(const Duration(seconds: 30));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return (data['coins'] as num?)?.toInt() ?? 0;
  }

  static Future<int> addCoins(String uid, int amount) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/wallet/add'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'uid': uid, 'amount': amount}),
        )
        .timeout(const Duration(seconds: 30));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return (data['coins'] as num?)?.toInt() ?? 0;
  }

  static Future<StoryTurnResponse> sendTurn({
    required String uid,
    required String choice,
    required int turn,
    required List<String> recentChoices,
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/story/turn'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'uid': uid,
            'choice': choice,
            'turn': turn,
            'recent_choices': recentChoices,
          }),
        )
        .timeout(const Duration(seconds: 60));

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final rawChoices = (data['choices'] as List?)
            ?.map((e) => e.toString())
            .take(2)
            .toList() ??
        const <String>[];
    final rawRecent = (data['recent_choices'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        recentChoices;

    return StoryTurnResponse(
      statusCode: res.statusCode,
      uid: (data['uid'] ?? uid).toString(),
      coins: (data['coins'] as num?)?.toInt() ?? 0,
      turn: (data['turn'] as num?)?.toInt() ?? turn,
      nextTurn: (data['next_turn'] as num?)?.toInt() ?? (turn + 1),
      story: (data['story'] ?? data['text'] ?? '').toString(),
      choices: List<String>.from(rawChoices ?? const []),
      recentChoices: List<String>.from(rawRecent ?? const []),
      error: data['error']?.toString(),
    );
  }
}
