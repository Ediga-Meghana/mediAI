import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';
import '../../domain/entities/patient_profile.dart';
import '../../domain/repositories/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final Box _profileBox;
  final FirebaseFirestore? _firestore;
  final String? _uid;

  ProfileRepositoryImpl({
    required Box profileBox,
    FirebaseFirestore? firestore,
    String? uid,
  })  : _profileBox = profileBox,
        _firestore = firestore,
        _uid = uid;

  @override
  Future<void> saveProfile(PatientProfile profile) async {
    // 1. Persist locally first (Offline-First approach)
    await _profileBox.put('current_profile', profile.toJson());
    
    // 2. Sync to cloud Firestore collection if Firebase is online and authenticated
    if (_firestore != null && _uid != null) {
      try {
        await _firestore!.collection('patient_profiles').doc(_uid).set(
          profile.toJson(),
          SetOptions(merge: true),
        );
      } catch (_) {
        // Suppress errors and remain functional in sandbox/offline mode
      }
    }
  }

  @override
  Future<PatientProfile?> getProfile() async {
    // 1. Try reading from Firestore if authenticated and online
    if (_firestore != null && _uid != null) {
      try {
        final docSnapshot = await _firestore!.collection('patient_profiles').doc(_uid).get();
        if (docSnapshot.exists && docSnapshot.data() != null) {
          final profile = PatientProfile.fromJson(docSnapshot.data()!);
          // Cache locally to Hive
          await _profileBox.put('current_profile', profile.toJson());
          return profile;
        }
      } catch (_) {
        // Sync failure, fall back to Hive cache
      }
    }

    // 2. Fetch locally from Hive cache
    final localData = _profileBox.get('current_profile');
    if (localData != null) {
      return PatientProfile.fromJson(Map<String, dynamic>.from(localData));
    }

    return null;
  }
}
