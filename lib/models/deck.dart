import 'package:flutter/material.dart';

class Deck {
  const Deck({
    required this.id,
    required this.title,
    required this.emoji,
    required this.category,
    required this.difficulty,
    required this.description,
    required this.prompts,
    required this.gradientTop,
    required this.gradientBottom,
    required this.borderColor,
    required this.badgeBackground,
    required this.badgeForeground,
  });

  final String id;
  final String title;
  final String emoji;
  final String category;
  final String difficulty;
  final String description;
  final List<String> prompts;
  final Color gradientTop;
  final Color gradientBottom;
  final Color borderColor;
  final Color badgeBackground;
  final Color badgeForeground;
}
