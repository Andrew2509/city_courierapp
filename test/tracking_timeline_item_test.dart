import 'package:flutter_test/flutter_test.dart';
import 'package:city_courierapp/models/shipping/tracking_model.dart';

void main() {
  group('TrackingTimelineItem proof photo fields', () {
    test('parses_proof_photo_fields', () {
      final item = TrackingTimelineItem.fromJson({
        'status': 'picked_up',
        'photo_url': 'https://example.test/a.jpg',
        'photo_type': 'pickup_proof',
        'photo_taken_at': '2026-11-29T10:00:00Z',
      });

      expect(item.photoUrl, 'https://example.test/a.jpg');
      expect(item.photoType, 'pickup_proof');
      expect(item.photoTakenAt, DateTime.utc(2026, 11, 29, 10).toLocal());
      expect(item.photoTakenAt!.isUtc, isFalse);
    });

    test('tolerates_missing_photo_fields', () {
      final item = TrackingTimelineItem.fromJson({'status': 'delivered'});

      expect(item.photoUrl, isNull);
      expect(item.photoType, isNull);
      expect(item.photoTakenAt, isNull);
    });
  });
}
