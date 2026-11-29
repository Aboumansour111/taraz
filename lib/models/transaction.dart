import 'dart:convert';

enum TransactionType { income, expense }

class FinanceTransaction {
  const FinanceTransaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
    required this.type,
    this.note = '',
  });

  final String id;
  final String title;
  final int amount;
  final String category;
  final DateTime date;
  final TransactionType type;
  final String note;

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'amount': amount,
        'category': category,
        'date': date.toIso8601String(),
        'type': type.name,
        'note': note,
      };

  factory FinanceTransaction.fromMap(Map<String, dynamic> map) =>
      FinanceTransaction(
        id: map['id'] as String,
        title: map['title'] as String,
        amount: map['amount'] as int,
        category: map['category'] as String,
        date: DateTime.parse(map['date'] as String),
        type: TransactionType.values.byName(map['type'] as String),
        note: (map['note'] as String?) ?? '',
      );

  static String encode(List<FinanceTransaction> items) =>
      jsonEncode(items.map((item) => item.toMap()).toList());

  static List<FinanceTransaction> decode(String source) =>
      (jsonDecode(source) as List<dynamic>)
          .map((item) => FinanceTransaction.fromMap(item as Map<String, dynamic>))
          .toList();
}
