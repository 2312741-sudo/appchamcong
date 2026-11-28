// NHẬT KÝ LỊCH LÀM (stores/{storeId}/schedule_logs) — mỗi lần đăng ký / sửa / xếp lịch trên app ghi lại: ai làm, lúc nào,
// loại thao tác và TỪNG NGÀY của TỪNG NHÂN VIÊN đổi từ ca gì sang ca gì. Web xem / xuất Excel ở "Lịch sử thao tác"
// (webquanlychamcong: app/dashboard/schedule-history, lib/scheduleLog.ts — cùng cấu trúc bản ghi).
import 'package:cloud_firestore/cloud_firestore.dart';

const scheduleDays = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];

class ScheduleChange {
  final String userId;
  final String userName;
  final String day;
  final List<String> before;
  final List<String> after;
  const ScheduleChange(this.userId, this.userName, this.day, this.before, this.after);

  Map<String, dynamic> toMap() => {'userId': userId, 'userName': userName, 'day': day, 'before': before, 'after': after};
}

List<String> _norm(dynamic v) {
  if (v is List) return [for (final e in v) if (e != null && e.toString().isNotEmpty && e.toString() != 'off') e.toString()];
  if (v is String && v.isNotEmpty && v != 'off') return [v];
  return const [];
}

bool _same(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  final x = [...a]..sort();
  final y = [...b]..sort();
  for (var i = 0; i < x.length; i++) {
    if (x[i] != y[i]) return false;
  }
  return true;
}

/// So lịch trước / sau (shifts: uid → {monday: [...], ...}) của [userIds] → các ngày bị đổi. Khớp diffSchedules (web).
List<ScheduleChange> diffSchedules(
  Map<String, dynamic>? before,
  Map<String, dynamic>? after,
  String Function(String uid) nameOf,
  Iterable<String> userIds,
) {
  final out = <ScheduleChange>[];
  for (final uid in {...userIds}) {
    final b = before?[uid];
    final a = after?[uid];
    for (final day in scheduleDays) {
      final x = _norm(b is Map ? b[day] : null);
      final y = _norm(a is Map ? a[day] : null);
      if (!_same(x, y)) {
        final n = nameOf(uid);
        out.add(ScheduleChange(uid, n.isEmpty ? uid : n, day, x, y));
      }
    }
  }
  return out;
}

/// Ghi một bản nhật ký (lỗi không làm hỏng việc lưu lịch). Không có thay đổi → bỏ qua.
Future<void> writeScheduleLog(
  FirebaseFirestore fs,
  String storeId, {
  required String weekStart,
  required String action, // register | edit
  required String actorUid,
  required String actorName,
  required String actorRole,
  required List<ScheduleChange> changes,
}) async {
  if (changes.isEmpty) return;
  try {
    await fs.collection('stores').doc(storeId).collection('schedule_logs').add({
      'weekStart': weekStart,
      'action': action,
      'source': 'app',
      'actorUid': actorUid,
      'actorName': actorName,
      'actorRole': actorRole,
      'changes': [for (final c in changes.take(400)) c.toMap()],
      'changeCount': changes.length,
      'atMs': DateTime.now().millisecondsSinceEpoch,
      'at': FieldValue.serverTimestamp(),
    });
  } catch (_) {}
}
