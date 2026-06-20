import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/theme/app_theme.dart';
import 'screens/feed/feed_screen.dart';

// TODO: move these to a .env or build config before shipping
const _supabaseUrl = 'https://kqvkhbgjaxfojypqtoou.supabase.co';
const _supabaseAnonKey = 'sb_publishable_iH8VjnupnbaNvsE4ODad3Q_kcdZOb_w';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: _supabaseUrl,
    publishableKey: _supabaseAnonKey,
  );

  runApp(
    const ProviderScope(
      child: RiverpondApp(),
    ),
  );
}

class RiverpondApp extends StatelessWidget {
  const RiverpondApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Riverpond',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: const FeedScreen(),
    );
  }
}
