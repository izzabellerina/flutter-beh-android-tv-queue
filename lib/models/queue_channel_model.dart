import 'package:flutter_android_tv_queue/models/appointment_queue_model.dart';
import 'package:flutter_android_tv_queue/models/queue_config_schedule_model.dart';
import 'package:flutter_android_tv_queue/models/queue_room_model.dart';

class QueueChannelModel {
  final Map data;

  QueueChannelModel({required this.data});

  int get id => data['id'] ?? 0;

  String get publicId => data['public_id'] ?? "";

  String get queueType => data['queue_type'] ?? "";

  int get queueRoomId => data['queue_room_id'] ?? 0;

  DateTime? get createdAt => DateTime.tryParse(data['created_at'] ?? "");

  DateTime? get updatedAt => DateTime.tryParse(data['updated_at'] ?? "");

  DateTime? get deletedAt => DateTime.tryParse(data['deleted_at'] ?? "");

  String get createdBy => data['created_by'] ?? "";

  String get updatedBy => data['updated_by'] ?? "";

  String get deletedBy => data['deleted_by'] ?? "";

  DateTime? get startDate => DateTime.tryParse(data['start_date'] ?? "");

  DateTime? get endDate => DateTime.tryParse(data['end_date'] ?? "");

  String get channelPriority => data['channel_priority'] ?? "";

  QueueRoomModel get queueRoom =>
      QueueRoomModel(data: data['queue_room'] ?? {});

  /// คิวที่ช่องนี้กำลังเรียกอยู่ (ว่าง = ยังไม่มี) — 1 ช่องเรียกได้หลายคิว
  /// รับ object เดี่ยวด้วย เผื่อ server บางตัวยังไม่อัปเดตเป็นอาเรย์
  List<AppointmentQueueModel> get appointmentCallQueues {
    final value = data['appointment_call_queue'];
    final items = value is List ? value : [value];
    return [
      for (final item in items)
        if (item is Map) AppointmentQueueModel(data: item),
    ];
  }

  List<QueueConfigScheduleModel> get queueConfigSchedule =>
      List.from(data['queue_config_schedule'] ?? [])
          .map((e) => QueueConfigScheduleModel(data: e))
          .toList();
}
