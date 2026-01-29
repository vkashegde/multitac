class Player {
  const Player({
    required this.id,
    required this.name,
    required this.symbol,
    required this.order,
    required this.joinedAt,
  });

  final String id;
  final String name;
  final String symbol;
  final int order;
  final DateTime? joinedAt;
}
