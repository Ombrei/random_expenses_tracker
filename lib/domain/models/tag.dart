/// Immutable tag that can be attached to transactions.
class Tag {
  const Tag({required this.id, required this.name, required this.colorValue});

  final String id;
  final String name;
  final int colorValue;

  Tag copyWith({String? id, String? name, int? colorValue}) {
    return Tag(
      id: id ?? this.id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
    );
  }
}
