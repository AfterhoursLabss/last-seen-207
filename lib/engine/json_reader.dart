/// A story or save file that does not have the expected shape.
final class DataFormatException implements Exception {
  /// Creates the exception with a [message] that says where the problem is.
  const DataFormatException(this.message);

  /// What is wrong, and where.
  final String message;

  @override
  String toString() => 'DataFormatException: $message';
}

/// Reads typed values from decoded JSON and says exactly which field is wrong.
final class JsonReader {
  /// Wraps [value], which must be a JSON object. [where] is used in errors.
  factory JsonReader(Object? value, String where) {
    if (value is! Map<String, Object?>) {
      throw DataFormatException('$where must be an object');
    }
    return JsonReader._(value, where);
  }

  const JsonReader._(this._map, this.where);

  final Map<String, Object?> _map;

  /// The path to this object, for error messages.
  final String where;

  /// The field names in this object.
  Iterable<String> get keys => _map.keys;

  /// Whether [key] is present and not null.
  bool has(String key) => _map[key] != null;

  /// The raw value of [key].
  Object? raw(String key) => _map[key];

  /// A required value of type [T].
  T required<T extends Object>(String key) {
    final value = _map[key];
    if (value is T) return value;
    throw DataFormatException(
      '$where.$key must be a $T, but it is ${value ?? 'missing'}',
    );
  }

  /// An optional value of type [T].
  T? optional<T extends Object>(String key) =>
      has(key) ? required<T>(key) : null;

  /// A required object.
  JsonReader object(String key) => JsonReader(_map[key], '$where.$key');

  /// A list of [T]. An absent list counts as empty.
  List<T> list<T extends Object>(String key) {
    if (!has(key)) return const [];
    final value = required<List<Object?>>(key);
    return List.unmodifiable([
      for (final (index, item) in value.indexed)
        if (item is T)
          item
        else
          throw DataFormatException('$where.$key[$index] must be a $T'),
    ]);
  }

  /// A list of objects, each turned into a [T] by [read].
  List<T> objects<T>(String key, T Function(JsonReader) read) {
    if (!has(key)) return const [];
    final value = required<List<Object?>>(key);
    return List.unmodifiable([
      for (final (index, item) in value.indexed)
        read(JsonReader(item, '$where.$key[$index]')),
    ]);
  }

  /// A map of id to object, each turned into a [T] by [read].
  Map<String, T> mapOf<T>(String key, T Function(String, JsonReader) read) {
    if (!has(key)) return const {};
    return object(key).entries(read);
  }

  /// Every field of this object, each turned into a [T] by [read].
  Map<String, T> entries<T>(T Function(String, JsonReader) read) =>
      Map.unmodifiable({for (final key in keys) key: read(key, object(key))});
}
