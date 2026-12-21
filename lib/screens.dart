import 'package:flutter/material.dart';
import 'energy_rifle.dart';
import 'game_screen.dart';
import 'stats.dart';
import 'ui.dart';

void _go(BuildContext c, Widget w) =>
    Navigator.push(c, MaterialPageRoute(builder: (_) => w));

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) => NeonPage('NEON ARENA X', [
        const SizedBox(height: 180, child: EnergyRifle()),
        NeonButton('PLAY', () => _go(context, const ModeScreen())),
        NeonButton('STATS', () => _go(context, const StatsScreen()),
            color: purple),
        NeonButton('SETTINGS', () => _go(context, const SettingsScreen()),
            color: purple),
      ]);
}

class ModeScreen extends StatelessWidget {
  const ModeScreen({super.key});
  @override
  Widget build(BuildContext context) => NeonPage('SELECT MODE', [
        NeonButton('SOLO', () => _go(context, const GameScreen())),
        const NeonButton('MULTIPLAYER (COMING SOON)', null, color: purple),
      ]);
}

class ResultsScreen extends StatelessWidget {
  const ResultsScreen(this.shots, this.seconds, {super.key});
  final int shots, seconds;
  @override
  Widget build(BuildContext context) => NeonPage('ROUND RESULTS', [
        Text('SHOTS: $shots\nTIME: ${seconds}s',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 34, color: cyan)),
        const SizedBox(height: 24),
        NeonButton('DONE', () => Navigator.pop(context)),
      ]);
}

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});
  @override
  State<StatsScreen> createState() => _StatsState();
}

class _StatsState extends State<StatsScreen> {
  late Future<Map<String, int>> data = Stats.load();
  @override
  Widget build(BuildContext context) => NeonPage('STATS', [
        FutureBuilder(
          future: data,
          builder: (_, s) => Text(
              'ROUNDS: ${s.data?['rounds'] ?? 0}\n'
              'TOTAL SHOTS: ${s.data?['shots'] ?? 0}\n'
              'BEST ROUND: ${s.data?['best'] ?? 0}',
              style: const TextStyle(fontSize: 24, height: 2, color: cyan)),
        ),
        NeonButton('RESET', () async {
          await Stats.reset();
          if (mounted) setState(() => data = Stats.load());
        }, color: purple),
      ]);
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsScreen> {
  double zoom = 2;
  @override
  void initState() {
    super.initState();
    Stats.zoom().then((v) {
      if (mounted) setState(() => zoom = v);
    });
  }

  @override
  Widget build(BuildContext context) => NeonPage('SETTINGS', [
        Text('ZOOM LEVEL: ${zoom.toStringAsFixed(1)}x'),
        Slider(
          value: zoom,
          min: 1.5,
          max: 4,
          divisions: 5,
          onChanged: (v) => setState(() => zoom = v),
          onChangeEnd: Stats.setZoom,
        ),
      ]);
}
