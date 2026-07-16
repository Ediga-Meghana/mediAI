import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/colors.dart';
import '../providers/chat_provider.dart';
import '../entities/chat_message_record.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSend() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    _textController.clear();
    ref.read(chatNotifierProvider.notifier).sendMessage(text);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _onUploadReport() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.gpp_maybe_rounded, color: AppColors.secondary),
              SizedBox(width: 10),
              Text('Upload Lab Report'),
            ],
          ),
          content: const Text(
            'Important: Uploaded lab/health reports are securely saved for your doctor to review. '
            'In compliance with medical safety regulations, the AI Chatbot is blocked from interpreting '
            'or explaining lab values directly.',
          ),
          actions: [
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.upload_file_rounded),
              label: const Text('Attach & Upload'),
              onPressed: () {
                context.pop();
                ref.read(chatNotifierProvider.notifier).simulateLabReportUpload();
                _scrollToBottom();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatNotifierProvider);
    final theme = Theme.of(context);

    // Ensure list scrolls down on new messages or typing status updates
    ref.listen<ChatUiState>(chatNotifierProvider, (previous, next) {
      _scrollToBottom();
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('MediAI Health Advisor'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_rounded),
            tooltip: 'Clear Chat History',
            onPressed: () {
              ref.read(chatNotifierProvider.notifier).clearLogs();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Safe Header Reminder
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: AppColors.secondary.withOpacity(0.06),
              child: Row(
                children: [
                  const Icon(Icons.shield_outlined, color: AppColors.secondary, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'AI Guidelines: Chatbot educational claims are not diagnostic substitutes. Report files are reviewed by doctors only.',
                      style: TextStyle(fontSize: 11, color: Colors.grey[700], fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),

            // Message timeline
            Expanded(
              child: chatState.messages.isEmpty && !chatState.isTyping
                  ? _buildEmptyState(theme)
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: chatState.messages.length + (chatState.isTyping ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == chatState.messages.length) {
                          return _buildTypingIndicator();
                        }
                        return _buildChatRow(chatState.messages[index], theme);
                      },
                    ),
            ),

            // Inputs Area
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.attach_file_rounded, color: AppColors.primary),
                    tooltip: 'Upload Lab Report',
                    onPressed: _onUploadReport,
                  ),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: theme.inputDecorationTheme.fillColor,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextField(
                              controller: _textController,
                              textCapitalization: TextCapitalization.sentences,
                              onSubmitted: (_) => _onSend(),
                              decoration: const InputDecoration(
                                hintText: 'Ask about side effects, drug interactions...',
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.primary,
                    child: IconButton(
                      icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                      onPressed: _onSend,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.chat_bubble_outline_rounded, size: 48, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            const Text(
              'How can I help you today?',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              'Ask me about drug-food interactions, medication side effects, or schedule details. Try asking: "Can I take Ibuprofen with Lisinopril?" or "Why am I feeling dizzy?"',
              style: TextStyle(color: Colors.grey[500], fontSize: 13, height: 1.3),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatRow(ChatMessageRecord msg, ThemeData theme) {
    final isMe = msg.isUser;
    
    // Check if it represents a mock file upload message (attachment simulator)
    final isAttachment = msg.text.startsWith('[File Uploaded]');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isMe) ...[
                CircleAvatar(
                  backgroundColor: AppColors.primary.withOpacity(0.1),
                  radius: 16,
                  child: const Icon(Icons.psychology_outlined, color: AppColors.primary, size: 16),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: isAttachment
                    ? _buildAttachmentBubble(msg.text, theme)
                    : Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: isMe 
                              ? AppColors.primary 
                              : (theme.brightness == Brightness.dark ? AppColors.surfaceDark : Colors.grey[100]),
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: Radius.circular(isMe ? 16 : 4),
                            bottomRight: Radius.circular(isMe ? 4 : 16),
                          ),
                        ),
                        child: Text(
                          msg.text,
                          style: TextStyle(
                            color: isMe 
                                ? Colors.white 
                                : (theme.brightness == Brightness.dark ? Colors.white : Colors.black87),
                            fontSize: 14,
                            height: 1.3,
                          ),
                        ),
                      ),
              ),
              if (isMe) ...[
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: AppColors.secondary.withOpacity(0.1),
                  radius: 16,
                  child: const Icon(Icons.person_outline, color: AppColors.secondary, size: 16),
                ),
              ],
            ],
          ),

          // Medical Disclaimer tag below AI replies if required
          if (!isMe && msg.disclaimerAttached)
            Padding(
              padding: const EdgeInsets.only(left: 40.0, top: 4.0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified_user_outlined, color: AppColors.secondary, size: 12),
                    SizedBox(width: 6),
                    Text(
                      'AI Disclaimer: Confirm with your doctor before making changes.',
                      style: TextStyle(color: AppColors.secondary, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAttachmentBubble(String text, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.secondary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.secondary.withOpacity(0.2)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.picture_as_pdf_rounded, color: Colors.red, size: 32),
          SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Blood_Report.pdf', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              Text('145 KB • Securely uploaded', style: TextStyle(color: Colors.grey, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: AppColors.primary.withOpacity(0.1),
            radius: 16,
            child: const Icon(Icons.psychology_outlined, color: AppColors.primary, size: 16),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.dark ? AppColors.surfaceDark : Colors.grey[100],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(16),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (index) {
                return Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
export extension on ChatNotifier {
  /// Appends a mock attachment upload file representation
  Future<void> simulateLabReportUpload() async {
    final uploadMsg = ChatMessageRecord(
      id: UuidHelper.generate(),
      text: "[File Uploaded] Blood_Report.pdf",
      isUser: true,
      timestamp: DateTime.now(),
    );

    await _repository.saveMessage(uploadMsg);
    state = state.copyWith(
      messages: [...state.messages, uploadMsg],
    );

    // Call notifier to append warnings
    await this.simulateLabReportUpload();
  }
}
