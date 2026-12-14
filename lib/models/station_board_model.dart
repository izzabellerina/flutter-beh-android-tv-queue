import 'package:flutter_android_tv_queue/models/appointment_queue_model.dart';
import 'package:flutter_android_tv_queue/models/queue_config_call_queue_model.dart';
import 'package:flutter_android_tv_queue/models/queue_config_model.dart';

/// 1 ช่อง + คิวที่ช่องนั้นกำลังเรียก (ว่าง = ยังไม่มีคิว)
typedef ChannelQueues = ({String channel, List<AppointmentQueueModel> queues});

/// ข้อมูลที่จอแสดงสำหรับ 1 station ณ เวลาหนึ่ง
class StationBoardModel {
  final QueueConfigModel station;
  final QueueConfigCallQueueModel callQueue;

  /// call_queue_status = CALLING
  final List<AppointmentQueueModel> waiting;

  /// call_queue_status = DENIED
  final List<AppointmentQueueModel> counter;

  const StationBoardModel({
    required this.station,
    required this.callQueue,
    required this.waiting,
    required this.counter,
  });

  /// คิวของจอแบบเลขใหญ่ (ช่องเดียว คิวเดียว) — แบบอื่นใช้ [currents]
  AppointmentQueueModel? get current => _serving.firstOrNull;

  /// กำลังตรวจช่องละ 1 รายการ ตามลำดับ queue_channel
  List<ChannelQueues> get currents => [
    for (final c in callQueue.queueChannel)
      (channel: c.queueRoom.nameTh, queues: c.appointmentCallQueues),
  ];

  /// หลายช่อง หรือช่องเดียวมีหลายคิว → จอแสดงเป็นรายการ เลขคิว + ชื่อช่อง
  bool get showsChannelList {
    final channels = currents;
    return channels.length > 1 || channels.any((c) => c.queues.length > 1);
  }

  /// ห้องตรวจ (exam2, exam3 …) — queue_category/TYPE แยกไม่ได้ (กลุ่มเดียวกันมี dilate, treatement ด้วย)
  bool get isExamRoom => station.queueType.startsWith('exam');

  String get currentLabelTh => isExamRoom ? 'กำลังตรวจ' : 'คิวปัจจุบัน';

  String get currentLabelEn => isExamRoom ? 'Providing Care' : 'Current Queue';

  /// คิวรอ/ติดต่อเคาน์เตอร์ เรียงตาม created_at เก่า → ใหม่ (API ส่งมาใหม่ → เก่า)
  /// ไม่มี created_at ไว้ท้าย, เท่ากันเรียงด้วย public_queue
  static List<AppointmentQueueModel> oldestFirst(
    List<AppointmentQueueModel> items,
  ) {
    int compare(AppointmentQueueModel a, AppointmentQueueModel b) {
      final (at, bt) = (a.createdAt, b.createdAt);
      final byTime = switch ((at, bt)) {
        (null, null) => 0,
        (null, _) => 1,
        (_, null) => -1,
        (_, _) => at!.compareTo(bt!),
      };
      return byTime != 0 ? byTime : a.publicQueue.compareTo(b.publicQueue);
    }

    return [...items]..sort(compare);
  }

  Iterable<AppointmentQueueModel> get _serving =>
      currents.expand((e) => e.queues);

  /// prefix สำหรับเทียบกับ `data.queue` ของ socket เช่น "2SCR"
  String get queuePrefix =>
      callQueue.prefix.isNotEmpty ? callQueue.prefix : station.prefix;

  /// ไม่มีคิวค้างเลย (กำลังตรวจ/รอ/ติดต่อเคาน์เตอร์) → AUTO ROTATION ค้างแค่ 10 วิ
  bool get isEmpty => _serving.isEmpty && waiting.isEmpty && counter.isEmpty;

  /// ใช้เทียบว่าข้อมูลเปลี่ยนไหมหลัง fetch ซ้ำ
  String get signature => [
    currents.map((e) => e.queues.map((q) => q.bookNo).join('+')).join(','),
    waiting.map((e) => e.bookNo).join(','),
    counter.map((e) => e.bookNo).join(','),
  ].join('|');

  bool containsBookNo(String bookNo) {
    if (bookNo.isEmpty) return false;
    return _serving.any((e) => e.bookNo == bookNo) ||
        waiting.any((e) => e.bookNo == bookNo) ||
        counter.any((e) => e.bookNo == bookNo);
  }

  /// building_room บาง station เป็น null → ใช้ชื่อ station แทน
  String get roomNameTh {
    final name = callQueue.buildingRoom.nameTh;
    if (name.isNotEmpty) return name;
    return station.description.isNotEmpty
        ? station.description
        : callQueue.description;
  }

  String get roomNameEn {
    final name = callQueue.buildingRoom.nameEn;
    return name == roomNameTh ? '' : name;
  }
}
