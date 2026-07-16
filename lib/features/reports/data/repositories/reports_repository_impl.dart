import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';
import '../../domain/entities/mmas8_record.dart';
import '../../domain/repositories/reports_repository.dart';

class ReportsRepositoryImpl implements ReportsRepository {
  final Box _mmasBox;
  final FirebaseFirestore? _firestore;
  final String? _uid;

  ReportsRepositoryImpl({
    required Box mmasBox,
    FirebaseFirestore? firestore,
    String? uid,
  })  : _mmasBox = mmasBox,
        _firestore = firestore,
        _uid = uid;

  @override
  Future<void> saveMmas8Record(Mmas8Record record) async {
    // 1. Persist locally to Hive first (Offline-First strategy)
    await _mmasBox.put(record.id, record.toJson());

    // 2. Sync to cloud Firestore under subcollection 'adherence_records'
    if (_firestore != null && _uid != null) {
      try {
        await _firestore!
            .collection('users')
            .doc(_uid)
            .collection('adherence_records')
            .doc(record.id)
            .set(record.toJson(), SetOptions(merge: true));
      } catch (_) {
        // Fail silently in sandbox offline testing
      }
    }
  }

  @override
  Future<List<Mmas8Record>> getMmas8Records() async {
    final List<Mmas8Record> list = [];
    for (final key in _mmasBox.keys) {
      final data = _mmasBox.get(key);
      if (data != null) {
        list.add(Mmas8Record.fromJson(Map<String, dynamic>.from(data)));
      }
    }
    // Sort chronologically by submission date
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }
}
