import 'package:flutter/material.dart';

import '../../models/player.dart';

class TurnBanner extends StatelessWidget {
  const TurnBanner({
    super.key,
    required this.currentPlayer,
    required this.remainingSeconds,
    required this.isMyTurn,
    required this.status,
  });

  final Player? currentPlayer;
  final int remainingSeconds;
  final bool isMyTurn;
  final String status;

  @override
  Widget build(BuildContext context) {
    if (status == 'waiting') {
      return _banner(
        context,
        'Waiting for players to start.',
        Icons.hourglass_empty,
      );
    }
    if (status == 'finished') {
      return _banner(context, 'Round finished.', Icons.flag);
    }
    final name = currentPlayer?.name ?? 'Player';
    final seconds = remainingSeconds.toString().padLeft(2, '0');
    return _banner(
      context,
      isMyTurn ? 'Your turn. $seconds s left' : '$name plays ($seconds s)',
      Icons.timer_outlined,
    );
  }

  Widget _banner(BuildContext context, String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.purpleAccent.withOpacity(0.3),
            Colors.deepPurple.withOpacity(0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white70),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}
