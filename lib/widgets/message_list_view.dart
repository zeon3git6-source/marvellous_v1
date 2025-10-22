import 'package:flutter/material.dart';

import '../models/message.dart';
import 'message_bubble.dart';

class MessageListView extends StatelessWidget {
  const MessageListView({
    super.key,
    required this.messages,
    required this.scrollController,
    this.onShowMessageActions,
  });

  final List<Message> messages;
  final ScrollController scrollController;
  final void Function(Message message, Offset position)? onShowMessageActions;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[index];
        return MessageBubble(
          message: message,
          onShowActions: message.isUser || onShowMessageActions == null
              ? null
              : (offset) => onShowMessageActions!(message, offset),
        );
      },
    );
  }
}
