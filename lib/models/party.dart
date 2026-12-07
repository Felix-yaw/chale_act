enum CardStatus { correct, pass }

class RoundResult {
  RoundResult(this.text, this.status);

  final String text;
  CardStatus status;
}

class Team {
  Team({required this.name, required this.emoji, this.score = 0});

  String name;
  final String emoji;
  int score;
}

enum PlayMode { forehead, act }
