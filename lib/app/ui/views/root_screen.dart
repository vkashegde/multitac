import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/game_controller.dart';
import '../widgets/animated_backdrop.dart';
import 'config_required_view.dart';
import 'game_room_view.dart';
import 'lobby_view.dart';

class RootScreen extends StatelessWidget {
  const RootScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<GameController>();
    return Scaffold(
      body: Stack(
        children: [
          const AnimatedBackdrop(),
          SafeArea(
            child: controller.isReady
                ? Obx(() {
                    final code = controller.roomCode.value;
                    if (code == null) {
                      return const LobbyView();
                    }
                    return const GameRoomView();
                  })
                : const ConfigRequiredView(),
          ),
        ],
      ),
    );
  }
}
