import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/chat_controller.dart';
import '../models/conversation.dart';
import '../models/learning_plan_day.dart';
import '../models/message.dart';
import '../widgets/learning_plan_dialog.dart';
import '../widgets/message_list_view.dart';
import 'conversation_drawer.dart';
import 'settings_drawer.dart';

const List<String> _availableModels = [
  'GPT-4',
  'claude-3.5',
  'gemini-2.5',
  'deekseek-R1',
];

final AutoDisposeProvider<TextEditingController> _inputControllerProvider =
    Provider.autoDispose((ref) {
  final controller = TextEditingController();
  ref.onDispose(controller.dispose);
  return controller;
});

final AutoDisposeProvider<ScrollController> _scrollControllerProvider =
    Provider.autoDispose((ref) {
  final controller = ScrollController();
  ref.onDispose(controller.dispose);
  return controller;
});

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});
  static const routeName = '/chat';

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  bool _isSending = false;
  String? _selectedMode; // 记录模式（联网搜索/深度思考/学习研究）

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatProvider);
    final chatController = ref.read(chatProvider.notifier);
    final inputController = ref.watch(_inputControllerProvider);
    final scrollController = ref.watch(_scrollControllerProvider);

    Future<void> showLearningPlanFromJson(
      String conversationId,
      Map<String, dynamic> planJson,
    ) async {
      final rawPlan = planJson['learning_plan'];
      if (rawPlan is! List) return;

      final plan = rawPlan
          .whereType<Map<String, dynamic>>()
          .map(LearningPlanDay.fromJson)
          .whereType<LearningPlanDay>()
          .toList(growable: false);
      if (plan.isEmpty) return;

      final messenger = ScaffoldMessenger.of(context);
      final conversations = ref.read(chatProvider).conversations;
      final conversationIndex =
          conversations.indexWhere((e) => e.id == conversationId);
      if (conversationIndex == -1) return;
      final conversation = conversations[conversationIndex];

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return LearningPlanDialog(
            plan: plan,
            initialTitle: conversation.title,
            onDecision: (agreed, newTitle) async {
              chatController.applyLearningPlanDecision(
                conversationId,
                newTitle: newTitle,
                agreed: agreed,
              );
              messenger.showSnackBar(
                SnackBar(
                  content: Text(agreed ? '已同意学习大纲' : '已拒绝学习大纲'),
                ),
              );
            },
          );
        },
      );
    }

    Future<void> handleSendMessage() async {
      final text = inputController.text;
      if (text.trim().isEmpty || _isSending) return;

      final activeConversationId = ref.read(chatProvider).activeConversationId;
      setState(() => _isSending = true);
      try {
        final planJson = await chatController.sendMessage(text);
        inputController.clear();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!scrollController.hasClients) return;
          scrollController.animateTo(
            scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        });
        if (planJson != null && mounted) {
          await showLearningPlanFromJson(activeConversationId, planJson);
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('学习计划请求失败：$e')),
        );
      } finally {
        if (mounted) setState(() => _isSending = false);
      }
    }

    Future<void> handleRenameConversation(Conversation conversation) async {
      final controller = TextEditingController(text: conversation.title);
      try {
        final result = await showDialog<String>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('重命名对话'),
              content: TextField(
                controller: controller,
                autofocus: true,
                decoration: const InputDecoration(hintText: '请输入新的对话名称'),
                textInputAction: TextInputAction.done,
                onSubmitted: (v) => Navigator.of(dialogContext).pop(v.trim()),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('取消'),
                ),
                FilledButton(
                  onPressed: () =>
                      Navigator.of(dialogContext).pop(controller.text.trim()),
                  child: const Text('保存'),
                ),
              ],
            );
          },
        );
        final newName = result?.trim();
        if (newName != null && newName.isNotEmpty) {
          chatController.promptRenameConversation(conversation, newName);
        }
      } finally {
        controller.dispose();
      }
    }

    Future<bool> handleDeleteConversation(String id) async {
      final success = await chatController.deleteConversation(id);
      if (!success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('至少保留一个对话。')),
        );
      }
      return success;
    }

    void handleSelectModel(String model, {String? mode}) {
      ref.read(chatProvider.notifier).updateSelectedModel(model);
      setState(() => _selectedMode = mode);
      final msg = mode == null ? '已切换模型：$model' : '已切换：$model（$mode）';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }

    void showMessageActions(Message message, Offset position) {
      if (Overlay.maybeOf(context) == null) return;
      final mediaSize = MediaQuery.of(context).size;
      showMenu<String>(
        context: context,
        position: RelativeRect.fromLTRB(
          position.dx,
          position.dy,
          mediaSize.width - position.dx,
          mediaSize.height - position.dy,
        ),
        items: const [
          PopupMenuItem<String>(value: 'op1', child: Text('操作1')),
          PopupMenuItem<String>(value: 'op2', child: Text('操作2')),
          PopupMenuItem<String>(value: 'op3', child: Text('操作3')),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Marvellous'),
        centerTitle: true,
      ),
      drawer: ConversationDrawer(
        conversations: chatState.conversations,
        activeConversationId: chatState.activeConversationId,
        onSelectConversation: chatController.selectConversation,
        onDeleteConversation: handleDeleteConversation,
        onRenameConversation: handleRenameConversation,
        onNewConversation: chatController.createNewConversation,
      ),
      endDrawer: const SettingsDrawer(),
      body: Column(
        children: [
          Expanded(
            child: MessageListView(
              messages: chatState.activeMessages,
              scrollController: scrollController,
              onShowMessageActions: showMessageActions,
            ),
          ),
          ChatComposer(
            controller: inputController,
            selectedModel: chatState.selectedModel,
            onSend: handleSendMessage,
            isLoading: _isSending,
            onSelectModel: handleSelectModel,
          ),
        ],
      ),
    );
  }
}

/// 底部输入区：
/// - 模型栏整块点击开合（无小三角）；
/// - 列表与 bar 一体、同宽（用 SizedBox 固定宽度）；
/// - 展开动画用 AnimatedSize，避免右侧透明区域拦截；
/// - 底部无灰底；“+”与输入框紧凑。
class ChatComposer extends StatefulWidget {
  const ChatComposer({
    super.key,
    required this.controller,
    required this.selectedModel,
    required this.onSend,
    required this.onSelectModel,
    this.isLoading = false,
  });

  final TextEditingController controller;
  final String selectedModel;
  final VoidCallback onSend;
  final bool isLoading;
  final void Function(String model, {String? mode}) onSelectModel;

  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  bool _expandedModel = false;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  bool get _canSend =>
      widget.controller.text.trim().isNotEmpty && !widget.isLoading;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Padding(
        // 背景透明，仅内边距
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Align(
          alignment: Alignment.center,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ===== 模型选择（bar 与列表一体），固定宽度消除右侧透明命中区 =====
                Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: 160, // ← 调整这里控制 bar+列表的统一宽度
                    child: _ModelSelectorCard(
                      title: widget.selectedModel,
                      expanded: _expandedModel,
                      onToggle: () =>
                          setState(() => _expandedModel = !_expandedModel),
                      models: _availableModels,
                      selected: widget.selectedModel,
                      onTapModel: (m) {
                        widget.onSelectModel(m);
                        setState(() => _expandedModel = false);
                      },
                      onLongPressModel: (m, globalPos) async {
                        final selected = await showMenu<String>(
                          context: context,
                          position: RelativeRect.fromLTRB(globalPos.dx,
                              globalPos.dy, globalPos.dx, globalPos.dy),
                          items: const [
                            PopupMenuItem(value: '联网搜索', child: Text('联网搜索')),
                            PopupMenuItem(value: '深度思考', child: Text('深度思考')),
                            PopupMenuItem(value: '学习研究', child: Text('学习研究')),
                          ],
                        );
                        if (selected != null) {
                          widget.onSelectModel(m, mode: selected);
                          setState(() => _expandedModel = false);
                        }
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                // ===== 输入区（紧凑） =====
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: '添加附件',
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        // TODO: 打开附件
                      },
                      icon: const Icon(Icons.add_circle_outline_rounded,
                          size: 22),
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.all(4),
                      constraints:
                          const BoxConstraints(minWidth: 36, minHeight: 36),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Focus(
                        focusNode: _focusNode,
                        child: Shortcuts(
                          shortcuts: const {
                            SingleActivator(LogicalKeyboardKey.enter,
                                control: true): ActivateIntent(),
                            SingleActivator(LogicalKeyboardKey.enter,
                                meta: true): ActivateIntent(),
                          },
                          child: Actions(
                            actions: {
                              ActivateIntent: CallbackAction<ActivateIntent>(
                                onInvoke: (_) {
                                  if (_canSend) widget.onSend();
                                  return null;
                                },
                              ),
                            },
                            child: TextField(
                              controller: widget.controller,
                              minLines: 1,
                              maxLines: 6,
                              textInputAction: TextInputAction.newline,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                hintText: '请输入 要发送的内容…',
                                filled: false, // ← 不填充，底部无底色
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide:
                                      BorderSide(color: cs.outlineVariant),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide:
                                      BorderSide(color: cs.outlineVariant),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide(color: cs.primary),
                                ),
                                suffixIcon: Padding(
                                  padding: const EdgeInsets.only(right: 0),
                                  child: _SendButton(
                                    enabled: _canSend,
                                    loading: widget.isLoading,
                                    onPressed: widget.onSend,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 模型选择卡片（bar 与列表一体、同宽、AnimatedSize 展开）
class _ModelSelectorCard extends StatelessWidget {
  const _ModelSelectorCard({
    required this.title,
    required this.expanded,
    required this.onToggle,
    required this.models,
    required this.selected,
    required this.onTapModel,
    required this.onLongPressModel,
  });

  final String title;
  final bool expanded;
  final VoidCallback onToggle;
  final List<String> models;
  final String selected;
  final void Function(String model) onTapModel;
  final void Function(String model, Offset globalPos) onLongPressModel;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Material(
      // FIX: Changed from Colors.transparent to a theme color to prevent
      // background rendering artifacts during animation.
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header：整块可点开合
          InkWell(
            onTap: onToggle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              width: double.infinity,
              child: Row(
                children: [
                  const Icon(Icons.settings_suggest_rounded, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // 展开：用 AnimatedSize（不会生成铺满的透明 Stack）
          AnimatedSize(
            duration: const Duration(milliseconds: 160),
            alignment: Alignment.topCenter,
            child: expanded
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Divider(
                          height: 1, thickness: 1, color: cs.outlineVariant),
                      for (final m in models)
                        _ModelRow(
                          model: m,
                          selected: m == selected,
                          onTap: () => onTapModel(m),
                          onLongPressStart: (d) =>
                              onLongPressModel(m, d.globalPosition),
                        ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _ModelRow extends StatelessWidget {
  const _ModelRow({
    required this.model,
    required this.selected,
    required this.onTap,
    required this.onLongPressStart,
  });

  final String model;
  final bool selected;
  final VoidCallback onTap;
  final void Function(LongPressStartDetails details) onLongPressStart;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      onLongPressStart: onLongPressStart, // 用全局坐标定位菜单
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        width: double.infinity,
        child: Row(
          children: [
            Icon(Icons.memory_outlined,
                size: 18, color: selected ? cs.primary : cs.onSurfaceVariant),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                model,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: selected ? cs.primary : null,
                ),
              ),
            ),
            if (selected) Icon(Icons.check, size: 18, color: cs.primary),
          ],
        ),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.enabled,
    required this.loading,
    required this.onPressed,
  });

  final bool enabled;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ElevatedButton(
      onPressed: enabled && !loading
          ? () {
              HapticFeedback.lightImpact();
              onPressed();
            }
          : null,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
        shape: const StadiumBorder(),
        backgroundColor: enabled ? cs.primary : cs.surfaceVariant,
        foregroundColor: enabled ? cs.onPrimary : cs.onSurfaceVariant,
        elevation: 0,
        minimumSize: const Size(44, 40),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 160),
        transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
        child: loading
            ? SizedBox(
                key: const ValueKey('loading'),
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(cs.onPrimary),
                ),
              )
            : const Icon(Icons.send_rounded, key: ValueKey('send')),
      ),
    );
  }
}
