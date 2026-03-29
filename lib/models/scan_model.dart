class Scan {
  final String id;
  final String fen;
  final String? imagePath;
  final String title;
  final DateTime timestamp;

  Scan({
    required this.id,
    required this.fen,
    this.imagePath,
    required this.title,
    required this.timestamp,
  });

  factory Scan.fromJson(Map<String, dynamic> json) {
    return Scan(
      id: json['timestamp'] as String, // Using timestamp as ID for now
      fen: json['fen'] as String,
      imagePath: json['imagePath'] as String?,
      title: json['title'] as String? ?? 'Untitled Scan',
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'timestamp': id,
      'fen': fen,
      'imagePath': imagePath,
      'title': title,
    };
  }

  Scan copyWith({
    String? fen,
    String? imagePath,
    String? title,
  }) {
    return Scan(
      id: id,
      fen: fen ?? this.fen,
      imagePath: imagePath ?? this.imagePath,
      title: title ?? this.title,
      timestamp: timestamp,
    );
  }
}
