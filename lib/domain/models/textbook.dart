class Textbook {
  const Textbook({
    required this.id,
    required this.title,
    required this.subject,
    required this.filePath,
    required this.fileName,
    this.totalPages = 1,
    this.currentPage = 1,
    this.notes = '',
    required this.addedAtMs,
  });

  final String id;
  final String title;
  final String subject;
  final String filePath;
  final String fileName;
  final int totalPages;
  final int currentPage;
  final String notes;
  final int addedAtMs;

  double get progress =>
      totalPages <= 0 ? 0.0 : (currentPage / totalPages).clamp(0.0, 1.0);

  bool get isPdf => fileName.toLowerCase().endsWith('.pdf');

  Textbook copyWith({
    String? id,
    String? title,
    String? subject,
    String? filePath,
    String? fileName,
    int? totalPages,
    int? currentPage,
    String? notes,
    int? addedAtMs,
  }) {
    return Textbook(
      id: id ?? this.id,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      filePath: filePath ?? this.filePath,
      fileName: fileName ?? this.fileName,
      totalPages: totalPages ?? this.totalPages,
      currentPage: currentPage ?? this.currentPage,
      notes: notes ?? this.notes,
      addedAtMs: addedAtMs ?? this.addedAtMs,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'subject': subject,
        'file_path': filePath,
        'file_name': fileName,
        'total_pages': totalPages,
        'current_page': currentPage,
        'notes': notes,
        'added_at_ms': addedAtMs,
      };

  factory Textbook.fromMap(Map<String, dynamic> map) {
    return Textbook(
      id: map['id'] as String,
      title: map['title'] as String,
      subject: (map['subject'] as String?) ?? 'General',
      filePath: map['file_path'] as String,
      fileName: (map['file_name'] as String?) ?? 'book.pdf',
      totalPages: (map['total_pages'] as int?) ?? 1,
      currentPage: (map['current_page'] as int?) ?? 1,
      notes: (map['notes'] as String?) ?? '',
      addedAtMs: (map['added_at_ms'] as int?) ?? 0,
    );
  }
}
