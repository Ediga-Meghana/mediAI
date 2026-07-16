import '../entities/mmas8_record.dart';

abstract class ReportsRepository {
  Future<void> saveMmas8Record(Mmas8Record record);
  Future<List<Mmas8Record>> getMmas8Records();
}
