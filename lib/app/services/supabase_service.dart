import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/game_constants.dart';

class SupabaseService {
  static Future<SupabaseService> init() async {
    if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
      return SupabaseService._(null);
    }
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
    return SupabaseService._(Supabase.instance.client);
  }

  SupabaseService._(this.client);

  final SupabaseClient? client;

  bool get isReady => client != null;
}
