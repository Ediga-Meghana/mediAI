import '../entities/patient_profile.dart';

abstract class ProfileRepository {
  Future<void> saveProfile(PatientProfile profile);
  Future<PatientProfile?> getProfile();
}
