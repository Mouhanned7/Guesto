/// Refus d'une règle de caisse.
///
/// Le [message] est celui du SQL, mot pour mot : il est affiché tel quel à
/// l'utilisateur (c'est déjà le cas aujourd'hui avec les `raise exception`).
class RegleCaisseException implements Exception {
  const RegleCaisseException(this.message);

  final String message;

  @override
  String toString() => message;

  @override
  bool operator ==(Object other) =>
      other is RegleCaisseException && other.message == message;

  @override
  int get hashCode => message.hashCode;
}
