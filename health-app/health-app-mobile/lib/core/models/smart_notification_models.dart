class SmartAlertItem {
  final String id;
  final String type;
  final String time;
  final String title;
  final String body;
  final String createdAt;

  const SmartAlertItem({
    required this.id,
    required this.type,
    required this.time,
    required this.title,
    required this.body,
    required this.createdAt,
  });

  factory SmartAlertItem.fromJson(Map<String, dynamic> json) => SmartAlertItem(
        id: json['id'] as String,
        type: json['type'] as String,
        time: json['time'] as String,
        title: json['title'] as String,
        body: json['body'] as String,
        createdAt: json['createdAt'] as String,
      );
}
