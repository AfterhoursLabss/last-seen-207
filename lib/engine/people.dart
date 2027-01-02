import 'package:last_seen_207/engine/json_reader.dart';

/// Somebody in the story.
final class Person {
  /// Creates a person.
  const Person({
    required this.id,
    required this.name,
    required this.full,
    required this.about,
    required this.speed,
    required this.tone,
    this.picture,
  });

  /// Reads one entry of `people.json`.
  factory Person.fromJson(String id, JsonReader json) => Person(
    id: id,
    name: json.required<String>('name'),
    full: json.required<String>('full'),
    about: json.required<String>('about'),
    speed: json.required<int>('speed'),
    tone: json.required<int>('tone'),
    picture: json.optional<String>('picture'),
  );

  /// The id the scripts use.
  final String id;

  /// The short name, as it stands above messages in a group. It can contain a
  /// word in braces, such as `{persona}`.
  final String name;

  /// The full name, for the profile.
  final String full;

  /// The line under the name, which people write about themselves.
  final String about;

  /// How long this person needs for one letter, in milliseconds.
  final int speed;

  /// Which of the eight name colours belongs to this person.
  final int tone;

  /// The picture of the face. Null shows a letter instead.
  final String? picture;
}

/// A chat: with one person, or a group.
final class Chat {
  /// Creates a chat.
  const Chat({
    required this.id,
    required this.title,
    required this.isGroup,
    this.main,
    this.members = const [],
    this.isUnknown = false,
    this.picture,
  });

  /// Reads one entry of `threads.json`.
  factory Chat.fromJson(String id, JsonReader json) => Chat(
    id: id,
    title: json.required<String>('title'),
    isGroup: json.required<String>('kind') == 'group',
    main: json.optional<String>('with'),
    members: json.list<String>('members'),
    isUnknown: json.optional<bool>('unknown') ?? false,
    picture: json.optional<String>('picture'),
  );

  /// The id the scripts use.
  final String id;

  /// What stands at the top until the story renames it.
  final String title;

  /// Whether several people write here.
  final bool isGroup;

  /// The person or role at the other end. Null in a group.
  final String? main;

  /// Everybody who can write here.
  final List<String> members;

  /// Whether it starts as a number that nobody knows, without a face.
  final bool isUnknown;

  /// The picture of a group.
  final String? picture;
}
