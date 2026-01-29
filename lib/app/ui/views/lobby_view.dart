import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/game_controller.dart';
import '../widgets/glass_card.dart';

class LobbyView extends StatefulWidget {
  const LobbyView({super.key});

  @override
  State<LobbyView> createState() => _LobbyViewState();
}

class _LobbyViewState extends State<LobbyView> {
  final _createNameController = TextEditingController();
  final _joinNameController = TextEditingController();
  final _codeController = TextEditingController();
  int _selectedMaxPlayers = 2;

  @override
  void dispose() {
    _createNameController.dispose();
    _joinNameController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<GameController>();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 980),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 32),
              Text(
                'MultiTac Arena',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Up to 4 players. Every turn is 10 seconds. Blink and you miss it.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Colors.white70,
                    ),
              ),
              const SizedBox(height: 32),
              GlassCard(
                padding: const EdgeInsets.all(24),
                child: DefaultTabController(
                  length: 2,
                  child: Column(
                    children: [
                      const TabBar(
                        tabs: [
                          Tab(text: 'Create'),
                          Tab(text: 'Join'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 320,
                        child: TabBarView(
                          children: [
                            _buildCreateTab(controller),
                            _buildJoinTab(controller),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCreateTab(GameController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _createNameController,
          decoration: const InputDecoration(
            labelText: 'Your display name',
            prefixIcon: Icon(Icons.person_outline),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Max players',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          children: [2, 3, 4].map((count) {
            final isSelected = _selectedMaxPlayers == count;
            return ChoiceChip(
              label: Text('$count players'),
              selected: isSelected,
              onSelected: (_) => setState(() => _selectedMaxPlayers = count),
            );
          }).toList(),
        ),
        const Spacer(),
        Obx(
          () => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: controller.isLoading.value
                    ? null
                    : () {
                        final name = _createNameController.text.trim();
                        if (name.isEmpty) {
                          Get.snackbar(
                            'Missing name',
                            'Add a name to create a room.',
                          );
                          return;
                        }
                        controller.createRoom(
                          name: name,
                          maxPlayers: _selectedMaxPlayers,
                        );
                      },
                icon: const Icon(Icons.rocket_launch),
                label: controller.isLoading.value
                    ? const Text('Creating...')
                    : const Text('Create Room'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: controller.isLoading.value
                    ? null
                    : () {
                        final name = _createNameController.text.trim();
                        if (name.isEmpty) {
                          Get.snackbar(
                            'Missing name',
                            'Add a name to start vs bot.',
                          );
                          return;
                        }
                        controller.createBotRoom(name: name);
                      },
                icon: const Icon(Icons.smart_toy_outlined),
                label: const Text('Play vs Bot'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildJoinTab(GameController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _joinNameController,
          decoration: const InputDecoration(
            labelText: 'Your display name',
            prefixIcon: Icon(Icons.person_outline),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _codeController,
          decoration: const InputDecoration(
            labelText: 'Room code',
            prefixIcon: Icon(Icons.key_outlined),
          ),
          textCapitalization: TextCapitalization.characters,
        ),
        const Spacer(),
        Obx(
          () => FilledButton.icon(
            onPressed: controller.isLoading.value
                ? null
                : () {
                    final name = _joinNameController.text.trim();
                    final code = _codeController.text.trim().toUpperCase();
                    if (name.isEmpty || code.isEmpty) {
                      Get.snackbar(
                        'Missing details',
                        'Provide a name and room code.',
                      );
                      return;
                    }
                    controller.joinRoom(name: name, code: code);
                  },
            icon: const Icon(Icons.login),
            label: controller.isLoading.value
                ? const Text('Joining...')
                : const Text('Join Room'),
          ),
        ),
      ],
    );
  }
}
