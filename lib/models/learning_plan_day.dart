class LearningPlanDay {
  const LearningPlanDay({
    required this.day,
    required this.topic,
    required this.suggestion,
  });

  final int day;
  final String topic;
  final String suggestion;

  static LearningPlanDay? fromJson(Map<String, dynamic> json) {
    final dayValue = json['day'];
    final topicValue = json['topic'];
    final suggestionValue = json['suggestion'];

    if (dayValue is! num || topicValue is! String || suggestionValue is! String) {
      return null;
    }

    return LearningPlanDay(
      day: dayValue.toInt(),
      topic: topicValue,
      suggestion: suggestionValue,
    );
  }
}