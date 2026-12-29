import 'dart:convert';

/// A wish the user wrote for themselves (發願).
class Aspiration {
  const Aspiration({
    required this.id,
    required this.text,
    required this.createdAt,
    this.fulfilledAt,
  });

  final String id;
  final String text;
  final DateTime createdAt;

  /// When the user marked it as fulfilled; null while it is not.
  final DateTime? fulfilledAt;

  bool get isFulfilled => fulfilledAt != null;

  Aspiration withText(String value) => Aspiration(
    id: id,
    text: value,
    createdAt: createdAt,
    fulfilledAt: fulfilledAt,
  );

  Aspiration withFulfilledAt(DateTime? value) => Aspiration(
    id: id,
    text: text,
    createdAt: createdAt,
    fulfilledAt: value,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'created_at': createdAt.toIso8601String(),
    if (fulfilledAt != null) 'fulfilled_at': fulfilledAt!.toIso8601String(),
  };

  static Aspiration? _tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final text = json['text'];
    final createdAt = DateTime.tryParse('${json['created_at']}');
    if (id is! String || text is! String || createdAt == null) return null;
    return Aspiration(
      id: id,
      text: text,
      createdAt: createdAt,
      fulfilledAt: DateTime.tryParse('${json['fulfilled_at']}'),
    );
  }

  static String encodeList(List<Aspiration> items) =>
      jsonEncode([for (final item in items) item.toJson()]);

  static List<Aspiration> decodeList(String? stored) {
    if (stored == null) return const [];
    final json = jsonDecode(stored);
    if (json is! List) throw const FormatException('Not a list');
    return json.map(_tryFromJson).nonNulls.toList();
  }
}
