import 'package:flutter/material.dart';
import '../models/conversation.dart';

class ConversationDrawer extends StatelessWidget {
  const ConversationDrawer({
    super.key,
    required this.conversations,
    required this.activeConversationId,
    required this.onSelectConversation,
    required this.onDeleteConversation,
    required this.onRenameConversation,
    required this.onNewConversation,
  });

  final List<Conversation> conversations;
  final String activeConversationId;
  final ValueChanged<String> onSelectConversation;
  final Future<bool> Function(String) onDeleteConversation;
  final Future<void> Function(Conversation conversation) onRenameConversation;
  final VoidCallback onNewConversation;

  @override
  Widget build(BuildContext context) {
    final planList =
        _filterByCategory(ConversationCategory.plan, conversations);
    final feedList =
        _filterByCategory(ConversationCategory.feed, conversations);
    final freeList =
        _filterByCategory(ConversationCategory.free, conversations);

    return Drawer(
      child: SafeArea(
        child: DefaultTabController(
          length: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 顶部标题 + TabBar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: const [
                    Text(
                      '对话',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: _TopTabs(),
              ),
              const SizedBox(height: 4),

              // 分页列表
              Expanded(
                child: TabBarView(
                  children: [
                    _ConversationList(
                      conversations: planList,
                      activeConversationId: activeConversationId,
                      onSelectConversation: onSelectConversation,
                      onDeleteConversation: onDeleteConversation,
                      onRenameConversation: onRenameConversation,
                    ),
                    _ConversationList(
                      conversations: feedList,
                      activeConversationId: activeConversationId,
                      onSelectConversation: onSelectConversation,
                      onDeleteConversation: onDeleteConversation,
                      onRenameConversation: onRenameConversation,
                    ),
                    _ConversationList(
                      conversations: freeList,
                      activeConversationId: activeConversationId,
                      onSelectConversation: onSelectConversation,
                      onDeleteConversation: onDeleteConversation,
                      onRenameConversation: onRenameConversation,
                    ),
                  ],
                ),
              ),

              // 更简洁的新建对话按钮
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      onNewConversation();
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('新建对话'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static List<Conversation> _filterByCategory(
      ConversationCategory category, List<Conversation> all) {
    return all.where((c) => c.category == category).toList(growable: false);
  }
}

class _TopTabs extends StatelessWidget {
  const _TopTabs();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant.withOpacity(0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        labelStyle: const TextStyle(fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
        tabs: const [
          Tab(text: 'plan'),
          Tab(text: 'feed'),
          Tab(text: 'free'),
        ],
      ),
    );
  }
}

class _ConversationList extends StatelessWidget {
  const _ConversationList({
    required this.conversations,
    required this.activeConversationId,
    required this.onSelectConversation,
    required this.onDeleteConversation,
    required this.onRenameConversation,
  });

  final List<Conversation> conversations;
  final String activeConversationId;
  final ValueChanged<String> onSelectConversation;
  final Future<bool> Function(String) onDeleteConversation;
  final Future<void> Function(Conversation conversation) onRenameConversation;

  @override
  Widget build(BuildContext context) {
    if (conversations.isEmpty) {
      return const Center(
        child: Text(
          '这里还没有对话',
          style: TextStyle(color: Colors.black54),
        ),
      );
    }
    return ListView.builder(
      itemCount: conversations.length,
      itemBuilder: (context, index) {
        final conversation = conversations[index];
        return Dismissible(
          key: ValueKey(conversation.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            color: Colors.redAccent,
            child: const Icon(Icons.delete_outline, color: Colors.white),
          ),
          confirmDismiss: (_) => onDeleteConversation(conversation.id),
          child: _ConversationTile(
            conversation: conversation,
            isActive: conversation.id == activeConversationId,
            onSelect: () {
              Navigator.of(context).pop();
              onSelectConversation(conversation.id);
            },
            onRequestOptions: (position) async {
              final mediaSize = MediaQuery.of(context).size;
              final selection = await showMenu<String>(
                context: context,
                position: RelativeRect.fromLTRB(
                  position.dx,
                  position.dy,
                  mediaSize.width - position.dx,
                  mediaSize.height - position.dy,
                ),
                items: const [
                  PopupMenuItem(value: 'rename', child: Text('重命名')),
                  PopupMenuItem(value: 'delete', child: Text('删除对话')),
                ],
              );
              if (selection == 'delete') {
                await onDeleteConversation(conversation.id);
              } else if (selection == 'rename') {
                await onRenameConversation(conversation);
              }
            },
          ),
        );
      },
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.conversation,
    required this.isActive,
    required this.onSelect,
    required this.onRequestOptions,
  });

  final Conversation conversation;
  final bool isActive;
  final VoidCallback onSelect;
  final ValueChanged<Offset> onRequestOptions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (details) => onRequestOptions(details.globalPosition),
      onSecondaryTapDown: (details) => onRequestOptions(details.globalPosition),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: theme.colorScheme.surfaceVariant,
          child: Text('${conversation.number}'),
        ),
        title: Text(
          conversation.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '上次更新：${_formatTime(conversation.updatedAt)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        selected: isActive,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        onTap: onSelect,
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    if (now.difference(time).inDays >= 1) {
      return '${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}';
    }
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}
