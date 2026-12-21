import 'package:flutter/material.dart';

const bg = Color(0xFF05060F);
const cyan = Color(0xFF00F0FF);
const purple = Color(0xFFB44CFF);

class NeonButton extends StatelessWidget {
  const NeonButton(this.label, this.onTap,
      {super.key, this.color = cyan, this.active = false});
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final bool active;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(6),
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            foregroundColor: active ? bg : color,
            backgroundColor: active ? color : bg.withValues(alpha: .7),
            side: BorderSide(color: color, width: 2),
            shadowColor: color,
            elevation: 8,
            shape: const BeveledRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(12))),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
          ),
          child: Text(label,
              style: const TextStyle(
                  fontWeight: FontWeight.w900, letterSpacing: 2)),
        ),
      );
}

class NeonPage extends StatelessWidget {
  const NeonPage(this.title, this.children, {super.key});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: bg, title: Text(title)),
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(24), children: children),
        ),
      );
}
