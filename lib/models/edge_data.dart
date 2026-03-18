import 'request_type.dart';

class Packet {
  Packet(this.type, this.progress);
  final RequestType type;
  double progress;
}

class EdgeData {
  EdgeData({
    required this.id,
    required this.fromId,
    required this.toId,
  });

  final String id;
  final String fromId;
  final String toId;

  /// When true, no new packets will be routed here. Removed once drained.
  bool draining = false;

  bool get isEmpty => packets.isEmpty && responses.isEmpty;

  /// In-flight request packets (from→to).
  final List<Packet> packets = [];

  /// In-flight response packets (to→from).
  final List<Packet> responses = [];
}
