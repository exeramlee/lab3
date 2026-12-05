import '../utils/formatters.dart';

/// Стан гарантії покупки.
enum WarrantyStatus { active, expiring, expired }

/// Покупка користувача. Зберігається в Cloud Firestore (див.
/// FirestorePurchaseRepository), фото чека – у Supabase Storage.
/// Дата завершення гарантії, залишок і статус обчислюються з дати покупки
/// та строку гарантії, тому завжди актуальні.
class Purchase {
  /// За скільки днів до завершення гарантія вважається такою, що спливає.
  static const int expiringDays = 30;

  final String id;
  final String name;
  final String store;
  final DateTime purchasedAt;
  final double amount;
  final int warrantyMonths;
  final String notes;

  /// Посилання на фото чека в Supabase Storage (ФВ-10); null, якщо фото немає.
  final String? receiptUrl;

  /// Шлях файлу в сховищі. За ним фото видаляють або замінюють.
  final String? receiptPath;

  const Purchase({
    required this.id,
    required this.name,
    required this.store,
    required this.purchasedAt,
    required this.amount,
    required this.warrantyMonths,
    this.notes = '',
    this.receiptUrl,
    this.receiptPath,
  });

  bool get hasReceipt => receiptUrl != null;

  /// Дата завершення гарантії.
  DateTime get warrantyEndsAt =>
      Formatters.addMonths(purchasedAt, warrantyMonths);

  /// Кількість повних днів до завершення гарантії (від'ємна, якщо вона сплила).
  int daysLeft({DateTime? now}) {
    final today = Formatters.dateOnly(now ?? DateTime.now());
    return Formatters.dateOnly(warrantyEndsAt).difference(today).inDays;
  }

  WarrantyStatus statusAt({DateTime? now}) {
    final left = daysLeft(now: now);
    if (left < 0) {
      return WarrantyStatus.expired;
    }
    return left <= expiringDays
        ? WarrantyStatus.expiring
        : WarrantyStatus.active;
  }

  WarrantyStatus get status => statusAt();

  // Рядкові подання для інтерфейсу.
  String get purchaseDate => Formatters.date(purchasedAt);
  String get price => Formatters.price(amount);
  String get warrantyUntil => Formatters.date(warrantyEndsAt);
  String get remaining => Formatters.remaining(daysLeft());

  /// Копія зі змінами. [removeReceipt] прибирає фото чека (передати
  /// `receiptUrl: null` недостатньо, бо null означає «не змінювати»).
  Purchase copyWith({
    String? name,
    String? store,
    DateTime? purchasedAt,
    double? amount,
    int? warrantyMonths,
    String? notes,
    String? receiptUrl,
    String? receiptPath,
    bool removeReceipt = false,
  }) {
    return Purchase(
      id: id,
      name: name ?? this.name,
      store: store ?? this.store,
      purchasedAt: purchasedAt ?? this.purchasedAt,
      amount: amount ?? this.amount,
      warrantyMonths: warrantyMonths ?? this.warrantyMonths,
      notes: notes ?? this.notes,
      receiptUrl: removeReceipt ? null : receiptUrl ?? this.receiptUrl,
      receiptPath: removeReceipt ? null : receiptPath ?? this.receiptPath,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'store': store,
    'purchasedAt': purchasedAt.toIso8601String(),
    'amount': amount,
    'warrantyMonths': warrantyMonths,
    'notes': notes,
    'receiptUrl': receiptUrl,
    'receiptPath': receiptPath,
  };

  factory Purchase.fromJson(Map<String, Object?> json) {
    return Purchase(
      id: json['id']! as String,
      name: json['name']! as String,
      store: json['store']! as String,
      purchasedAt: DateTime.parse(json['purchasedAt']! as String),
      amount: (json['amount']! as num).toDouble(),
      warrantyMonths: json['warrantyMonths']! as int,
      notes: (json['notes'] as String?) ?? '',
      receiptUrl: json['receiptUrl'] as String?,
      receiptPath: json['receiptPath'] as String?,
    );
  }
}
