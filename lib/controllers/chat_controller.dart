import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/conversation.dart';
import '../models/message.dart';
import '../services/mock_learning_plan_service.dart';

class ChatState {
  const ChatState({
    required this.conversations,
    required this.conversationMessages,
    required this.activeConversationId,
    required this.selectedModel,
    required this.newConversationIds,
  });

  final List<Conversation> conversations;
  final Map<String, List<Message>> conversationMessages;
  final String activeConversationId;
  final String selectedModel;
  final Set<String> newConversationIds;

  List<Message> get activeMessages =>
      conversationMessages[activeConversationId] ?? const [];

  ChatState copyWith({
    List<Conversation>? conversations,
    Map<String, List<Message>>? conversationMessages,
    String? activeConversationId,
    String? selectedModel,
    Set<String>? newConversationIds,
  }) {
    return ChatState(
      conversations: conversations ?? this.conversations,
      conversationMessages:
          conversationMessages ?? this.conversationMessages,
      activeConversationId: activeConversationId ?? this.activeConversationId,
      selectedModel: selectedModel ?? this.selectedModel,
      newConversationIds: newConversationIds ?? this.newConversationIds,
    );
  }
}

class ChatController extends StateNotifier<ChatState> {
  ChatController(this._service)
      : _conversationCount = 0,
        super(_initialState()) {
    _conversationCount = state.conversations.isEmpty
        ? 0
        : state.conversations.first.number;
  }

  final MockLearningPlanService _service;
  int _conversationCount;

  static ChatState _initialState() {
    final initialId = DateTime.now().microsecondsSinceEpoch.toString();
    final initialConversation = Conversation(
      id: initialId,
      title: '新的对话 1',
      number: 1,
      updatedAt: DateTime.now(),
      category: ConversationCategory.free,
    );
    return ChatState(
      conversations: [initialConversation],
      conversationMessages: {
        initialId: <Message>[],
      },
      activeConversationId: initialId,
      selectedModel: '默认模型',
      newConversationIds: {initialId},
    );
  }

  void createNewConversation() {
    final id = _createConversationId();
    final conversation = Conversation(
      id: id,
      title: _createConversationTitle(),
      number: _conversationCount,
      updatedAt: DateTime.now(),
      category: ConversationCategory.free,
    );
    final updatedConversations = [conversation, ...state.conversations];
    final updatedMessages = Map<String, List<Message>>.from(
      state.conversationMessages,
    )..[id] = <Message>[];
    final updatedNewConversationIds = Set<String>.from(state.newConversationIds)
      ..add(id);

    state = state.copyWith(
      conversations: updatedConversations,
      conversationMessages: updatedMessages,
      activeConversationId: id,
      newConversationIds: updatedNewConversationIds,
    );
  }

  void selectConversation(String id) {
    if (id == state.activeConversationId) {
      return;
    }
    if (!state.conversationMessages.containsKey(id)) {
      return;
    }
    state = state.copyWith(activeConversationId: id);
  }

  Future<bool> deleteConversation(String id) async {
    if (state.conversations.length == 1) {
      return false;
    }

    final updatedConversations =
        state.conversations.where((conversation) => conversation.id != id).toList();
    final updatedMessages = Map<String, List<Message>>.from(
      state.conversationMessages,
    )..remove(id);
    final updatedNewConversationIds = Set<String>.from(state.newConversationIds)
      ..remove(id);

    var activeId = state.activeConversationId;
    if (activeId == id && updatedConversations.isNotEmpty) {
      activeId = updatedConversations.first.id;
    }

    state = state.copyWith(
      conversations: updatedConversations,
      conversationMessages: updatedMessages,
      activeConversationId: activeId,
      newConversationIds: updatedNewConversationIds,
    );
    return true;
  }

  Future<Map<String, dynamic>?> sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    final activeId = state.activeConversationId;
    final isNewConversation = state.newConversationIds.contains(activeId);

    final userMessage = Message(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: trimmed,
      isUser: true,
      timestamp: DateTime.now(),
    );

    _appendMessage(activeId, userMessage);

    final aiReply = await _service.fetchMockAiReply(userMessage);
    final aiMessage = Message(
      id: '${DateTime.now().millisecondsSinceEpoch}-ai',
      text: aiReply,
      isUser: false,
      timestamp: DateTime.now(),
    );

    _appendMessage(activeId, aiMessage);
    updateConversationTimestamp(activeId);

    final updatedNewConversationIds = Set<String>.from(state.newConversationIds);
    if (updatedNewConversationIds.remove(activeId)) {
      state = state.copyWith(newConversationIds: updatedNewConversationIds);
    }

    if (isNewConversation) {
      return _handleFirstUserMessageForNewConversation(activeId, userMessage);
    }
    return null;
  }

  void updateConversationTimestamp(String id) {
    final index =
        state.conversations.indexWhere((conversation) => conversation.id == id);
    if (index == -1) {
      return;
    }

    final updated = List<Conversation>.from(state.conversations);
    final conversation = updated.removeAt(index);
    final updatedConversation = Conversation(
      id: conversation.id,
      title: conversation.title,
      number: conversation.number,
      updatedAt: DateTime.now(),
      category: conversation.category,
    );
    updated.insert(0, updatedConversation);

    state = state.copyWith(conversations: updated);
  }

  void promptRenameConversation(Conversation conversation, String newTitle) {
    final index = state.conversations
        .indexWhere((element) => element.id == conversation.id);
    if (index == -1) {
      return;
    }

    final updated = List<Conversation>.from(state.conversations);
    final existing = updated[index];
    updated[index] = Conversation(
      id: existing.id,
      title: newTitle,
      number: existing.number,
      updatedAt: existing.updatedAt,
      category: existing.category,
    );

    state = state.copyWith(conversations: updated);
  }

  void applyLearningPlanDecision(
    String conversationId, {
    required String newTitle,
    required bool agreed,
  }) {
    final index = state.conversations
        .indexWhere((conversation) => conversation.id == conversationId);
    if (index == -1) {
      return;
    }

    final updated = List<Conversation>.from(state.conversations);
    final conversation = updated[index];
    updated[index] = Conversation(
      id: conversation.id,
      title: newTitle,
      number: conversation.number,
      updatedAt: conversation.updatedAt,
      category:
          agreed ? ConversationCategory.plan : conversation.category,
    );

    state = state.copyWith(conversations: updated);
  }

  void updateSelectedModel(String model) {
    state = state.copyWith(selectedModel: model);
  }

  String _createConversationId() =>
      DateTime.now().microsecondsSinceEpoch.toString();

  String _createConversationTitle() => '新的对话 ${++_conversationCount}';

  void _appendMessage(String conversationId, Message message) {
    final messages = List<Message>.from(
      state.conversationMessages[conversationId] ?? const [],
    )..add(message);
    final updatedMessages = Map<String, List<Message>>.from(
      state.conversationMessages,
    )..[conversationId] = messages;
    state = state.copyWith(conversationMessages: updatedMessages);
  }

  Future<Map<String, dynamic>?> _handleFirstUserMessageForNewConversation(
    String conversationId,
    Message message,
  ) {
    return _service.fetchLearningPlan(conversationId, message);
  }
}

final chatProvider = StateNotifierProvider<ChatController, ChatState>((ref) {
  return ChatController(MockLearningPlanService());
});
