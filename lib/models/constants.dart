import 'package:flutter/material.dart';

abstract final class GameConstants {
  // Node rendering
  static const double nodeWidth = 56;
  static const double nodeHeight = 56;
  static const double portRadius = 8;

  // Packet rendering
  static const double packetRadius = 4;
  static const double packetSpeed = 0.6; // progress per second (0→1 range)
  // packetColor and responseColor now live on RequestType

  // Simulation
  static const double healthDecayRate = 0.3; // per second when overloaded
  static const double healthRecoveryRate = 0.2; // per second when under capacity
  static const double queueTimeout = 10.0; // seconds before a queued request bursts
  // Cache
  static const double cacheWarmRate = 0.05; // warmth gained per read request
  static const double cacheInvalidateRate = 0.3; // warmth lost per write request

  // Palette
  static const double paletteHeight = 100;

  // Colors
  static const Color canvasBackground = Color(0xFFFFFFFF);
  static const Color edgeColor = Color(0x88000000);
  static const Color edgeDragColor = Color(0xAA000000);
}
