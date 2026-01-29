import 'package:flutter/material.dart';

import '../../constants/game_constants.dart';

class BoardTile extends StatelessWidget {
  const BoardTile({
    super.key,
    required this.value,
    required this.onTap,
    required this.isActive,
  });

  final String? value;
  final VoidCallback onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final color = symbolColor(value);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isActive && value == null ? onTap : null,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              colors: [
                Colors.white.withOpacity(0.08),
                Colors.white.withOpacity(0.02),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: Colors.white12),
          ),
          child: Center(
            child: Text(
              value ?? '',
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    color: color ?? Colors.white54,
                    fontSize: 48,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
