import 'package:flutter/material.dart';

import '../../models/player.dart';
import '../../utils/iterable_x.dart';

class WinnerBanner extends StatelessWidget {
  const WinnerBanner({
    super.key,
    required this.status,
    required this.winnerSymbol,
    required this.players,
  });

  final String status;
  final String? winnerSymbol;
  final List<Player> players;

  @override
  Widget build(BuildContext context) {
    if (status != 'finished') {
      return const SizedBox.shrink();
    }
    if (winnerSymbol == null) {
      return const SizedBox.shrink();
    }
    String message;
    if (winnerSymbol == 'draw') {
      message = 'It\'s a draw. Everybody wins.';
    } else {
      final winner = players.firstWhereOrNull(
        (player) => player.symbol == winnerSymbol,
      );
      message = winner == null
          ? 'Winner: $winnerSymbol'
          : '${winner.name} takes the round!';
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.greenAccent.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.greenAccent.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.emoji_events, color: Colors.greenAccent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}
