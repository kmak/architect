class EdgeData {
  EdgeData({
    required this.id,
    required this.fromId,
    required this.toId,
  });

  final String id;
  final String fromId;
  final String toId;

  /// Progress values (0→1) for each in-flight packet on this edge.
  final List<double> packets = [];
}
