import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const FrenchDessertApp());
}

class FrenchDessertApp extends StatelessWidget {
  const FrenchDessertApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'French Dessert Collector',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.brown),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

// --- 1. Главное меню ---
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'French dessert collector',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.brown),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 50),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const NameInputPage()),
                );
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                backgroundColor: Colors.brown,
                foregroundColor: Colors.white,
              ),
              child: const Text('Game Start', style: TextStyle(fontSize: 20)),
            ),
          ],
        ),
      ),
    );
  }
}

// --- 2. Ввод имени ---
class NameInputPage extends StatefulWidget {
  const NameInputPage({super.key});

  @override
  State<NameInputPage> createState() => _NameInputPageState();
}

class _NameInputPageState extends State<NameInputPage> {
  final TextEditingController _nameController = TextEditingController();

  void _onStartPressed() {
    final name = _nameController.text.trim();
    if (name.isNotEmpty) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => GamePage(playerName: name)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name')),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Player Name')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Username',
                border: OutlineInputBorder(),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.brown)),
              ),
              maxLength: 15,
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _onStartPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.brown, 
                foregroundColor: Colors.white,
                minimumSize: const Size(200, 50),
              ),
              child: const Text('Start'),
            ),
          ],
        ),
      ),
    );
  }
}

// --- 3. Игровые объекты ---
enum ItemType { baguette, macaron, puff, fishbone, bone }

class FallingItem {
  double x; 
  double y;
  ItemType type;

  FallingItem({required this.x, required this.y, required this.type});

  String get emoji {
    switch (type) {
      case ItemType.baguette: return '🥖';
      case ItemType.macaron: return '🥯';
      case ItemType.puff: return '🥐';
      case ItemType.fishbone: return '🐟';
      case ItemType.bone: return '🦴';
    }
  }
}

// --- 4. Экран Игры ---
class GamePage extends StatefulWidget {
  final String playerName;
  const GamePage({super.key, required this.playerName});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  int hp = 3;
  int score = 0;
  int timeLeft = 30;
  int totalTimeElapsed = 0;
  double playerX = 0;
  List<FallingItem> items = [];
  bool isPaused = false;
  double speedMultiplier = 1.0;

  Map<ItemType, int> itemCounts = {
    ItemType.baguette: 0,
    ItemType.macaron: 0,
    ItemType.puff: 0,
    ItemType.fishbone: 0,
    ItemType.bone: 0,
  };

  Timer? gameTimer;
  Timer? spawnTimer;
  Timer? countdownTimer;

  @override
  void initState() {
    super.initState();
    _startGame();
  }

  void _startGame() {
    _cancelTimers();
    gameTimer = Timer.periodic(const Duration(milliseconds: 16), (t) {
      if (!isPaused) _update();
    });
    
    spawnTimer = Timer.periodic(const Duration(milliseconds: 1000), (t) {
      if (!isPaused) _spawnItem();
    });

    countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!isPaused) {
        setState(() {
          timeLeft--;
          totalTimeElapsed++;
          if (timeLeft <= 0) _gameOver();
        });
      }
    });
  }

  void _cancelTimers() {
    gameTimer?.cancel();
    spawnTimer?.cancel();
    countdownTimer?.cancel();
  }

  void _resetGame() {
    setState(() {
      hp = 3;
      score = 0;
      timeLeft = 30;
      totalTimeElapsed = 0;
      playerX = 0;
      items = [];
      speedMultiplier = 1.0;
      isPaused = false;
      itemCounts = {for (var v in ItemType.values) v: 0};
    });
    _startGame();
  }

  void _spawnItem() {
    setState(() {
      items.add(FallingItem(
        x: Random().nextDouble() * 2 - 1,
        y: -1.1,
        type: ItemType.values[Random().nextInt(ItemType.values.length)],
      ));
    });
  }

  void _update() {
    setState(() {
      for (int i = items.length - 1; i >= 0; i--) {
        items[i].y += 0.01 * speedMultiplier;

        // Коллизия с игроком
        if ((items[i].y - 0.85).abs() < 0.1 && (items[i].x - playerX).abs() < 0.25) {
          _handleCatch(items[i]);
          items.removeAt(i);
          continue;
        }

        // Выход за пределы экрана
        if (items[i].y > 1.0) {
          ItemType type = items[i].type;
          items.removeAt(i);
          // Теряем жизнь только если пропустили десерт
          if (type == ItemType.baguette || type == ItemType.macaron || type == ItemType.puff) {
            hp--;
            if (hp <= 0) _gameOver();
          }
        }
      }
    });
  }

  void _handleCatch(FallingItem item) {
    int oldScore = score;
    setState(() {
      itemCounts[item.type] = (itemCounts[item.type] ?? 0) + 1;
    });
    switch (item.type) {
      case ItemType.baguette: score += 10; break;
      case ItemType.macaron: score += 20; break;
      case ItemType.puff: 
        score += 30; 
        timeLeft += 5; // Бонусное время
        break;
      case ItemType.fishbone: 
        score -= 20; 
        hp--; 
        break;
      case ItemType.bone: score -= 10; break;
    }

    // Сложность и бонусы
    if (score ~/ 100 > oldScore ~/ 100) speedMultiplier += 0.1;
    if (score ~/ 200 > oldScore ~/ 200) hp++;

    if (hp <= 0) _gameOver();
  }

  void _gameOver() {
    _cancelTimers();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (c) => GameOverPage(
          playerName: widget.playerName,
          score: score,
          timeLeft: timeLeft,
          itemCounts: itemCounts,
          duration: totalTimeElapsed,
        ),
      ),
    );
  }

  void _togglePause() {
    setState(() => isPaused = true);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Center(child: Text('Game pause')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _pauseButton('Continue', () {
              Navigator.pop(context);
              setState(() => isPaused = false);
            }),
            const SizedBox(height: 10),
            _pauseButton('Restart', () {
              _confirmAction('Restart?', 'Reset progress?', _resetGame);
            }),
            const SizedBox(height: 10),
            _pauseButton('Quit', () {
              _confirmAction('Quit?', 'Go to main menu?', () {
                Navigator.popUntil(context, (route) => route.isFirst);
              });
            }),
          ],
        ),
      ),
    );
  }

  Widget _pauseButton(String text, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(onPressed: onPressed, child: Text(text)),
    );
  }

  void _confirmAction(String title, String content, VoidCallback onConfirm) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('No')),
          TextButton(
            onPressed: () {
              Navigator.pop(c);
              Navigator.pop(context);
              onConfirm();
            },
            child: const Text('Yes'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _cancelTimers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(color: Colors.lightBlue[50]),
          ...items.map((item) => Align(
            alignment: Alignment(item.x, item.y),
            child: Text(item.emoji, style: const TextStyle(fontSize: 40)),
          )),
          Align(
            alignment: Alignment(playerX, 0.9),
            child: GestureDetector(
              onHorizontalDragUpdate: (d) {
                setState(() {
                  playerX = (playerX + d.delta.dx / (MediaQuery.of(context).size.width / 2)).clamp(-1.0, 1.0);
                });
              },
              child: const Text('🧑‍🍳', style: TextStyle(fontSize: 60)),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('HP: $hp', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.red)),
                      IconButton(
                        icon: const Icon(Icons.pause, size: 35, color: Colors.brown),
                        onPressed: _togglePause,
                      ),
                    ],
                  ),
                  Text('Score: $score', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  Text('Time: $timeLeft', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- 5. Экран Game Over ---
class GameOverPage extends StatelessWidget {
  final String playerName;
  final int score;
  final int timeLeft;
  final int duration;
  final Map<ItemType, int> itemCounts;

  const GameOverPage({
    super.key, 
    required this.playerName, 
    required this.score,
    required this.timeLeft,
    required this.itemCounts,
    required this.duration,
  });

  int _getItemScore(ItemType type, int count) {
    switch (type) {
      case ItemType.baguette: return count * 10;
      case ItemType.macaron: return count * 20;
      case ItemType.puff: return count * 30;
      case ItemType.fishbone: return count * -20;
      case ItemType.bone: return count * -10;
    }
  }

  String _getItemEmoji(ItemType type) {
    switch (type) {
      case ItemType.baguette: return '🥖';
      case ItemType.macaron: return '🥯';
      case ItemType.puff: return '🥐';
      case ItemType.fishbone: return '🐟';
      case ItemType.bone: return '🦴';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              const Text('Game over', style: TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: Colors.brown)),
              const SizedBox(height: 24),
              Expanded(
                child: ListView.builder(
                  itemCount: ItemType.values.length,
                  itemBuilder: (context, index) {
                    final type = ItemType.values[index];
                    final count = itemCounts[type] ?? 0;
                    final itemScore = _getItemScore(type, count);
                    return Card(
                      child: ListTile(
                        leading: Text(_getItemEmoji(type), style: const TextStyle(fontSize: 30)),
                        title: Text('Collected: x$count', style: const TextStyle(fontWeight: FontWeight.bold)),
                        trailing: Text(
                          itemScore >= 0 ? '+$itemScore' : '$itemScore',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: itemScore >= 0 ? Colors.green : Colors.red),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const Divider(thickness: 2),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Score:', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                    Text('$score', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.brown)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.brown, foregroundColor: Colors.white),
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (c) => RankingPage(score: score, playerName: playerName, duration: duration)
                      ),
                    );
                  },
                  child: const Text('Show Rankings', style: TextStyle(fontSize: 20)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- 6. Страница Рейтинга ---
class RankingPage extends StatefulWidget {
  final int score;
  final String playerName;
  final int duration;

  const RankingPage({super.key, required this.score, required this.playerName, required this.duration});

  @override
  State<RankingPage> createState() => _RankingPageState();
}

class _RankingPageState extends State<RankingPage> {
  List<Map<String, dynamic>> rankings = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _saveAndLoadRankings();
  }

  Future<void> _saveAndLoadRankings() async {
    final prefs = await SharedPreferences.getInstance();
    String? rankingsJson = prefs.getString('rankings');
    List<dynamic> list = rankingsJson != null ? jsonDecode(rankingsJson) : [];
    
    list.add({
      'name': widget.playerName,
      'score': widget.score,
      'duration': widget.duration,
      'date': DateTime.now().toIso8601String(),
    });

    list.sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));
    if (list.length > 50) list = list.sublist(0, 50);

    await prefs.setString('rankings', jsonEncode(list));

    if (mounted) {
      setState(() {
        rankings = list.cast<Map<String, dynamic>>();
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              const Text('Rankings', style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.brown)),
              const SizedBox(height: 20),
              if (isLoading)
                const Expanded(child: Center(child: CircularProgressIndicator()))
              else
                Expanded(
                  child: Column(
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8.0),
                        child: Row(
                          children: [
                            SizedBox(width: 40, child: Text('Pos', style: TextStyle(fontWeight: FontWeight.bold))),
                            Expanded(child: Text('Name', style: TextStyle(fontWeight: FontWeight.bold))),
                            SizedBox(width: 60, child: Text('Time', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold))),
                            SizedBox(width: 70, child: Text('Score', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.bold))),
                          ],
                        ),
                      ),
                      const Divider(),
                      Expanded(
                        child: ListView.builder(
                          itemCount: rankings.length,
                          itemBuilder: (context, index) {
                            final entry = rankings[index];
                            bool isCurrent = entry['name'] == widget.playerName && 
                                             entry['score'] == widget.score &&
                                             entry['duration'] == widget.duration;
                            
                            return Container(
                              color: isCurrent ? Colors.brown.withOpacity(0.1) : null,
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                              child: Row(
                                children: [
                                  SizedBox(width: 40, child: Text('${index + 1}')),
                                  Expanded(
                                    child: Text(
                                      '${entry['name']}', 
                                      style: TextStyle(
                                        fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 60, child: Text('${entry['duration']}s', textAlign: TextAlign.center)),
                                  SizedBox(width: 70, child: Text('${entry['score']}', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.bold))),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.brown,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                  child: const Text('Back to Main Menu'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
