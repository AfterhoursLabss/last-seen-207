import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/engine/game_state.dart';

import '../support/season_files.dart';

void main() {
  final words = realSeason.words;
  GameState with_(Map<String, String> values) =>
      GameState(memory: Memory(values: values));

  test('words follow the love interest and the player', () {
    final ira = with_({'li': 'ira', 'name': 'Arun', 'pron': 'he'});
    final joel = with_({'li': 'joel', 'name': 'Mira', 'pron': 'she'});
    const text = '{name}, {li} says {she} knows {hers} way. Ask {fr}.';
    expect(
      words.fill(text, ira),
      'Arun, Ira says she knows her way. Ask Joel.',
    );
    expect(
      words.fill(text, joel),
      'Mira, Joel says he knows his way. Ask Ira.',
    );
    expect(words.fill('My {child}.', joel), 'My daughter.');
  });

  test('a capital stays at the start of a sentence', () {
    final state = with_({'li': 'joel', 'sign': 'sparrow'});
    expect(words.fill('{She} knows. {Sign}.', state), 'He knows. Sparrow.');
  });

  test('a word can contain another word', () {
    final state = with_({'li': 'joel'});
    expect(words.fill(realSeason.people['script']!.name, state), 'Daniel');
  });

  test('roles are played by people', () {
    expect(words.personOf('li', with_({'li': 'joel'})), 'joel');
    expect(words.personOf('fr', with_({'li': 'joel'})), 'ira');
    expect(words.personOf('ls', with_({'li': 'ira'})), 'seban');
    expect(words.personOf('nandu', with_({})), 'nandu');
    expect(words.personOf('li', with_({})), 'ira');
  });
}
