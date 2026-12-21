import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'energy_rifle.dart';
import 'screens.dart';
import 'stats.dart';
import 'ui.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});
  @override
  State<GameScreen> createState() => _GameState();
}

class _GameState extends State<GameScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  CameraController? cam;
  String? error;
  bool zoomed = false, busy = false, ending = false;
  int shots = 0;
  final watch = Stopwatch()..start();
  late final flash = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 350), value: 1);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    start();
  }

  Future<void> start() async {
    if (busy || cam != null || ending) return;
    busy = true;
    CameraController? c;
    try {
      final list = await availableCameras();
      if (list.isEmpty) throw CameraException('none', 'No camera found');
      final back = list.firstWhere(
          (d) => d.lensDirection == CameraLensDirection.back,
          orElse: () => list.first);
      c = CameraController(back, ResolutionPreset.high, enableAudio: false);
      await c.initialize();
      if (!mounted || ending) {
        await c.dispose();
      } else {
        setState(() {
          cam = c;
          error = null;
          zoomed = false;
        });
      }
    } on CameraException catch (e) {
      await c?.dispose();
      if (mounted) {
        setState(() => error = e.code.startsWith('CameraAccess')
            ? 'Camera permission denied. Allow it in Android settings, '
                'then tap RETRY.'
            : 'Camera error: ${e.description ?? e.code}');
      }
    } finally {
      busy = false;
    }
  }

  void stop() {
    final c = cam;
    if (c == null) return;
    setState(() => cam = null);
    c.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      start();
    } else if (state == AppLifecycleState.paused) {
      stop();
    }
  }

  Future<void> toggleZoom() async {
    final c = cam;
    if (c == null) return;
    try {
      var level = 1.0;
      if (!zoomed) {
        final max = await c.getMaxZoomLevel();
        level = (await Stats.zoom()).clamp(1.0, max);
      }
      await c.setZoomLevel(level);
      if (mounted) setState(() => zoomed = !zoomed);
    } on CameraException catch (e) {
      debugPrint('Zoom failed: ${e.code}');
    }
  }

  void fire() {
    HapticFeedback.mediumImpact();
    setState(() => shots++);
    flash.forward(from: 0);
  }

  Future<void> endRound() async {
    if (ending) return;
    ending = true;
    final seconds = watch.elapsed.inSeconds;
    stop();
    await Stats.addRound(shots);
    if (!mounted) return;
    Navigator.pushReplacement(context,
        MaterialPageRoute(builder: (_) => ResultsScreen(shots, seconds)));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cam?.dispose();
    flash.dispose();
    super.dispose();
  }

  Widget preview() {
    final c = cam;
    if (c != null) {
      final s = c.value.previewSize!;
      return ClipRect(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
              width: s.height, height: s.width, child: CameraPreview(c)),
        ),
      );
    }
    if (error == null) return const Center(child: CircularProgressIndicator());
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
            padding: const EdgeInsets.all(24),
            child: Text(error!, textAlign: TextAlign.center)),
        NeonButton('RETRY', start),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          preview(),
          IgnorePointer(
            child: AnimatedBuilder(
              animation: flash,
              builder: (_, __) => ColoredBox(
                  color: cyan.withValues(alpha: .35 * (1 - flash.value))),
            ),
          ),
          SafeArea(
            child: Column(children: [
              Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      margin: const EdgeInsets.all(8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                          color: bg.withValues(alpha: .7),
                          border: Border.all(color: purple, width: 2)),
                      child: Text('SHOTS $shots',
                          style: const TextStyle(color: cyan, fontSize: 18)),
                    ),
                    NeonButton('END ROUND', endRound, color: purple),
                  ]),
              const Spacer(),
              const IgnorePointer(
                  child: SizedBox(height: 180, child: EnergyRifle())),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                NeonButton(zoomed ? 'ZOOM ON' : 'ZOOM OFF', toggleZoom,
                    active: zoomed),
                NeonButton('FIRE', cam == null ? null : fire, color: purple),
              ]),
            ]),
          ),
        ]),
      );
}
