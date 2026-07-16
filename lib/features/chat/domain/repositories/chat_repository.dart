import '../entities/chat_message_record.dart';

abstract class ChatRepository {
  Future<void> saveMessage(ChatMessageRecord message);
  Future<List<ChatMessageRecord>> getMessages();
  Future<void> clearHistory();
}
