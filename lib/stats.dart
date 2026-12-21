import 'package:shared_preferences/shared_preferences.dart';

class Stats {
  static Future<SharedPreferences> get _p => SharedPreferences.getInstance();

  static Future<Map<String, int>> load() async {
    final p = await _p;
    return {
      for (final k in ['rounds', 'shots', 'best']) k: p.getInt(k) ?? 0
    };
  }

  static Future<void> addRound(int shots) async {
    final p = await _p;
    final s = await load();
    await p.setInt('rounds', s['rounds']! + 1);
    await p.setInt('shots', s['shots']! + shots);
    if (shots > s['best']!) await p.setInt('best', shots);
  }

  static Future<double> zoom() async => (await _p).getDouble('zoom') ?? 2;
  static Future<void> setZoom(double v) async => (await _p).setDouble('zoom', v);
  static Future<void> reset() async {
    final p = await _p;
    for (final k in ['rounds', 'shots', 'best']) {
      await p.remove(k);
    }
  }
}
