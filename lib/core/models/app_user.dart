/// Дані користувача, які зберігає Firebase Authentication (ФВ-12).
/// Екрани працюють із цією моделлю і не залежать від класів Firebase.
class AppUser {
  final String uid;
  final String email;
  final String? displayName;
  final String? photoUrl;

  const AppUser({
    required this.uid,
    required this.email,
    this.displayName,
    this.photoUrl,
  });

  List<String> get _nameParts {
    final name = displayName?.trim() ?? '';
    return name.isEmpty ? const [] : name.split(RegExp(r'\s+'));
  }

  String get firstName => _nameParts.isEmpty ? '' : _nameParts.first;

  String get lastName => _nameParts.skip(1).join(' ');

  /// Ім'я для показу в інтерфейсі; якщо його немає – email.
  String get fullName => _nameParts.isEmpty ? email : _nameParts.join(' ');

  /// Ініціали для аватара без фото.
  String get initials {
    final parts = _nameParts;
    if (parts.isEmpty) {
      return email.isEmpty ? '?' : email[0].toUpperCase();
    }
    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }
}
