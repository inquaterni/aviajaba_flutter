import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'screens/airplane_list_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AviaJabaApp());
}

class AviaJabaApp extends StatelessWidget {
  const AviaJabaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AviaJaba – Fleet Control',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.themeData,
      home: const AirplaneListScreen(),
    );
  }
}
