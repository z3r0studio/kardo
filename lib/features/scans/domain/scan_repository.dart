import '../../../core/models/business_card_scan.dart';

abstract class ScanRepository {
  Future<List<BusinessCardScan>> getAll();
  Future<void> upsert(BusinessCardScan scan);
  Future<void> upsertAll(List<BusinessCardScan> scans);
  Future<void> delete(String id);
}

class InMemoryScanRepository implements ScanRepository {
  InMemoryScanRepository([List<BusinessCardScan>? initialScans])
      : _scans = [...?initialScans];

  final List<BusinessCardScan> _scans;

  @override
  Future<List<BusinessCardScan>> getAll() async {
    return List<BusinessCardScan>.from(_scans)
      ..sort((left, right) => right.updatedAt.compareTo(left.updatedAt));
  }

  @override
  Future<void> upsert(BusinessCardScan scan) async {
    final index = _scans.indexWhere((item) => item.id == scan.id);
    if (index >= 0) {
      _scans[index] = scan;
      return;
    }

    _scans.add(scan);
  }

  @override
  Future<void> upsertAll(List<BusinessCardScan> scans) async {
    for (final scan in scans) {
      await upsert(scan);
    }
  }

  @override
  Future<void> delete(String id) async {
    _scans.removeWhere((item) => item.id == id);
  }
}
