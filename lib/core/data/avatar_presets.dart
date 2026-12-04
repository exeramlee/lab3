/// Готові зображення профілю. Завантаження власних файлів у сховище
/// буде реалізовано в лабораторній роботі № 6.
abstract final class AvatarPresets {
  static const String _baseUrl = 'https://api.dicebear.com/9.x/thumbs/png';

  static const List<String> _seeds = [
    'Felix',
    'Aneka',
    'Milo',
    'Luna',
    'Oscar',
    'Zoe',
  ];

  static List<String> get urls =>
      _seeds.map((seed) => '$_baseUrl?seed=$seed&size=256').toList();
}
