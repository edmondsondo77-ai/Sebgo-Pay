class PushNotificationMessage {
  final String? id;
  final String? title;
  final String? body;
  final Map<String, dynamic> data;

  const PushNotificationMessage({
    this.id,
    this.title,
    this.body,
    this.data = const {},
  });
}
