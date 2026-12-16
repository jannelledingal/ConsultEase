import 'package:cloud_functions/cloud_functions.dart';

class BookingService {
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(
    region: 'asia-southeast1',
  );

  Future<Map<String, dynamic>> _call(
    String functionName,
    Map<String, dynamic> data,
  ) async {
    try {
      final callable = _functions.httpsCallable(functionName);

      final response = await callable.call(data);

      return Map<String, dynamic>.from(response.data as Map);
    } on FirebaseFunctionsException catch (error) {
      throw Exception(error.message ?? 'Unable to complete booking operation.');
    }
  }

  // CREATE A NEW BOOKING
  Future<String> createBooking({
    required String title,
    required String consultationType,
    required List<String> studentIds,
    required DateTime scheduledAt,
    required int durationMinutes,
    required String notes,
  }) async {
    final result = await _call('createConsultationBooking', {
      'title': title.trim(),
      'consultationType': consultationType,
      'studentIds': studentIds,
      'startMs': scheduledAt.millisecondsSinceEpoch,
      'durationMinutes': durationMinutes,
      'notes': notes.trim(),
    });

    return result['bookingId'] as String;
  }

  // EDIT OR COMPLETE AN EXISTING BOOKING
  Future<void> updateBooking({
    required String bookingId,
    required String title,
    required String consultationType,
    required DateTime scheduledAt,
    required int durationMinutes,
    required String notes,
    required String status,
  }) async {
    await _call('updateConsultationBooking', {
      'bookingId': bookingId,
      'title': title.trim(),
      'consultationType': consultationType,
      'startMs': scheduledAt.millisecondsSinceEpoch,
      'durationMinutes': durationMinutes,
      'notes': notes.trim(),
      'status': status,
    });
  }

  // DELETE THE ENTIRE BOOKING
  Future<void> deleteBooking(String bookingId) async {
    await _call('deleteConsultationBooking', {'bookingId': bookingId});
  }
}
