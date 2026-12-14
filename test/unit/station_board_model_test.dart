// test/unit/station_board_model_test.dart
//
// กำลังตรวจ: queue_channel ตัวเดียว / หลายตัว, ช่องที่ไม่มีคิว, signature + containsBookNo รวมทุกช่อง

import 'package:flutter_android_tv_queue/models/appointment_queue_model.dart';
import 'package:flutter_android_tv_queue/models/queue_config_call_queue_model.dart';
import 'package:flutter_android_tv_queue/models/queue_config_model.dart';
import 'package:flutter_android_tv_queue/models/station_board_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/queue_fixtures.dart';

void main() {
  /// ชื่อช่อง → public_queue ที่กำลังเรียก (null = ยังไม่มีคิว)
  StationBoardModel board(
    Map<String, String?> calls, {
    List<AppointmentQueueModel> waiting = const [],
  }) => StationBoardModel(
    station: QueueConfigModel(data: {'prefix': '2SCR'}),
    callQueue: QueueConfigCallQueueModel(
      data: {
        'prefix': '2SCR',
        'queue_channel': [
          for (final (i, MapEntry(:key, :value)) in calls.entries.indexed)
            {
              ...channel(id: i + 1, roomTh: key),
              // เหมือน API ใหม่: อาเรย์ และใช้ status_tbooknoh
              'appointment_call_queue': [
                if (value != null)
                  {'status_tbooknoh': 'BKN-$value', 'public_queue': value},
              ],
            },
        ],
      },
    ),
    waiting: waiting,
    counter: const [],
  );

  test('channel เดียว → ไม่ใช่แบบหลายช่อง, current = คิวของช่องนั้น', () {
    final b = board({'ช่อง 1': 'C0025'});

    expect(b.showsChannelList, isFalse);
    expect(b.current?.publicQueue, 'C0025');
  });

  test(
    'หลาย channel → ทุกช่องตามลำดับ API + ชื่อช่องจาก name_th, ช่องว่าง = null',
    () {
      final b = board({'ช่อง 1': 'C0025', 'ห้อง 4': null, 'ช่อง 2': 'C0031'});

      expect(b.showsChannelList, isTrue);
      expect(b.currents.map((e) => e.channel), ['ช่อง 1', 'ห้อง 4', 'ช่อง 2']);
      expect(b.currents.map((e) => e.queues.firstOrNull?.publicQueue), [
        'C0025',
        null,
        'C0031',
      ]);
    },
  );

  test('มีคิวแค่ในช่องที่ 2 → ไม่ว่าง + เจอ bookno', () {
    final b = board({'ช่อง 1': null, 'ช่อง 2': 'C0031'});

    expect(b.isEmpty, isFalse);
    expect(b.containsBookNo('BKN-C0031'), isTrue);
    expect(b.containsBookNo('BKN-C9999'), isFalse);
  });

  test('ทุกช่องว่าง + ไม่มีคิวรอ → isEmpty', () {
    expect(board({'ช่อง 1': null, 'ช่อง 2': null}).isEmpty, isTrue);
  });

  test('เลขในช่องที่ 2 เปลี่ยน → signature เปลี่ยน (fetch ใหม่ต้องรู้)', () {
    final before = board({'ช่อง 1': 'C0025', 'ช่อง 2': 'C0031'});
    final after = board({'ช่อง 1': 'C0025', 'ช่อง 2': 'C0032'});
    final same = board({'ช่อง 1': 'C0025', 'ช่อง 2': 'C0031'});

    expect(after.signature, isNot(before.signature));
    expect(same.signature, before.signature);
  });

  group('appointment_call_queue หลายรูปแบบ', () {
    StationBoardModel raw(List<Object?> values) => StationBoardModel(
      station: QueueConfigModel(data: {'prefix': '2SCR'}),
      callQueue: QueueConfigCallQueueModel(
        data: {
          'queue_channel': [
            for (final (i, value) in values.indexed)
              {
                ...channel(id: i + 1, roomTh: 'ช่อง ${i + 1}'),
                'appointment_call_queue': value,
              },
          ],
        },
      ),
      waiting: const [],
      counter: const [],
    );
    // เหมือน JSON จริงของ DEV
    Map<String, String> q(String n) => {
      'bookno': 'BKN-$n',
      'queue': '2SCR-$n',
      'public_queue': n,
    };

    test('1 ช่องมี 3 คิว → รายการเดียว ไม่แตกแถว เรียงตาม API', () {
      final b = raw([
        [q('C1'), q('C2'), q('C3')],
      ]);

      expect(b.showsChannelList, isTrue);
      expect(b.currents, hasLength(1));
      expect(b.currents.single.channel, 'ช่อง 1');
      expect(b.currents.single.queues.map((e) => e.publicQueue), [
        'C1',
        'C2',
        'C3',
      ]);
    });

    test('ทุกคิวในช่องนับใน containsBookNo / signature / isEmpty', () {
      final before = raw([
        [q('C1'), q('C2')],
      ]);
      final after = raw([
        [q('C1'), q('C3')],
      ]);

      expect(before.isEmpty, isFalse);
      expect(before.containsBookNo('BKN-C2'), isTrue);
      expect(after.signature, isNot(before.signature));
    });

    test('ย้ายคิวจากช่อง 1 ไปช่อง 2 → signature เปลี่ยน', () {
      final before = raw([
        [q('C1'), q('C2')],
        <Object?>[],
      ]);
      final after = raw([
        [q('C1')],
        [q('C2')],
      ]);
      expect(after.signature, isNot(before.signature));
    });

    test('ไม่มีคิว: [] และ null = ช่องว่าง เลขใหญ่แบบเดิม', () {
      for (final empty in <Object?>[<Object?>[], null]) {
        final b = raw([empty]);
        expect(b.showsChannelList, isFalse);
        expect(b.current, isNull);
        expect(b.currents.single.queues, isEmpty);
        expect(b.isEmpty, isTrue);
      }
    });

    test('ช่องเดียว คิวเดียว → เลขใหญ่แบบเดิม', () {
      final b = raw([
        [q('C1')],
      ]);
      expect(b.showsChannelList, isFalse);
      expect(b.current?.publicQueue, 'C1');
    });

    test('server ที่ยังส่ง object เดี่ยว + status_tbooknoh → อ่านได้', () {
      final b = raw([
        {'status_tbooknoh': 'BKN-C1', 'public_queue': 'C1'},
      ]);
      expect(b.showsChannelList, isFalse);
      expect(b.current?.publicQueue, 'C1');
      expect(b.containsBookNo('BKN-C1'), isTrue);
    });

    test('public_queue ว่าง (เจอจริงใน JSON) → แสดง queue แทน', () {
      final b = raw([
        [
          {'bookno': 'B', 'queue': '2SCR0002', 'public_queue': ''},
        ],
      ]);
      expect(b.current?.displayQueue, '2SCR0002');
    });
  });

  group('ป้ายสถานะตาม queue_type', () {
    StationBoardModel at(String queueType) => StationBoardModel(
      station: QueueConfigModel(data: {'queue_type': queueType}),
      callQueue: QueueConfigCallQueueModel(data: const {}),
      waiting: const [],
      counter: const [],
    );

    for (final queueType in ['exam2', 'exam3', 'exam4', 'exam5']) {
      test('$queueType = กำลังตรวจ', () {
        expect(at(queueType).currentLabelTh, 'กำลังตรวจ');
        expect(at(queueType).currentLabelEn, 'Providing Care');
      });
    }

    for (final queueType in [
      'accountance',
      'medicine',
      'nurse_opd1',
      'dilate1',
      'treatement1',
    ]) {
      test('$queueType = คิวปัจจุบัน', () {
        expect(at(queueType).currentLabelTh, 'คิวปัจจุบัน');
        expect(at(queueType).currentLabelEn, 'Current Queue');
      });
    }
  });

  group('oldestFirst', () {
    AppointmentQueueModel item(String queue, [String? createdAt]) =>
        AppointmentQueueModel(
          data: {'public_queue': queue, 'created_at': createdAt},
        );
    List<String> order(List<AppointmentQueueModel> items) => [
      for (final e in StationBoardModel.oldestFirst(items)) e.publicQueue,
    ];

    test('เก่า → ใหม่ เทียบเวลาจริง ไม่ใช่ข้อความ', () {
      expect(
        order([
          item('C3', '2026-10-28T06:18:59.666933Z'),
          item('C1', '2026-10-14T06:40:30Z'),
          item('C2', '2026-10-28T08:00:00+07:00'), // = 01:00Z
        ]),
        ['C1', 'C2', 'C3'],
      );
    });

    test('ไม่มี created_at ไว้ท้าย, เท่ากันเรียงด้วย public_queue', () {
      expect(
        order([
          item('C9'),
          item('C5', '2026-10-28T01:00:00Z'),
          item('C4', '2026-10-28T01:00:00Z'),
          item('C8'),
        ]),
        ['C4', 'C5', 'C8', 'C9'],
      );
    });

    test('ไม่แก้ list เดิม', () {
      final items = [
        item('C2', '2026-10-28T01:00:00Z'),
        item('C1', '2026-10-27T01:00:00Z'),
      ];
      StationBoardModel.oldestFirst(items);
      expect(items.first.publicQueue, 'C2');
    });
  });
}
