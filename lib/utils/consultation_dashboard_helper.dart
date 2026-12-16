import '../models/consultation.dart';

class ConsultationDashboardHelper {
  static List<Consultation> uniqueConsultations(
    List<Consultation> source, {
    required bool isFaculty,
  }) {
    if (!isFaculty) return List<Consultation>.from(source);

    final seen = <String>{};
    final result = <Consultation>[];

    for (final item in source) {
      if (item.groupId.isNotEmpty) {
        if (!seen.add(item.groupId)) continue;
      }

      result.add(item);
    }

    return result;
  }

  static int upcomingCount(List<Consultation> consultations) {
    final now = DateTime.now();

    return consultations.where((item) {
      return item.status == 'confirmed' && item.scheduledAt.isAfter(now);
    }).length;
  }

  static int completedCount(List<Consultation> consultations) {
    return consultations.where((item) {
      return item.status == 'completed';
    }).length;
  }

  static int confirmedCount(List<Consultation> consultations) {
    return consultations.where((item) {
      return item.status == 'confirmed';
    }).length;
  }

  static List<Consultation> upcoming(
    List<Consultation> consultations, {
    int limit = 3,
  }) {
    final now = DateTime.now();

    final result = consultations.where((item) {
      return item.status == 'confirmed' && item.scheduledAt.isAfter(now);
    }).toList();

    result.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    return result.take(limit).toList();
  }

  static List<Consultation> filter({
    required List<Consultation> source,
    String search = '',
    String status = 'All',
    String type = 'All',
    DateTime? date,
  }) {
    final keyword = search.trim().toLowerCase();

    return source.where((item) {
      final matchesSearch =
          keyword.isEmpty ||
          item.title.toLowerCase().contains(keyword) ||
          item.studentName.toLowerCase().contains(keyword);

      final matchesStatus = status == 'All' || item.status == status;

      final matchesType = type == 'All' || item.consultationType == type;

      final matchesDate =
          date == null ||
          (item.scheduledAt.year == date.year &&
              item.scheduledAt.month == date.month &&
              item.scheduledAt.day == date.day);

      return matchesSearch && matchesStatus && matchesType && matchesDate;
    }).toList();
  }

  static List<int> weeklyCounts(List<Consultation> consultations) {
    final today = DateTime.now();

    final monday = DateTime(
      today.year,
      today.month,
      today.day,
    ).subtract(Duration(days: today.weekday - 1));

    return List<int>.generate(7, (index) {
      final day = monday.add(Duration(days: index));

      return consultations.where((item) {
        return item.scheduledAt.year == day.year &&
            item.scheduledAt.month == day.month &&
            item.scheduledAt.day == day.day;
      }).length;
    });
  }

  static String simpleDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;

    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$month/$day/${date.year} '
        '$hour:$minute $period';
  }
}
