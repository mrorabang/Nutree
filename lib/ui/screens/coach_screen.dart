import 'package:flutter/material.dart';

import '../../models/nutrition_models.dart';
import '../../state/app_controller.dart';
import '../theme/nutree_theme.dart';

Future<void> showCoachModal(BuildContext context, AppController controller) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: NutreeColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => SizedBox(
      height: MediaQuery.of(ctx).size.height * 0.88,
      child: CoachScreen(controller: controller),
    ),
  );
}

class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _inputCtrl.text).trim();
    if (text.isEmpty) return;
    if (preset == null) _inputCtrl.clear();

    await widget.controller.sendCoachMessage(text);
    if (_scrollCtrl.hasClients) {
      await Future.delayed(const Duration(milliseconds: 50));
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final msgs = widget.controller.coachMessages;

        return Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: NutreeColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: NutreeColors.tealSoft,
                      shape: BoxShape.circle,
                      border: Border.all(color: NutreeColors.teal, width: 1.5),
                    ),
                    child: const Icon(Icons.eco, size: 18, color: NutreeColors.teal),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hỏi Nutries',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: NutreeColors.ink,
                          ),
                        ),
                        Text(
                          'Đọc trực tiếp nhật ký SQLite trên máy',
                          style: TextStyle(
                              fontSize: 11, color: NutreeColors.inkMuted),
                        ),
                      ],
                    ),
                  ),
                  if (msgs.isNotEmpty)
                    IconButton(
                      tooltip: 'Xóa chat',
                      icon: const Icon(Icons.delete_sweep_outlined),
                      onPressed: widget.controller.clearCoachChat,
                    ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                children: [
                  'Đánh giá macro hôm nay',
                  'Gợi ý bữa tối đủ đạm còn thiếu',
                  'Ghi nhận 300ml nước lọc',
                  'Log bữa phụ 1 quả chuối',
                ].map((prompt) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      backgroundColor: NutreeColors.card,
                      side: const BorderSide(color: NutreeColors.border),
                      shape: const StadiumBorder(),
                      label: Text(prompt, style: const TextStyle(fontSize: 12)),
                      onPressed: () => _send(prompt),
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(
              child: msgs.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Hỏi gợi ý món ăn phù hợp phần calo còn lại,\nhoặc nhắn "Log 150g ức gà" để ghi thẳng vào nhật ký.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 13, color: NutreeColors.inkMuted),
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.all(14),
                      itemCount:
                          msgs.length + (widget.controller.isCoachTyping ? 1 : 0),
                      itemBuilder: (ctx, i) {
                        if (i >= msgs.length) {
                          return const Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: EdgeInsets.all(10),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: NutreeColors.teal,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Text('Coach đang phân tích...'),
                                ],
                              ),
                            ),
                          );
                        }
                        final m = msgs[i];
                        return _ChatBubble(
                          message: m,
                          onApplyAction: () =>
                              widget.controller.applyCoachAction(m),
                        );
                      },
                    ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  14,
                  6,
                  14,
                  MediaQuery.of(context).viewInsets.bottom + 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _inputCtrl,
                        decoration: InputDecoration(
                          hintText: 'Hỏi Coach hoặc nhắn món vừa ăn...',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide:
                                const BorderSide(color: NutreeColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide:
                                const BorderSide(color: NutreeColors.border),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 11,
                          ),
                          isDense: true,
                        ),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: NutreeColors.forest,
                        foregroundColor: Colors.white,
                      ),
                      onPressed:
                          widget.controller.isCoachTyping ? null : () => _send(),
                      icon: const Icon(Icons.send, size: 18),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message, required this.onApplyAction});

  final CoachMessage message;
  final VoidCallback onApplyAction;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == 'user';
    final action = message.action;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: isUser ? NutreeColors.forest : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: isUser ? null : Border.all(color: NutreeColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.content,
              style: TextStyle(
                color: isUser ? Colors.white : NutreeColors.ink,
                fontSize: 13.5,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: NutreeColors.tealSoft,
                  foregroundColor: NutreeColors.forestDark,
                ),
                onPressed: message.actionApplied ? null : onApplyAction,
                icon: Icon(
                  message.actionApplied ? Icons.check_circle : Icons.add_task,
                  size: 18,
                ),
                label: Text(
                  message.actionApplied
                      ? 'Đã lưu: ${action.title}'
                      : action.title,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
