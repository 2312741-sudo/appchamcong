import 'package:flutter_test/flutter_test.dart';
import 'package:cham_cong_tram/features/schedule/repositories/schedule_log.dart';

void main() {
  String name(String uid) => {'u1': 'Bình', 'u2': 'Chi'}[uid] ?? '';

  test('nhật ký lịch làm: chỉ ghi ngày thay đổi, trước → sau', () {
    final before = {
      'u1': {'monday': ['morning'], 'tuesday': <String>[], 'wednesday': 'off'},
      'u2': {'monday': ['afternoon']},
    };
    final after = {
      'u1': {'monday': ['morning'], 'tuesday': ['afternoon|bep'], 'wednesday': <String>[]},
      'u2': {'monday': ['afternoon']},
    };
    final c = diffSchedules(before, after, name, ['u1', 'u2']);
    expect(c.map((x) => [x.userName, x.day, x.before, x.after]).toList(), [
      ['Bình', 'tuesday', <String>[], ['afternoon|bep']],
    ]);
  });

  test('đổi thứ tự ca không tính là thay đổi; nhân viên mới (chưa có lịch) ghi đủ ngày có ca', () {
    final c = diffSchedules(
      {'u1': {'monday': ['a', 'b']}},
      {'u1': {'monday': ['b', 'a']}, 'u3': {'friday': ['a']}},
      name,
      ['u1', 'u3'],
    );
    expect(c.map((x) => [x.userName, x.day, x.after]).toList(), [
      ['u3', 'friday', ['a']],
    ]);
  });
}
