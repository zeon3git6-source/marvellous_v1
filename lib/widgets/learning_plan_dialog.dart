import 'dart:async';

import 'package:flutter/material.dart';

import '../models/learning_plan_day.dart';

class LearningPlanDialog extends StatefulWidget {
  const LearningPlanDialog({
    super.key,
    required this.plan,
    required this.initialTitle,
    this.onDecision,
  });

  final List<LearningPlanDay> plan;
  final String initialTitle;
  final Future<void> Function(bool agreed, String newTitle)? onDecision;

  @override
  State<LearningPlanDialog> createState() => _LearningPlanDialogState();
}

class _LearningPlanDialogState extends State<LearningPlanDialog> {
  late final PageController _pageController;
  int _currentIndex = 0;
  bool _isRequestingDecision = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '个性化学习计划',
                    style: theme.textTheme.titleLarge,
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (index) {
                    setState(() => _currentIndex = index);
                  },
                  itemCount: widget.plan.length + 1,
                  itemBuilder: (context, index) {
                    if (index < widget.plan.length) {
                      final plan = widget.plan[index];
                      return _LearningPlanCard(plan: plan);
                    }
                    return _DecisionCard(
                      initialTitle: widget.initialTitle,
                      isBusy: _isRequestingDecision,
                      onDecision: _handleDecision,
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  '${_currentIndex + 1} / ${widget.plan.length + 1}',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleDecision(bool agreed, String newTitle) async {
    if (_isRequestingDecision) return;

    setState(() => _isRequestingDecision = true);

    if (widget.onDecision != null) {
      await widget.onDecision!(agreed, newTitle);
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }
}

class _LearningPlanCard extends StatelessWidget {
  const _LearningPlanCard({required this.plan});

  final LearningPlanDay plan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceVariant,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '第${plan.day}天',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Text(
              plan.topic,
              style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                child: Text(
                  plan.suggestion,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DecisionCard extends StatefulWidget {
  const _DecisionCard({
    required this.initialTitle,
    required this.isBusy,
    required this.onDecision,
  });

  final String initialTitle;
  final bool isBusy;
  final Future<void> Function(bool agreed, String newTitle) onDecision;

  @override
  State<_DecisionCard> createState() => _DecisionCardState();
}

class _DecisionCardState extends State<_DecisionCard> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialTitle);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceVariant,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '确认学习大纲',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Text(
              '已经浏览完学习计划，请为该对话命名并选择是否同意学习大纲。',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              enabled: !widget.isBusy,
              decoration: InputDecoration(
                labelText: '对话名称',
                hintText: '请输入对话名称',
                errorText: _errorText,
              ),
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() => _errorText = null);
                }
              },
              onSubmitted: (_) => unawaited(_submit(true)),
            ),
            const Spacer(),
            FilledButton(
              onPressed: widget.isBusy
                  ? null
                  : () => unawaited(_submit(true)),
              child: widget.isBusy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('同意'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: widget.isBusy
                  ? null
                  : () => unawaited(_submit(false)),
              child: const Text('不同意'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit(bool agreed) async {
    final newTitle = _controller.text.trim();
    if (newTitle.isEmpty) {
      setState(() => _errorText = '请输入对话名称');
      return;
    }
    await widget.onDecision(agreed, newTitle);
  }
}
