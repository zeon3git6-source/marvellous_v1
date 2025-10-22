enum ConversationCategory { plan, feed, free }

class Conversation {
  Conversation({
    required this.id,
    required this.title,
    required this.number,
    required this.updatedAt,
    this.category = ConversationCategory.free,
  });

  final String id;
  String title;
  final int number;
  DateTime updatedAt;
  ConversationCategory category;
}
