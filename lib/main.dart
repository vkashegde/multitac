import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app/controllers/game_controller.dart';
import 'app/services/supabase_service.dart';
import 'app/theme/app_theme.dart';
import 'app/ui/views/root_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final supabase = await SupabaseService.init();
  runApp(MainApp(service: supabase));
}

class MainApp extends StatelessWidget {
  const MainApp({super.key, required this.service});

  final SupabaseService service;

  @override
  Widget build(BuildContext context) {
    Get.put(GameController(service.client), permanent: true);
    return GetMaterialApp(
      title: 'MultiTac',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const RootScreen(),
    );
  }
}
