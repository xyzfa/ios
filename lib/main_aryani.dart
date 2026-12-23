
import 'package:flutter/material.dart';

import 'pages/navigasi.dart';
import 'theme/reloop_theme.dart';

void main() {
  runApp(const ReloopApp());
}

class ReloopApp extends StatelessWidget {
  const ReloopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Reloop',
      theme: reloopTheme,
      home: const Navigasi(),
    );
  }
}
