import 'package:flutter/material.dart';

import '../../constants/game_constants.dart';
import '../../models/player.dart';
import 'tag_label.dart';

class PlayerRow extends StatelessWidget {
  const PlayerRow({
    super.key,
    required this.player,
    required this.isHost,
    required this.isCurrent,
    required this.isMe,
  });

  final Player player;
  final bool isHost;
  final bool isCurrent;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final symbolColorValue = symbolColor(player.symbol) ?? Colors.white70;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCurrent ? Colors.purpleAccent : Colors.white10,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: symbolColorValue.withOpacity(0.2),
            child: Text(
              player.symbol,
              style: TextStyle(color: symbolColorValue),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.name,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                Row(
                  children: [
                    if (isHost)
                      const TagLabel(label: 'Host', color: Colors.amber),
                    if (isCurrent)
                      const TagLabel(
                        label: 'Now',
                        color: Colors.purpleAccent,
                      ),
                    if (isMe)
                      const TagLabel(
                        label: 'You',
                        color: Colors.lightBlueAccent,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
