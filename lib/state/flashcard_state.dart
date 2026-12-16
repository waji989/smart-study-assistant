import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/flashcard.dart';

class FlashcardState extends ChangeNotifier {
  final List<Flashcard> cards = [];

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('flashcards');
    if (json != null) {
      final list = jsonDecode(json) as List;
      cards
        ..clear()
        ..addAll(
          list.map((e) => Flashcard.fromJson(e as Map<String, dynamic>)),
        );
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'flashcards',
      jsonEncode(cards.map((c) => c.toJson()).toList()),
    );
  }

  void _update() {
    notifyListeners();
    _save();
  }

  void addCard(Flashcard card) {
    cards.add(card);
    _update();
  }

  void addCards(List<Flashcard> newCards) {
    cards.addAll(newCards);
    _update();
  }

  void deleteCard(Flashcard card) {
    cards.remove(card);
    _update();
  }
}

final flashcardState = FlashcardState();
