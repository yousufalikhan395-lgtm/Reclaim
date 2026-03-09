import 'package:reclaim/models/daily_summary_model.dart';
import 'package:reclaim/services/storage_service.dart';

class SummaryService {
  final StorageService _storage;

  SummaryService(this._storage);

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Map<String, DailySummaryModel> _loadAll() {
    final json = _storage.summariesJson;
    if (json != null && json.isNotEmpty) {
      return DailySummaryModel.decodeMap(json);
    }
    return {};
  }

  Future<void> _saveAll(Map<String, DailySummaryModel> summaries) async {
    await _storage.setSummariesJson(DailySummaryModel.encodeMap(summaries));
  }

  DailySummaryModel getToday() {
    final all = _loadAll();
    final key = _todayKey();
    return all[key] ?? DailySummaryModel(date: key);
  }

  DailySummaryModel? getForDate(String dateKey) {
    final all = _loadAll();
    return all[dateKey];
  }

  List<DailySummaryModel> getLastNDays(int n) {
    final all = _loadAll();
    final results = <DailySummaryModel>[];
    final now = DateTime.now();
    for (int i = 0; i < n; i++) {
      final date = now.subtract(Duration(days: i));
      final key =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      results.add(all[key] ?? DailySummaryModel(date: key));
    }
    return results;
  }

  Future<void> recordInterruption() async {
    final all = _loadAll();
    final key = _todayKey();
    final today = all[key] ?? DailySummaryModel(date: key);
    today.totalInterruptions++;
    all[key] = today;
    await _saveAll(all);
  }

  Future<void> recordTaskChosen() async {
    final all = _loadAll();
    final key = _todayKey();
    final today = all[key] ?? DailySummaryModel(date: key);
    today.tasksChosen++;
    all[key] = today;
    await _saveAll(all);
  }

  Future<void> recordTaskCompleted() async {
    final all = _loadAll();
    final key = _todayKey();
    final today = all[key] ?? DailySummaryModel(date: key);
    today.tasksCompleted++;
    all[key] = today;
    await _saveAll(all);
  }

  Future<void> recordTaskSkipped() async {
    final all = _loadAll();
    final key = _todayKey();
    final today = all[key] ?? DailySummaryModel(date: key);
    today.tasksSkipped++;
    all[key] = today;
    await _saveAll(all);
  }

  Future<void> recordSnooze() async {
    final all = _loadAll();
    final key = _todayKey();
    final today = all[key] ?? DailySummaryModel(date: key);
    today.snoozeCount++;
    all[key] = today;
    await _saveAll(all);
  }

  Future<void> recordIntentionalUse() async {
    final all = _loadAll();
    final key = _todayKey();
    final today = all[key] ?? DailySummaryModel(date: key);
    today.intentionalUseCount++;
    all[key] = today;
    await _saveAll(all);
  }

  // Clean up old data (keep last 30 days)
  Future<void> cleanup() async {
    final all = _loadAll();
    final now = DateTime.now();
    final cutoff = now.subtract(const Duration(days: 30));
    final cutoffKey =
        '${cutoff.year}-${cutoff.month.toString().padLeft(2, '0')}-${cutoff.day.toString().padLeft(2, '0')}';

    all.removeWhere((key, _) => key.compareTo(cutoffKey) < 0);
    await _saveAll(all);
  }
}
