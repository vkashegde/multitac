import 'dart:async';
import 'dart:math';

import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../constants/game_constants.dart';
import '../models/player.dart';

class GameController extends GetxController {
  GameController(this._client);

  final SupabaseClient? _client;

  bool get isReady => _client != null;

  final RxnString roomCode = RxnString();
  final RxnString playerId = RxnString();
  final RxnString playerName = RxnString();
  final RxString status = 'idle'.obs;
  final RxInt maxPlayers = 2.obs;
  final RxInt currentTurn = 0.obs;
  final Rxn<DateTime> turnEndsAt = Rxn<DateTime>();
  final RxnString winnerSymbol = RxnString();
  final RxnString hostId = RxnString();
  final RxList<Player> players = <Player>[].obs;
  final RxList<String?> board = <String?>[].obs;
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxBool isBotGame = false.obs;
  final RxnString botId = RxnString();
  final RxInt remainingSecondsRx = turnSeconds.obs;

  StreamSubscription<List<Map<String, dynamic>>>? _roomSub;
  StreamSubscription<List<Map<String, dynamic>>>? _playersSub;
  Timer? _tickTimer;
  bool _skipInFlight = false;
  bool _botThinking = false;

  SupabaseClient get _supabase => _client!;

  @override
  void onInit() {
    super.onInit();
    board.assignAll(List<String?>.filled(boardSize * boardSize, null));
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (status.value != 'playing') {
        remainingSecondsRx.value = 0;
        update(['timer']);
        return;
      }
      final next = remainingSecondsRx.value - 1;
      remainingSecondsRx.value = next < 0 ? 0 : next;
      update(['timer']);
      _maybeSkipTurn();
    });
  }

  @override
  void onClose() {
    _roomSub?.cancel();
    _playersSub?.cancel();
    _tickTimer?.cancel();
    super.onClose();
  }

  Player? get me => players.firstWhereOrNull((player) => player.id == playerId.value);

  Player? get currentPlayer =>
      players.firstWhereOrNull((player) => player.order == currentTurn.value);

  bool get isMyTurn => me != null && currentPlayer?.id == me!.id;

  bool get isBotTurn => botId.value != null && currentPlayer?.id == botId.value;

  int get remainingSeconds {
    return remainingSecondsRx.value;
  }

  Future<void> createRoom({required String name, required int maxPlayers}) async {
    if (!isReady) return;
    _clearError();
    isLoading.value = true;
    try {
      final creatorId = const Uuid().v4();
      final roomCode = await _createRoomCode();
      await _supabase.from('rooms').insert({
        'code': roomCode,
        'status': 'waiting',
        'max_players': maxPlayers,
        'current_turn': 0,
        'turn_ends_at': null,
        'winner_symbol': null,
        'host_id': creatorId,
        'board': List.filled(boardSize * boardSize, null),
      });
      await _supabase.from('room_players').insert({
        'id': creatorId,
        'room_code': roomCode,
        'name': name,
        'symbol': symbols[0],
        'order_index': 0,
      });
      _setLocalPlayer(creatorId, name, roomCode);
      isBotGame.value = false;
      botId.value = null;
      await _subscribeToRoom(roomCode);
    } catch (error) {
      _setError('Failed to create room. ${_friendlyError(error)}');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> joinRoom({required String code, required String name}) async {
    if (!isReady) return;
    _clearError();
    isLoading.value = true;
    try {
      final room = await _supabase.from('rooms').select().eq('code', code).maybeSingle();
      if (room == null) {
        _setError('Room not found.');
        return;
      }
      if (room['status'] != 'waiting') {
        _setError('Room already started.');
        return;
      }
      final playersRows = await _supabase.from('room_players').select().eq('room_code', code);
      final currentCount = playersRows.length;
      final maxPlayers = room['max_players'] as int? ?? 2;
      if (currentCount >= maxPlayers) {
        _setError('Room is full.');
        return;
      }
      final joinerId = const Uuid().v4();
      await _supabase.from('room_players').insert({
        'id': joinerId,
        'room_code': code,
        'name': name,
        'symbol': symbols[currentCount],
        'order_index': currentCount,
      });
      _setLocalPlayer(joinerId, name, code);
      isBotGame.value = false;
      botId.value = null;
      await _subscribeToRoom(code);
    } catch (error) {
      _setError('Failed to join room. ${_friendlyError(error)}');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> leaveRoom() async {
    if (!isReady) return;
    final code = roomCode.value;
    final leavingId = playerId.value;
    if (code == null || leavingId == null) return;
    try {
      await _supabase.from('room_players').delete().eq('id', leavingId);
      if (hostId.value == leavingId) {
        final remaining = players.where((player) => player.id != leavingId);
        if (remaining.isNotEmpty) {
          await _supabase.from('rooms').update({'host_id': remaining.first.id}).eq('code', code);
        }
      }
    } catch (_) {
      // Ignore leave failures.
    } finally {
      await _unsubscribe();
      _resetLocalState();
    }
  }

  Future<void> createBotRoom({required String name}) async {
    if (!isReady) return;
    _clearError();
    isLoading.value = true;
    try {
      final creatorId = const Uuid().v4();
      final botPlayerId = const Uuid().v4();
      final roomCode = await _createRoomCode();
      final startingTurn = Random.secure().nextInt(2);
      await _supabase.from('rooms').insert({
        'code': roomCode,
        'status': 'playing',
        'max_players': 2,
        'current_turn': startingTurn,
        'turn_ends_at': DateTime.now()
            .toUtc()
            .add(const Duration(seconds: turnSeconds))
            .toIso8601String(),
        'winner_symbol': null,
        'host_id': creatorId,
        'board': List.filled(boardSize * boardSize, null),
      });
      await _supabase.from('room_players').insert([
        {
          'id': creatorId,
          'room_code': roomCode,
          'name': name,
          'symbol': symbols[0],
          'order_index': 0,
        },
        {
          'id': botPlayerId,
          'room_code': roomCode,
          'name': botName,
          'symbol': symbols[1],
          'order_index': 1,
        },
      ]);
      _setLocalPlayer(creatorId, name, roomCode);
      status.value = 'playing';
      maxPlayers.value = 2;
      currentTurn.value = startingTurn;
      hostId.value = creatorId;
      winnerSymbol.value = null;
      board.assignAll(List<String?>.filled(boardSize * boardSize, null));
      _setTurnEndsAt(DateTime.now().toUtc().add(const Duration(seconds: turnSeconds)));
      players.assignAll([
        Player(
          id: creatorId,
          name: name,
          symbol: symbols[0],
          order: 0,
          joinedAt: DateTime.now().toUtc(),
        ),
        Player(
          id: botPlayerId,
          name: botName,
          symbol: symbols[1],
          order: 1,
          joinedAt: DateTime.now().toUtc(),
        ),
      ]);
      isBotGame.value = true;
      botId.value = botPlayerId;
      if (isBotTurn) {
        _maybePlayBot();
      }
      await _subscribeToRoom(roomCode);
    } catch (error) {
      _setError('Failed to create bot room. ${_friendlyError(error)}');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> startGame() async {
    if (!isReady) return;
    if (status.value != 'waiting') return;
    final code = roomCode.value;
    if (code == null) return;
    final prevStatus = status.value;
    final prevTurn = currentTurn.value;
    final prevEndsAt = turnEndsAt.value;
    status.value = 'playing';
    currentTurn.value = 0;
    _setTurnEndsAt(DateTime.now().toUtc().add(const Duration(seconds: turnSeconds)));
    try {
      await _supabase
          .from('rooms')
          .update({'status': 'playing', 'current_turn': 0, 'turn_ends_at': _nextTurnEndsAt()})
          .eq('code', code)
          .eq('status', 'waiting');
    } catch (error) {
      status.value = prevStatus;
      currentTurn.value = prevTurn;
      _setTurnEndsAt(prevEndsAt);
      _setError('Failed to start game. ${_friendlyError(error)}');
    }
  }

  Future<void> playMove(int index) async {
    if (!isReady) return;
    if (status.value != 'playing') return;
    if (!isMyTurn) return;
    if (index < 0 || index >= board.length) return;
    if (board[index] != null) return;
    final code = roomCode.value;
    final symbol = me?.symbol;
    if (code == null || symbol == null) return;
    final prevBoard = List<String?>.from(board);
    final prevTurn = currentTurn.value;
    final prevEndsAt = turnEndsAt.value;
    final prevStatus = status.value;
    final prevWinner = winnerSymbol.value;
    final updatedBoard = List<String?>.from(board);
    updatedBoard[index] = symbol;
    final winner = _checkWinner(updatedBoard);
    final nextTurn = _nextTurn();
    final updates = {
      'board': updatedBoard,
      'current_turn': nextTurn,
      'turn_ends_at': _nextTurnEndsAt(),
      'winner_symbol': null,
    };
    board.assignAll(updatedBoard);
    currentTurn.value = nextTurn;
    if (winner != null) {
      status.value = 'finished';
      winnerSymbol.value = winner;
      _setTurnEndsAt(null);
    } else if (!_hasMovesLeft(updatedBoard)) {
      status.value = 'finished';
      winnerSymbol.value = 'draw';
      _setTurnEndsAt(null);
    } else {
      _setTurnEndsAt(DateTime.now().toUtc().add(const Duration(seconds: turnSeconds)));
    }
    if (winner != null) {
      updates['status'] = 'finished';
      updates['winner_symbol'] = winner;
      updates['turn_ends_at'] = null;
    } else if (!_hasMovesLeft(updatedBoard)) {
      updates['status'] = 'finished';
      updates['winner_symbol'] = 'draw';
      updates['turn_ends_at'] = null;
    }
    if (isBotGame.value) {
      _maybePlayBot();
      return;
    }
    try {
      await _supabase
          .from('rooms')
          .update(updates)
          .eq('code', code)
          .eq('current_turn', prevTurn)
          .eq('status', 'playing');
    } catch (error) {
      if (!isBotGame.value) {
        board.assignAll(prevBoard);
        currentTurn.value = prevTurn;
        status.value = prevStatus;
        winnerSymbol.value = prevWinner;
        _setTurnEndsAt(prevEndsAt);
        _setError('Move failed. ${_friendlyError(error)}');
      }
    }
  }

  Future<void> resetGame() async {
    if (!isReady) return;
    final code = roomCode.value;
    if (code == null) return;
    final prevBoard = List<String?>.from(board);
    final prevTurn = currentTurn.value;
    final prevStatus = status.value;
    final prevWinner = winnerSymbol.value;
    final prevEndsAt = turnEndsAt.value;

    board.assignAll(List<String?>.filled(boardSize * boardSize, null));
    currentTurn.value = 0;
    winnerSymbol.value = null;

    if (isBotGame.value) {
      status.value = 'playing';
      currentTurn.value = Random.secure().nextInt(2);
      _setTurnEndsAt(DateTime.now().toUtc().add(const Duration(seconds: turnSeconds)));
      if (isBotTurn) {
        _maybePlayBot();
      }
      return;
    }

    status.value = 'waiting';
    _setTurnEndsAt(null);

    try {
      await _supabase
          .from('rooms')
          .update({
            'status': 'waiting',
            'current_turn': 0,
            'turn_ends_at': null,
            'winner_symbol': null,
            'board': List.filled(boardSize * boardSize, null),
          })
          .eq('code', code);
    } catch (error) {
      board.assignAll(prevBoard);
      currentTurn.value = prevTurn;
      status.value = prevStatus;
      winnerSymbol.value = prevWinner;
      _setTurnEndsAt(prevEndsAt);
      _setError('Reset failed. ${_friendlyError(error)}');
    }
  }

  Future<void> _subscribeToRoom(String code) async {
    await _unsubscribe();
    await _fetchRoomState(code);
    _roomSub = _supabase
        .from('rooms')
        .stream(primaryKey: ['code'])
        .eq('code', code)
        .listen(_handleRoomSnapshot);
    _playersSub = _supabase
        .from('room_players')
        .stream(primaryKey: ['id'])
        .eq('room_code', code)
        .listen(_handlePlayersSnapshot);
  }

  Future<void> _fetchRoomState(String code) async {
    try {
      final room = await _supabase.from('rooms').select().eq('code', code).maybeSingle();
      if (room != null) {
        _handleRoomSnapshot([room]);
      }
      final rows = await _supabase.from('room_players').select().eq('room_code', code);
      if (rows.isNotEmpty) {
        _handlePlayersSnapshot(List<Map<String, dynamic>>.from(rows));
      }
    } catch (_) {
      // Ignore initial fetch failures; stream will update if available.
    }
  }

  void _handleRoomSnapshot(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) {
      return;
    }
    final room = rows.first;
    status.value = room['status'] as String? ?? 'waiting';
    maxPlayers.value = room['max_players'] as int? ?? 2;
    currentTurn.value = room['current_turn'] as int? ?? 0;
    winnerSymbol.value = room['winner_symbol'] as String?;
    hostId.value = room['host_id'] as String?;
    final boardData = room['board'] as List<dynamic>? ?? [];
    final normalized = List<String?>.filled(boardSize * boardSize, null);
    for (var i = 0; i < min(boardData.length, normalized.length); i++) {
      final value = boardData[i];
      normalized[i] = value?.toString();
    }
    board.assignAll(normalized);
    final endsAt = room['turn_ends_at'];
    if (endsAt == null) {
      _setTurnEndsAt(null);
    } else if (endsAt is String) {
      _setTurnEndsAt(DateTime.tryParse(endsAt)?.toUtc());
    } else if (endsAt is DateTime) {
      _setTurnEndsAt(endsAt.toUtc());
    }
    _maybeAutoStart();
    _maybePlayBot();
  }

  void _handlePlayersSnapshot(List<Map<String, dynamic>> rows) {
    final updated =
        rows
            .map(
              (row) => Player(
                id: row['id'] as String,
                name: row['name'] as String? ?? 'Player',
                symbol: row['symbol'] as String? ?? '?',
                order: row['order_index'] as int? ?? 0,
                joinedAt: _parseDate(row['joined_at']),
              ),
            )
            .toList()
          ..sort((a, b) => a.order.compareTo(b.order));
    players.assignAll(updated);
    _refreshBotStateFromPlayers();
    _maybeAutoStart();
    _maybePlayBot();
  }

  void _maybeAutoStart() {
    if (status.value != 'waiting') return;
    if (players.length < 2) return;
    if (players.length < maxPlayers.value) return;
    startGame();
  }

  void _maybeSkipTurn() {
    if (!isReady) return;
    if (status.value != 'playing') return;
    if (_skipInFlight) return;
    final endsAt = turnEndsAt.value;
    if (endsAt == null) return;
    if (DateTime.now().toUtc().isBefore(endsAt)) return;
    final code = roomCode.value;
    if (code == null) return;
    if (isBotGame.value) {
      currentTurn.value = _nextTurn();
      _setTurnEndsAt(DateTime.now().toUtc().add(const Duration(seconds: turnSeconds)));
      _maybePlayBot();
      return;
    }
    final prevTurn = currentTurn.value;
    final prevEndsAt = turnEndsAt.value;
    final nextTurn = _nextTurn();
    _skipInFlight = true;
    currentTurn.value = nextTurn;
    _setTurnEndsAt(DateTime.now().toUtc().add(const Duration(seconds: turnSeconds)));
    _supabase
        .from('rooms')
        .update({'current_turn': nextTurn, 'turn_ends_at': _nextTurnEndsAt()})
        .eq('code', code)
        .eq('current_turn', prevTurn)
        .eq('status', 'playing')
        .then((_) => _skipInFlight = false)
        .catchError((_, __) {
          currentTurn.value = prevTurn;
          _setTurnEndsAt(prevEndsAt);
          _skipInFlight = false;
          return false;
        });
  }

  void _maybePlayBot() {
    if (!isBotGame.value) return;
    if (status.value != 'playing') return;
    if (botId.value == null) return;
    if (hostId.value != playerId.value) return;
    if (!isBotTurn) return;
    if (_botThinking) return;
    final botPlayer = currentPlayer;
    if (botPlayer == null) return;
    final opponentSymbol = _opponentSymbol(botPlayer.id) ?? symbols[0];
    final nextMove = _selectBotMove(board, botPlayer.symbol, opponentSymbol);
    if (nextMove == null) return;
    _botThinking = true;
    Future.delayed(const Duration(milliseconds: 650), () async {
      if (!isBotGame.value) {
        _botThinking = false;
        return;
      }
      if (status.value != 'playing') {
        _botThinking = false;
        return;
      }
      if (!isBotTurn) {
        _botThinking = false;
        return;
      }
      if (board[nextMove] != null) {
        _botThinking = false;
        return;
      }
      final code = roomCode.value;
      if (code == null) {
        _botThinking = false;
        return;
      }
      final prevBoard = List<String?>.from(board);
      final prevTurn = currentTurn.value;
      final prevEndsAt = turnEndsAt.value;
      final prevStatus = status.value;
      final prevWinner = winnerSymbol.value;
      final updatedBoard = List<String?>.from(board);
      updatedBoard[nextMove] = botPlayer.symbol;
      final winner = _checkWinner(updatedBoard);
      final nextTurn = _nextTurn();
      final updates = {
        'board': updatedBoard,
        'current_turn': nextTurn,
        'turn_ends_at': _nextTurnEndsAt(),
        'winner_symbol': null,
      };
      board.assignAll(updatedBoard);
      currentTurn.value = nextTurn;
      if (winner != null) {
        status.value = 'finished';
        winnerSymbol.value = winner;
        _setTurnEndsAt(null);
      } else if (!_hasMovesLeft(updatedBoard)) {
        status.value = 'finished';
        winnerSymbol.value = 'draw';
        _setTurnEndsAt(null);
      } else {
        _setTurnEndsAt(DateTime.now().toUtc().add(const Duration(seconds: turnSeconds)));
      }
      if (winner != null) {
        updates['status'] = 'finished';
        updates['winner_symbol'] = winner;
        updates['turn_ends_at'] = null;
      } else if (!_hasMovesLeft(updatedBoard)) {
        updates['status'] = 'finished';
        updates['winner_symbol'] = 'draw';
        updates['turn_ends_at'] = null;
      }
      if (isBotGame.value) {
        _botThinking = false;
        return;
      }
      try {
        await _supabase
            .from('rooms')
            .update(updates)
            .eq('code', code)
            .eq('current_turn', prevTurn)
            .eq('status', 'playing');
      } catch (_) {
        // Ignore bot errors; the timer will advance if needed.
        board.assignAll(prevBoard);
        currentTurn.value = prevTurn;
        status.value = prevStatus;
        winnerSymbol.value = prevWinner;
        _setTurnEndsAt(prevEndsAt);
      } finally {
        _botThinking = false;
      }
    });
  }

  int _nextTurn() {
    if (players.isEmpty) return 0;
    final next = currentTurn.value + 1;
    return next >= players.length ? 0 : next;
  }

  Future<void> _unsubscribe() async {
    await _roomSub?.cancel();
    await _playersSub?.cancel();
    _roomSub = null;
    _playersSub = null;
  }

  void _setLocalPlayer(String id, String name, String code) {
    roomCode.value = code;
    playerId.value = id;
    playerName.value = name;
  }

  void _resetLocalState() {
    roomCode.value = null;
    playerId.value = null;
    playerName.value = null;
    status.value = 'idle';
    currentTurn.value = 0;
    turnEndsAt.value = null;
    winnerSymbol.value = null;
    hostId.value = null;
    players.clear();
    board.assignAll(List<String?>.filled(boardSize * boardSize, null));
    isBotGame.value = false;
    botId.value = null;
    remainingSecondsRx.value = 0;
  }

  Future<String> _createRoomCode() async {
    final random = Random.secure();
    for (var i = 0; i < 6; i++) {
      final code = List.generate(6, (_) {
        const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
        return alphabet[random.nextInt(alphabet.length)];
      }).join();
      try {
        final existing = await _supabase
            .from('rooms')
            .select('code')
            .eq('code', code)
            .maybeSingle();
        if (existing == null) {
          return code;
        }
      } catch (_) {
        return code;
      }
    }
    throw Exception('Could not generate room code.');
  }

  void _setError(String message) {
    errorMessage.value = message;
    if (message.isNotEmpty) {
      Get.snackbar('Heads up', message, snackPosition: SnackPosition.BOTTOM);
    }
  }

  void _clearError() {
    errorMessage.value = '';
  }

  String _friendlyError(Object error) {
    if (error is PostgrestException) {
      return error.message;
    }
    return error.toString();
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value.toUtc();
    if (value is String) return DateTime.tryParse(value)?.toUtc();
    return null;
  }

  String? _checkWinner(List<String?> board) {
    const winLines = [
      [0, 1, 2],
      [3, 4, 5],
      [6, 7, 8],
      [0, 3, 6],
      [1, 4, 7],
      [2, 5, 8],
      [0, 4, 8],
      [2, 4, 6],
    ];
    for (final line in winLines) {
      final a = board[line[0]];
      final b = board[line[1]];
      final c = board[line[2]];
      if (a != null && a == b && a == c) {
        return a;
      }
    }
    return null;
  }

  bool _hasMovesLeft(List<String?> board) {
    return board.any((cell) => cell == null);
  }

  void _setTurnEndsAt(DateTime? value) {
    turnEndsAt.value = value;
    if (value == null) {
      remainingSecondsRx.value = 0;
    } else {
      remainingSecondsRx.value = turnSeconds;
    }
  }

  void _refreshBotStateFromPlayers() {
    if (isBotGame.value && botId.value != null) {
      return;
    }
    final botPlayer = players.firstWhereOrNull((player) => player.name == botName);
    if (botPlayer != null) {
      isBotGame.value = true;
      botId.value = botPlayer.id;
    }
  }

  String _nextTurnEndsAt() {
    return DateTime.now().toUtc().add(const Duration(seconds: turnSeconds)).toIso8601String();
  }

  String? _opponentSymbol(String botPlayerId) {
    for (final player in players) {
      if (player.id != botPlayerId) {
        return player.symbol;
      }
    }
    return null;
  }

  int? _selectBotMove(List<String?> board, String botSymbol, String opponentSymbol) {
    final empty = <int>[];
    for (var i = 0; i < board.length; i++) {
      if (board[i] == null) {
        empty.add(i);
      }
    }
    if (empty.isEmpty) return null;
    for (final index in empty) {
      final test = List<String?>.from(board);
      test[index] = botSymbol;
      if (_checkWinner(test) == botSymbol) {
        return index;
      }
    }
    for (final index in empty) {
      final test = List<String?>.from(board);
      test[index] = opponentSymbol;
      if (_checkWinner(test) == opponentSymbol) {
        return index;
      }
    }
    if (board.length > 4 && board[4] == null) {
      return 4;
    }
    const corners = [0, 2, 6, 8];
    final cornerMoves = corners.where((i) => empty.contains(i)).toList();
    final random = Random.secure();
    if (cornerMoves.isNotEmpty) {
      return cornerMoves[random.nextInt(cornerMoves.length)];
    }
    return empty[random.nextInt(empty.length)];
  }
}
