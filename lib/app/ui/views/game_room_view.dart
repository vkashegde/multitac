import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../constants/game_constants.dart';
import '../../controllers/game_controller.dart';
import '../widgets/board_tile.dart';
import '../widgets/glass_card.dart';
import '../widgets/player_row.dart';
import '../widgets/status_pill.dart';
import '../widgets/turn_banner.dart';
import '../widgets/winner_banner.dart';

class GameRoomView extends StatelessWidget {
  const GameRoomView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<GameController>();
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 900;
        final horizontalPadding = 48.0;
        final verticalPadding = 48.0;
        final availableWidth = constraints.maxWidth - horizontalPadding;
        final availableHeight = constraints.maxHeight - verticalPadding;
        final isTightHeight = availableHeight < 720;
        final outerPadding = isTightHeight ? 16.0 : 24.0;
        final sectionGap = isTightHeight ? 16.0 : 24.0;
        final boardPadding = isTightHeight ? 12.0 : 18.0;
        final sidePadding = isTightHeight ? 14.0 : 18.0;
        final maxBoardByWidth =
            isWide ? (availableWidth - 320 - sectionGap) : availableWidth;
        final reservedHeight = isWide
            ? (isTightHeight ? 220.0 : 260.0)
            : (isTightHeight ? 300.0 : 340.0);
        final maxBoardByHeight = availableHeight - reservedHeight;
        final rawBoardExtent = min(maxBoardByWidth, maxBoardByHeight);
        final boardExtent =
            rawBoardExtent <= 0 ? 0.0 : rawBoardExtent.toDouble();
        final tileSpacing =
            boardExtent < 320 ? 6.0 : (isTightHeight ? 8.0 : 12.0);
        return Padding(
          padding: EdgeInsets.all(outerPadding),
          child: isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildBoardSection(
                        context,
                        controller,
                        boardExtent: boardExtent,
                        boardPadding: boardPadding,
                        tileSpacing: tileSpacing,
                      ),
                    ),
                    SizedBox(width: sectionGap),
                    SizedBox(
                      width: 320,
                      child: _buildSidePanel(
                        context,
                        controller,
                        sidePadding: sidePadding,
                        sectionGap: isTightHeight ? 12 : 16,
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    _buildBoardSection(
                      context,
                      controller,
                      boardExtent: boardExtent,
                      boardPadding: boardPadding,
                      tileSpacing: tileSpacing,
                    ),
                    SizedBox(height: sectionGap),
                    _buildSidePanel(
                      context,
                      controller,
                      sidePadding: sidePadding,
                      sectionGap: isTightHeight ? 12 : 16,
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildBoardSection(
    BuildContext context,
    GameController controller,
    {
    required double boardExtent,
    required double boardPadding,
    required double tileSpacing,
  }
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(
          () => Row(
            children: [
              Text(
                'Room ${controller.roomCode.value ?? ''}',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(width: 12),
              IconButton(
                tooltip: 'Copy code',
                onPressed: () async {
                  final code = controller.roomCode.value;
                  if (code == null) return;
                  await Clipboard.setData(ClipboardData(text: code));
                  Get.snackbar(
                    'Copied',
                    'Room code copied to clipboard.',
                  );
                },
                icon: const Icon(Icons.copy_all_outlined),
              ),
              const Spacer(),
              StatusPill(status: controller.status.value),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          padding: EdgeInsets.all(boardPadding),
          child: Column(
            children: [
              GetBuilder<GameController>(
                id: 'timer',
                builder: (controller) {
                  return TurnBanner(
                    currentPlayer: controller.currentPlayer,
                    remainingSeconds: controller.remainingSecondsRx.value,
                    isMyTurn: controller.isMyTurn,
                    status: controller.status.value,
                  );
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: boardExtent,
                height: boardExtent,
                child: Obx(() {
                  final cells = controller.board.toList(growable: false);
                  final isActiveTurn =
                      controller.isMyTurn && controller.status.value == 'playing';
                  return GridView.builder(
                    itemCount: boardSize * boardSize,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: boardSize,
                      crossAxisSpacing: tileSpacing,
                      mainAxisSpacing: tileSpacing,
                    ),
                    itemBuilder: (context, index) {
                      final value = cells[index];
                      return BoardTile(
                        value: value,
                        isActive: isActiveTurn,
                        onTap: () => controller.playMove(index),
                      );
                    },
                  );
                }),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSidePanel(
    BuildContext context,
    GameController controller,
    {
    required double sidePadding,
    required double sectionGap,
  }
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassCard(
          padding: EdgeInsets.all(sidePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Players',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Obx(
                () => Column(
                  children: controller.players
                      .map(
                        (player) => PlayerRow(
                          player: player,
                          isHost: controller.hostId.value == player.id,
                          isCurrent: controller.currentPlayer?.id == player.id,
                          isMe: controller.playerId.value == player.id,
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 16),
              Obx(
                () => WinnerBanner(
                  status: controller.status.value,
                  winnerSymbol: controller.winnerSymbol.value,
                  players: controller.players,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: sectionGap),
        GlassCard(
          padding: EdgeInsets.all(sidePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Obx(
                () {
                  final me = controller.me;
                  return Text(
                    me == null
                        ? 'Your seat'
                        : 'You are ${me.name} (${me.symbol})',
                    style: Theme.of(context).textTheme.titleLarge,
                  );
                },
              ),
              const SizedBox(height: 12),
              Obx(
                () {
                  final isBotMode = controller.isBotGame.value;
                  final canStart = !isBotMode &&
                      controller.status.value == 'waiting' &&
                      controller.players.length >= 2 &&
                      controller.hostId.value == controller.playerId.value;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isBotMode
                            ? 'Bot match in progress.'
                            : controller.status.value == 'waiting'
                                ? 'Waiting for players...'
                                : 'Round in progress.',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: Colors.white70,
                            ),
                      ),
                      const SizedBox(height: 12),
                      if (!isBotMode)
                        FilledButton.icon(
                          onPressed: canStart ? controller.startGame : null,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Start game'),
                        ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: controller.leaveRoom,
                        icon: const Icon(Icons.exit_to_app),
                        label: const Text('Leave room'),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: controller.status.value == 'finished'
                            ? controller.resetGame
                            : null,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reset board'),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
