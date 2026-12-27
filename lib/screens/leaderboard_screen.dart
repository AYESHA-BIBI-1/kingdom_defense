import 'package:flutter/material.dart';
import '../game/components/maps.dart';
import '../services/backend_service.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  String _map = allMaps.first.name;
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = BackendService.topScores(_map);
  }

  void _select(String name) {
    setState(() {
      _map = name;
      _future = BackendService.topScores(name);
    });
  }

  Color _medal(int index) {
    if (index == 0) return const Color(0xFFFFC107);
    if (index == 1) return const Color(0xFFB0BEC5);
    return const Color(0xFFCD7F32);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Leaderboard'),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8,
              children: [
                for (final m in allMaps)
                  ChoiceChip(
                    label: Text(m.name),
                    selected: _map == m.name,
                    onSelected: (_) => _select(m.name),
                  ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Could not load the scores.'),
                        TextButton(
                          onPressed: () => _select(_map),
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  );
                }
                final rows = snapshot.data ?? [];
                if (rows.isEmpty) {
                  return const Center(
                    child: Text('No scores yet. Be the first!'),
                  );
                }
                return ListView.separated(
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final row = rows[i];
                    final profile = row['profiles'];
                    final name =
                        (profile is Map ? profile['username'] : null) ?? 'Player';
                    final mine = row['user_id'] == BackendService.user?.id;
                    return ListTile(
                      tileColor: mine ? const Color(0x33FFC107) : null,
                      leading: i < 3
                          ? Icon(Icons.emoji_events, color: _medal(i), size: 32)
                          : CircleAvatar(radius: 14, child: Text('${i + 1}')),
                      title: Text(
                        name.toString(),
                        style: TextStyle(
                          fontWeight: mine ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      trailing: Text(
                        '${row['score']}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}