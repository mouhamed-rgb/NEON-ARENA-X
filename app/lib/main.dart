import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

const neonCyan = Color(0xFF00E5FF);
const neonPurple = Color(0xFF9B5CFF);
const bg = Color(0xFF080B16);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NeonArenaApp());
}

class NeonArenaApp extends StatelessWidget {
  const NeonArenaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NEON ARENA X',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: const ColorScheme.dark(
          primary: neonCyan,
          secondary: neonPurple,
          surface: Color(0xFF11182A),
        ),
        useMaterial3: true,
      ),
      home: const ArenaHome(),
    );
  }
}

class ArenaHome extends StatefulWidget {
  const ArenaHome({super.key});

  @override
  State<ArenaHome> createState() => _ArenaHomeState();
}

class _ArenaHomeState extends State<ArenaHome> {
  CameraController? _camera;
  bool _cameraLoading = true;
  String _cameraMessage = 'Preparing camera…';
  String _mode = 'TEAM VS TEAM';
  bool _roundRunning = false;
  bool _focusMode = false;
  int _seconds = 180;
  Timer? _timer;
  int _pulseCount = 0;

  final List<_Player> players = [
    _Player('YOU', neonCyan, 100),
    _Player('PLAYER 02', neonPurple, 100),
    _Player('PLAYER 03', const Color(0xFFFF4D9D), 100),
    _Player('PLAYER 04', const Color(0xFFFFC857), 100),
  ];

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _cameraLoading = false;
          _cameraMessage = 'No camera was found on this device.';
        });
        return;
      }
      final selected = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        selected,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _cameraLoading = false;
        _cameraMessage = '';
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _cameraLoading = false;
        _cameraMessage = e.code == 'CameraAccessDenied'
            ? 'Camera permission was denied. Allow it in Android Settings.'
            : 'Camera unavailable: ${e.description ?? e.code}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cameraLoading = false;
        _cameraMessage = 'Camera could not start. Please check permissions.';
      });
    }
  }

  void _startRound() {
    _timer?.cancel();
    setState(() {
      _seconds = 180;
      _roundRunning = true;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_seconds <= 1) {
        timer.cancel();
        setState(() {
          _seconds = 0;
          _roundRunning = false;
        });
      } else {
        setState(() => _seconds--);
      }
    });
  }

  void _stopRound() {
    _timer?.cancel();
    setState(() => _roundRunning = false);
  }

  String get _timeLabel {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _topBar(),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _cameraView(),
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            bg.withValues(alpha: .72),
                            Colors.transparent,
                            Colors.transparent,
                            bg.withValues(alpha: .92),
                          ],
                          stops: const [0, .24, .58, 1],
                        ),
                      ),
                    ),
                  ),
                  _cameraHud(),
                ],
              ),
            ),
            _roundRunning ? _gameControls() : _bottomPanel(),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              border: Border.all(color: neonCyan.withValues(alpha: .8)),
              borderRadius: BorderRadius.circular(12),
              color: neonCyan.withValues(alpha: .08),
            ),
            child: const Icon(Icons.bolt, color: neonCyan),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('NEON ARENA X',
                    style: TextStyle(
                      letterSpacing: 2.1,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    )),
                Text('REAL-WORLD PARTY MODE',
                    style: TextStyle(
                      color: neonCyan,
                      fontSize: 9,
                      letterSpacing: 1.5,
                    )),
              ],
            ),
          ),
          _pill('BETA', neonPurple),
        ],
      ),
    );
  }

  Widget _cameraView() {
    if (_cameraLoading) {
      return const Center(
        child: CircularProgressIndicator(color: neonCyan),
      );
    }
    if (_camera == null || !_camera!.value.isInitialized) {
      return Container(
        color: const Color(0xFF101729),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.no_photography_outlined,
                size: 48, color: neonCyan),
            const SizedBox(height: 12),
            Text(_cameraMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                setState(() {
                  _cameraLoading = true;
                  _cameraMessage = 'Preparing camera…';
                });
                _initCamera();
              },
              child: const Text('RETRY CAMERA'),
            ),
          ],
        ),
      );
    }
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: _camera!.value.previewSize!.height,
          height: _camera!.value.previewSize!.width,
          child: CameraPreview(_camera!),
        ),
      ),
    );
  }

  Widget _cameraHud() {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _glassTag(Icons.circle, 'CAM LIVE', const Color(0xFFFF5577)),
              const Spacer(),
              _glassTag(Icons.people_alt_outlined, '4 PLAYER ROOM', neonCyan),
            ],
          ),
          const Spacer(),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: bg.withValues(alpha: .72),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: neonCyan.withValues(alpha: .55)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _roundRunning ? 'ROUND IN PROGRESS' : 'CAMERA VIEW',
                    style: const TextStyle(
                      color: neonCyan,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                      fontSize: 11,
                    ),
                  ),
                  if (_roundRunning) ...[
                    const SizedBox(height: 16),
                    _energyEmitter(),
                  ],
                ],
              ),
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(child: _statCard('ROUND TIMER', _timeLabel, Icons.timer)),
              const SizedBox(width: 9),
              Expanded(child: _statCard('PULSE FX', '$_pulseCount', Icons.auto_awesome)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bottomPanel() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      decoration: const BoxDecoration(
        color: Color(0xFF0C1221),
        border: Border(top: BorderSide(color: Color(0x4436DFFF))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('PLAYERS',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.8,
                  )),
              const Spacer(),
              Text('LOBBY • 1/4 CONNECTED',
                  style: TextStyle(color: Colors.white.withValues(alpha: .5), fontSize: 10)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: players.map((p) => Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: _playerTile(p),
              ),
            )).toList(),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _modeButton('TEAM VS TEAM'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _modeButton('FREE FOR ALL'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _roundRunning ? _stopRound : _startRound,
                  icon: Icon(_roundRunning ? Icons.stop : Icons.play_arrow),
                  label: Text(_roundRunning ? 'END ROUND' : 'START DEMO ROUND'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: neonCyan,
                    side: const BorderSide(color: neonCyan),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: () => setState(() => _pulseCount++),
                  style: FilledButton.styleFrom(
                    backgroundColor: neonPurple,
                    foregroundColor: Colors.white,
                  ),
                  child: const Icon(Icons.auto_awesome),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            'Prototype: camera + lobby HUD + local demo timer. No camera-based targeting or real-person hit detection.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withValues(alpha: .42), fontSize: 9),
          ),
        ],
      ),
    );
  }

  Widget _energyEmitter() {
    return Container(
      width: 156,
      height: 104,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [neonCyan.withValues(alpha: .20), neonPurple.withValues(alpha: .20)],
        ),
        border: Border.all(color: neonCyan.withValues(alpha: .85), width: 1.5),
        boxShadow: [
          BoxShadow(color: neonCyan.withValues(alpha: .22), blurRadius: 22, spreadRadius: 2),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(top: 9, child: Text('NEON EMITTER', style: TextStyle(color: neonCyan, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.5))),
          Icon(Icons.bolt, size: 58, color: neonCyan.withValues(alpha: .95)),
          Positioned(bottom: 8, child: Text('VIRTUAL FX MODULE', style: TextStyle(color: Colors.white.withValues(alpha: .72), fontSize: 7, letterSpacing: 1.2))),
        ],
      ),
    );
  }

  Widget _gameControls() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      decoration: const BoxDecoration(
        color: Color(0xFF0C1221),
        border: Border(top: BorderSide(color: Color(0x4436DFFF))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Expanded(child: Text('ARENA CONTROLS', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5))),
              Text('PULSES: $_pulseCount', style: const TextStyle(color: neonCyan, fontSize: 10, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _focusMode = !_focusMode),
                  icon: Icon(_focusMode ? Icons.center_focus_strong : Icons.center_focus_weak),
                  label: Text(_focusMode ? 'FOCUS ON' : 'FOCUS'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _focusMode ? neonPurple : neonCyan,
                    side: BorderSide(color: _focusMode ? neonPurple : neonCyan),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => setState(() => _pulseCount++),
                  icon: const Icon(Icons.bolt),
                  label: const Text('PULSE FX'),
                  style: FilledButton.styleFrom(
                    backgroundColor: neonPurple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Text(_focusMode ? 'Virtual arena focus enabled' : 'Virtual effects only • camera remains a live view', style: const TextStyle(color: Colors.white54, fontSize: 9))),
              TextButton.icon(
                onPressed: _stopRound,
                icon: const Icon(Icons.stop_circle_outlined, size: 17),
                label: const Text('END ROUND'),
                style: TextButton.styleFrom(foregroundColor: const Color(0xFFFF6B83)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _modeButton(String label) {
    final selected = _mode == label;
    return OutlinedButton(
      onPressed: () => setState(() => _mode = label),
      style: OutlinedButton.styleFrom(
        foregroundColor: selected ? neonCyan : Colors.white60,
        side: BorderSide(color: selected ? neonCyan : Colors.white24),
        backgroundColor: selected ? neonCyan.withValues(alpha: .08) : Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 11),
      ),
      child: Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _playerTile(_Player player) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF151D30),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: player.color.withValues(alpha: .65)),
      ),
      child: Column(
        children: [
          Icon(Icons.person, color: player.color, size: 19),
          const SizedBox(height: 4),
          Text(player.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          Text('READY',
              style: TextStyle(color: player.color, fontSize: 8, letterSpacing: .7)),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: .82),
        border: Border.all(color: neonCyan.withValues(alpha: .38)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: neonCyan, size: 19),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 8, color: Colors.white60)),
                Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassTag(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: .78),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: .7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 9, color: color),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _pill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: .7)),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold)),
    );
  }
}

class _Player {
  final String name;
  final Color color;
  final int health;
  const _Player(this.name, this.color, this.health);
}
