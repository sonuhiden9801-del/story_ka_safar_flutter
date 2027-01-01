import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'story_api.dart';

void main() {
  runApp(const StoryKaSafarApp());
}

class StoryKaSafarApp extends StatelessWidget {
  const StoryKaSafarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Story ka Safar',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const StoryScreen(),
    );
  }
}

class StoryScreen extends StatefulWidget {
  const StoryScreen({super.key});

  @override
  State<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends State<StoryScreen> {
  final ScrollController _scrollCtrl = ScrollController();
  String uid = 'test_user';
  int coins = 0;
bool outOfCoins = false;
bool isRefilling = false;
  Future<void> _editUid() async {
    final c = TextEditingController(text: uid);
    String? v;
    try {
      v = await showDialog<String>(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text("UID"),
          content: TextField(controller: c),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(d, c.text.trim()),
              child: const Text("Save"),
            ),
          ],
        ),
      );
    } finally {
      c.dispose();
    }
    final nextUid = v?.trim() ?? '';
    if (nextUid.isNotEmpty) {
      final u = await StoryApi.getCoins(nextUid);
      if (!mounted) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('uid', nextUid);
      if (!mounted) return;
      setState(() {
        uid = nextUid;
        coins = u;
        outOfCoins = u <= 0;
      });
    }
  }
Future<void> _refillCoins() async {
if (isRefilling) return;
setState(() => isRefilling = true);
try {
  final u = await StoryApi.addCoins(uid, 50);
  if (!mounted) return;
  setState(() { coins = u; outOfCoins = u <= 0; statusMsg = "50 coins added!"; });
} catch (e) {
  if (!mounted) return;
  setState(() => statusMsg = "Refill error: $e");
} finally {
  if (mounted) setState(() => isRefilling = false);
}
}
  int turn = 1;
  String story = 'Kahani load ho rahi hai...';
  List<String> choices = const [];
  List<String> recentChoices = const [];
  final _msgCtrl = TextEditingController();
  bool loading = true;
  String? lastChoice;
  String? statusMsg;

  @override
Future<void> _loadSavedUid() async { final prefs = await SharedPreferences.getInstance(); final saved = prefs.getString('uid')?.trim(); if (saved != null && saved.isNotEmpty) { final u = await StoryApi.getCoins(saved); if (!mounted) return; setState(() { uid = saved; coins = u; outOfCoins = u <= 0; }); } }
  void initState() {
    super.initState();
    _loadSavedUid();
    _initStory();
  }

  Future<void> _initStory() async {
    setState(() {
      loading = true;
      statusMsg = null;
    });
    try {
      final starter = await StoryApi.getStarter();
      final currentCoins = await StoryApi.getCoins(uid);
      setState(() {
        story = ((starter['title'] ?? '').toString() + "\n\n" + (starter['hook'] ?? starter['story'] ?? '').toString()).toString();
        final rawChoices = (starter['choices'] as List?)?.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList() ?? const []; choices = rawChoices.isNotEmpty ? rawChoices : const ["लिफ़ाफ़ा खोलें", "चुप रहें"];
        coins = currentCoins;
        turn = 1;
        recentChoices = const [];
        loading = false;
      });
    } catch (e) {
      setState(() {
        loading = false;
        statusMsg = 'Load error: $e';
      });
    }
  }

  Future<void> _onChoice(String choice) async {
    if (loading) return;
    setState(() {
      loading = true;
      statusMsg = null;
    });
    try {
      lastChoice = choice;
      if (choice.trim().isEmpty) return;
      final res = await StoryApi.sendTurn(
        uid: uid,
        choice: choice,
        turn: turn,
        recentChoices: recentChoices,
      );
      if (res.isInsufficientCoins) {
        setState(() {
          loading = false;
          coins = res.coins;
          statusMsg = 'Coins khatam ho gaye hain.';
        });
        return;
      }
      setState(() {
        story = res.story.trim().isNotEmpty ? res.story : "Turn $turn: Story text khali aaya.";
        _scrollToBottom();
        choices = res.choices.isNotEmpty ? res.choices : const ["Aage badhein"];
        recentChoices = res.recentChoices;
        coins = res.coins;
        turn = res.nextTurn;
        loading = false;
      });
    } catch (e) {
      setState(() {
        loading = false;
        outOfCoins = coins <= 0 || e.toString().toLowerCase().contains('coin') || e.toString().contains('402'); statusMsg = outOfCoins ? 'Coins खत्म हो गए हैं' : 'Turn error: $e';
        if (mounted && !outOfCoins) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: const Text("Network error"), action: SnackBarAction(label: "Retry", onPressed: () { final c = lastChoice; if (c != null) _onChoice(c); }))); }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Story ka Safar'),
        actions: [
          IconButton(icon: const Icon(Icons.person), onPressed: _editUid),
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Chip(label: Text('Coins: $coins')),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Turn $turn'),
            const SizedBox(height: 8),
            Expanded(child: SingleChildScrollView(controller: _scrollCtrl, child: Text(story))),
            if (statusMsg != null) ...[
              const SizedBox(height: 8),
              Text(statusMsg!, style: const TextStyle(color: Colors.redAccent)),
            ],
            const SizedBox(height: 12),
            if (loading)
              const Center(child: CircularProgressIndicator())
            else
                if (outOfCoins || coins <= 0)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ElevatedButton(
                        onPressed: isRefilling ? null : _refillCoins,
                        child: Text(isRefilling ? "Adding..." : "50 Coins जोड़ें"),
                      ),
                    ),
                  ),
                ...choices.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ElevatedButton(
                      onPressed: loading ? null : () => _onChoice(c),
                      child: Text(c),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _msgCtrl,
                        enabled: !loading,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: const InputDecoration(hintText: "Hi / kuch likhein..."),
                      ),
                    ),
                    IconButton(
                      icon: loading
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.send),
                      onPressed: loading ? null : _sendMessage,
                    ),
                  ],
                ),
          ],
        ),
      ),
    );
  }
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }



  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _sendMessage() {
    if (loading) return;
    final t = _msgCtrl.text.trim();
    if (t.isEmpty) return;
    _msgCtrl.clear();
    _onChoice(t);
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }
}
