import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';
import '../../domain/entities/chat_message_record.dart';
import '../../domain/repositories/chat_repository.dart';

class ChatRepositoryImpl implements ChatRepository {
  final Box _chatBox;
  final FirebaseFirestore? _firestore;
  final String? _uid;

  ChatRepositoryImpl({
    required Box chatBox,
    FirebaseFirestore? firestore,
    String? uid,
  })  : _chatBox = chatBox,
        _firestore = firestore,
        _uid = uid;

  @override
  Future<void> saveMessage(ChatMessageRecord message) async {
    // 1. Save locally to Hive (Offline-First)
    await _chatBox.put(message.id, message.toJson());

    // 2. Sync to cloud Firestore subcollection 'chat_history' if connected
    if (_firestore != null && _uid != null) {
      try {
        await _firestore!
            .collection('users')
            .doc(_uid)
            .collection('chat_history')
            .doc(message.id)
            .set(message.toJson());
      } catch (_) {
        // Fail silently in sandbox offline testing
      }
    }
  }

  @override
  Future<List<ChatMessageRecord>> getMessages() async {
    final List<ChatMessageRecord> list = [];
    for (final key in _chatBox.keys) {
      final data = _chatBox.get(key);
      if (data != null) {
        list.add(ChatMessageRecord.fromJson(Map<String, dynamic>.from(data)));
      }
    }
    // Sort chronologically by timestamp
    list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return list;
  }

  @override
  Future<void> clearHistory() async {
    // 1. Clear local Hive box
    await _chatBox.clear();
    
    // 2. Delete collection entries from firestore
    if (_firestore != null && _uid != null) {
      try {
        final collectionRef = _firestore!.collection('users').doc(_uid).collection('chat_history');
        final snapshots = await collectionRef.get();
        for (final doc in snapshots.docs) {
          await doc.reference.delete();
        }
      } catch (_) {}
    }
  }
}
