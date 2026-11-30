enum EntryType { credit, payment }

class LedgerEntry {
  final String id;
  final String customerId;
  final EntryType type;
  final int amountPaise;
  final DateTime createdAt;
  final String note;

  const LedgerEntry({
    required this.id,
    required this.customerId,
    required this.type,
    required this.amountPaise,
    required this.createdAt,
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'customerId': customerId,
        'type': type.name,
        'amountPaise': amountPaise,
        'createdAt': createdAt.toIso8601String(),
        'note': note,
      };

  factory LedgerEntry.fromJson(Map<String, dynamic> json) => LedgerEntry(
        id: json['id'] as String,
        customerId: json['customerId'] as String,
        type: EntryType.values.firstWhere((e) => e.name == json['type']),
        amountPaise: json['amountPaise'] as int,
        createdAt: DateTime.parse(json['createdAt'] as String),
        note: (json['note'] as String?) ?? '',
      );
}
