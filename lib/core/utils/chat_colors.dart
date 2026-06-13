import 'package:flutter/material.dart';

const _senderPalette = [
  Color(0xFF6B4E9B),
  Color(0xFFE67E22),
  Color(0xFF2E7D32),
  Color(0xFF3B5998),
  Color(0xFFD97706),
];

Color senderNameColor(String senderId) {
  final hash = senderId.codeUnits.fold<int>(0, (h, c) => h + c);
  return _senderPalette[hash % _senderPalette.length];
}

const _avatarPalette = [
  Color(0xFFE8E0F5),
  Color(0xFFFFE4C4),
  Color(0xFFD1FADF),
  Color(0xFFE0E7FF),
];

Color avatarBackgroundColor(String seed) {
  final hash = seed.codeUnits.fold<int>(0, (h, c) => h + c);
  return _avatarPalette[hash % _avatarPalette.length];
}

Color avatarTextColor(String seed) {
  final hash = seed.codeUnits.fold<int>(0, (h, c) => h + c);
  return _senderPalette[hash % _senderPalette.length];
}
