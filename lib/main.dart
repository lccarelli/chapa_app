import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'shared/config/app_config.dart';
import 'shared/theme/chapa_theme.dart';
import 'features/auth/ui/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
  );

  runApp(const ProviderScope(child: ChapaApp()));
}

class ChapaApp extends StatelessWidget {
  const ChapaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Taller Chapa',
      debugShowCheckedModeBanner: false,
      theme: ChapaColors.buildTheme(ChapaColors.defaultTheme).copyWith(
        textTheme: GoogleFonts.interTextTheme(),
      ),
      home: const AppRouter(),
    );
  }
}
