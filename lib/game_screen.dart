import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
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
  int shots = 0, ammo = magazine, hits = 0;
  static const magazine = 30, health = 5;
  bool reloading = false, scanning = false;
  final detector = FaceDetector(
      options: FaceDetectorOptions(
          enableTracking: true, performanceMode: FaceDetectorMode.fast));
  List<Face> faces = [];
  Size frame = Size.zero, screen = Size.zero;
  final damage = <int, int>{};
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
      c = CameraController(back, ResolutionPreset.high, enableAudio: false,
          imageFormatGroup: ImageFormatGroup.nv21);
      await c.initialize();
      if (!mounted || ending) {
        await c.dispose();
      } else {
        setState(() {
          cam = c;
          error = null;
          zoomed = false;
        });
        await c.startImageStream((image) => scan(image, back.sensorOrientation));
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

  Future<void> scan(CameraImage image, int degrees) async {
    if (scanning || ending) return;
    scanning = true;
    try {
      final rotation = InputImageRotationValue.fromRawValue(degrees)!;
      final plane = image.planes.first;
      final w = image.width.toDouble(), h = image.height.toDouble();
      final found = await detector.processImage(InputImage.fromBytes(
          bytes: plane.bytes,
          metadata: InputImageMetadata(
              size: Size(w, h),
              rotation: rotation,
              format: InputImageFormat.nv21,
              bytesPerRow: plane.bytesPerRow)));
      if (mounted && !ending) {
        setState(() {
          faces = found;
          frame = degrees % 180 == 0 ? Size(w, h) : Size(h, w);
        });
      }
    } catch (e) {
      debugPrint('Scan failed: $e');
    } finally {
      scanning = false;
    }
  }

  /// Maps a face box from camera-frame pixels to screen coordinates.
  Rect onScreen(Rect b) {
    final x = screen.width / frame.width, y = screen.height / frame.height;
    final k = x > y ? x : y;
    final shift = Offset(
        (screen.width - frame.width * k) / 2,
        (screen.height - frame.height * k) / 2);
    return Rect.fromLTRB(b.left * k, b.top * k, b.right * k, b.bottom * k)
        .shift(shift);
  }

  Face? get target {
    for (final f in faces) {
      if (onScreen(f.boundingBox).contains(screen.center(Offset.zero))) {
        return f;
      }
    }
    return null;
  }

  Future<void> reload() async {
    if (reloading || ammo == magazine) return;
    setState(() => reloading = true);
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (mounted) {
      setState(() {
        ammo = magazine;
        reloading = false;
      });
    }
  }

  void stop() {
    faces = [];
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
    if (reloading) return;
    if (ammo == 0) {
      reload();
      return;
    }
    HapticFeedback.mediumImpact();
    final id = target?.trackingId;
    setState(() {
      shots++;
      ammo--;
      if (id != null && (damage[id] ?? 0) < health) {
        damage[id] = (damage[id] ?? 0) + 1;
        hits++;
      }
    });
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
    detector.close();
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
  Widget build(BuildContext context) {
    screen = MediaQuery.sizeOf(context);
    final locked = target;
    return Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          preview(),
          for (final f in faces)
            Positioned.fromRect(
              rect: onScreen(f.boundingBox),
              child: Container(
                alignment: Alignment.topCenter,
                decoration: BoxDecoration(
                    border: Border.all(
                        color: f == locked ? purple : cyan, width: 3)),
                child: Text(
                    (damage[f.trackingId] ?? 0) >= health
                        ? 'DOWN'
                        : 'HP ${health - (damage[f.trackingId] ?? 0)}',
                    style: const TextStyle(backgroundColor: bg)),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: screen.width,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: flash,
                builder: (_, child) => Transform.translate(
                    offset: Offset(0, 24 * (1 - flash.value)), child: child),
                child: EnergyRifle(aim: zoomed),
              ),
            ),
          ),
          Center(
            child: Icon(Icons.add,
                size: 44, color: locked == null ? cyan : purple),
          ),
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
                      child: Text(
                          reloading
                              ? 'RELOADING...'
                              : 'AMMO $ammo/$magazine\nHITS $hits',
                          style: const TextStyle(color: cyan, fontSize: 18)),
                    ),
                    NeonButton('END ROUND', endRound, color: purple),
                  ]),
              const Spacer(),
              NeonButton('RELOAD', reloading ? null : reload),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                NeonButton(
                    zoomed ? 'ZOOM ON' : 'ZOOM OFF', toggleZoom,
                    active: zoomed),
                NeonButton('FIRE', cam == null ? null : fire, color: purple),
              ]),
            ]),
          ),
        ]));
  }
}
