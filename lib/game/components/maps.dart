import 'dart:ui';

class MapInfo {
  const MapInfo({
    required this.name,
    required this.points,
    required this.grass,
    required this.roadFill,
    required this.roadBorder,
  });

  final String name;
  final List<Offset> points; // road corners as fractions of the screen
  final Color grass;
  final Color roadFill;
  final Color roadBorder;
}

const List<MapInfo> allMaps = [
  MapInfo(
    name: 'Green Valley',
    grass: Color(0xFF3E9B2F),
    roadFill: Color(0xFFE2B060),
    roadBorder: Color(0xFF5A3A1A),
    points: [
      Offset(0.0, 0.25),
      Offset(0.30, 0.25),
      Offset(0.30, 0.70),
      Offset(0.60, 0.70),
      Offset(0.60, 0.30),
      Offset(0.85, 0.30),
      Offset(0.85, 0.80),
      Offset(1.0, 0.80),
    ],
  ),
  MapInfo(
    name: 'Desert Canyon',
    grass: Color(0xFFD9A441),
    roadFill: Color(0xFF8D5A2B),
    roadBorder: Color(0xFF3E2512),
    points: [
      Offset(0.0, 0.60),
      Offset(0.18, 0.60),
      Offset(0.18, 0.22),
      Offset(0.42, 0.22),
      Offset(0.42, 0.70),
      Offset(0.66, 0.70),
      Offset(0.66, 0.30),
      Offset(0.85, 0.30),
      Offset(0.85, 0.55),
      Offset(1.0, 0.55),
    ],
  ),
];