import 'package:flutter/material.dart';

import '../widgets/glass_card.dart';

class ConfigRequiredView extends StatelessWidget {
  const ConfigRequiredView({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: GlassCard(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Connect Supabase',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              const Text(
                'Add SUPABASE_URL and SUPABASE_ANON_KEY as --dart-define values '
                'when you run the app. Example:\n'
                'flutter run -d chrome --dart-define=SUPABASE_URL=... '
                '--dart-define=SUPABASE_ANON_KEY=...',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
