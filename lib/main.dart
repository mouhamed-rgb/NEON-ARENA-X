import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens.dart';
import 'ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const NeonApp());
}

class NeonApp extends StatelessWidget {
  const NeonApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'NEON ARENA X',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(useMaterial3: true).copyWith(
          scaffoldBackgroundColor: bg,
          colorScheme: const ColorScheme.dark(primary: cyan, secondary: purple),
        ),
        home: const HomeScreen(),
      );
}
