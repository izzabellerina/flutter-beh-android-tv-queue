import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_android_tv_queue/controller/queue_board_controller.dart';
import 'package:flutter_android_tv_queue/models/appointment_queue_model.dart';
import 'package:flutter_android_tv_queue/models/employee_info_model.dart';
import 'package:flutter_android_tv_queue/models/station_board_model.dart';
import 'package:flutter_android_tv_queue/widgets/queue_slot_form.dart';

/// สีจอคิว — สว่าง = แบบจอจริงของ รพ. (teal/ขาว), มืด = teal บนพื้นกรมท่า
class QueueBoardColors {
  final Color header;
  final Color onHeader;
  final Color doctorBand;
  final Color onDoctorBand;
  final Color body;
  final Color label;
  final Color number;
  final Color box;
  final Color boxTitle;
  final Color boxItem;

  const QueueBoardColors({
    required this.header,
    required this.onHeader,
    required this.doctorBand,
    required this.onDoctorBand,
    required this.body,
    required this.label,
    required this.number,
    required this.box,
    required this.boxTitle,
    required this.boxItem,
  });

  static const light = QueueBoardColors(
    header: Color(0xff2ba8b5),
    onHeader: Colors.white,
    doctorBand: Color(0xff1e6f7f),
    onDoctorBand: Colors.white,
    body: Colors.white,
    label: Color(0xff1e2a3a),
    number: Color(0xff1a9ba8),
    box: Color(0xffddf1f3),
    boxTitle: Color(0xff1e6f7f),
    boxItem: Color(0xff137c88),
  );

  static const dark = QueueBoardColors(
    header: Color(0xff127c88),
    onHeader: Colors.white,
    doctorBand: Color(0xff0e4e5a),
    onDoctorBand: Color(0xffe8eef5),
    body: Color(0xff0f1b2b),
    label: Color(0xffe8eef5),
    number: Color(0xff5fd3dd),
    box: Color(0xff15303c),
    boxTitle: Color(0xff8fd9e0),
    boxItem: Color(0xffbdeff3),
  );

  static QueueBoardColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// จอคิว 1 ชุด เรียงบนลงล่าง: ห้อง → แพทย์ → กำลังตรวจ → คิวรอ → ติดต่อเคาน์เตอร์
/// ใช้กับคิวคู่ (ชุดละครึ่งจอ) และคิวเดี่ยว ทั้งแนวตั้ง/แนวนอน — ขนาดทุกอย่างคิดจาก [unit]
class QueueBoardView extends StatelessWidget {
  final QueueBoardController controller;

  /// แพทย์ที่เลือกในหน้าตั้งค่า — null = ไม่แสดงการ์ดแพทย์
  final EmployeeInfoModel? doctor;

  /// แถวของคิวรอ (คอลัมน์ละ 3)
  final int waitingRows;
  final int counterRows;

  /// เลขที่กำลังประกาศเสียง (null = ปิดเสียง) — ตรงกับกำลังตรวจ → ไฮไลต์
  final ValueListenable<String?>? announcing;

  /// ประหยัดความสูงให้รายการกำลังตรวจ — การ์ดแพทย์ย่อ + หัวข้อบรรทัดเดียว (คิวคู่ที่มีการ์ดแพทย์)
  final bool compact;

  const QueueBoardView({
    super.key,
    required this.controller,
    required this.doctor,
    this.waitingRows = 2,
    this.counterRows = 2,
    this.announcing,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = QueueBoardColors.of(context);

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          // ขนาดคิดจากความกว้าง แต่ไม่เกินความสูง/31.5 — บอร์ดกว้างกว่าสูง
          // (คิวเดี่ยวแนวนอน, คิวคู่แนวตั้ง) ได้สัดส่วนเท่าคิวคู่แนวนอน (479×540) ที่พอดีจอ
          // แนวเดิม (คิวเดี่ยวแนวตั้ง 540×960, คิวคู่แนวนอน) ยังคิดจากความกว้างเท่าเดิม
          final unit = min(
            constraints.maxWidth / 28,
            constraints.maxHeight / 31.5,
          ).clamp(10.0, 26.0);
          final board = controller.board;

          // เต็มจอ — ไม่มีมุมโค้ง
          return ColoredBox(
            color: colors.body,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(controller: controller, colors: colors, unit: unit),
                if (doctor != null)
                  _DoctorBand(
                    doctor: doctor!,
                    compact: compact,
                    colors: colors,
                    unit: unit,
                  ),
                Expanded(
                  child: board == null
                      ? _Loading(
                          controller: controller,
                          colors: colors,
                          unit: unit,
                        )
                      : _CurrentQueue(
                          board: board,
                          compact: compact,
                          announcing: announcing,
                          colors: colors,
                          unit: unit,
                        ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(unit, 0, unit, unit * 0.6),
                  child: Column(
                    children: [
                      _QueueBox(
                        title: 'คิวที่รอ (Waiting)',
                        items: board?.waiting ?? const [],
                        rows: waitingRows,
                        colors: colors,
                        unit: unit,
                      ),
                      SizedBox(height: unit * 0.6),
                      _QueueBox(
                        title: 'ติดต่อเคาน์เตอร์ (Contact Counter)',
                        items: board?.counter ?? const [],
                        rows: counterRows,
                        colors: colors,
                        unit: unit,
                      ),
                    ],
                  ),
                ),
                if (controller.error != null && board != null)
                  Padding(
                    padding: EdgeInsets.only(bottom: unit * 0.4),
                    child: Text(
                      controller.error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: unit * 0.8,
                        color: colors.label.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final QueueBoardController controller;
  final QueueBoardColors colors;
  final double unit;

  const _Header({
    required this.controller,
    required this.colors,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    final board = controller.board;
    final stations = controller.stations;

    return Container(
      color: colors.header,
      padding: EdgeInsets.symmetric(horizontal: unit, vertical: unit * 0.5),
      child: Column(
        children: [
          Text(
            board?.roomNameTh ?? ' ',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: unit * 2.1,
              fontWeight: FontWeight.w700,
              color: colors.onHeader,
              height: 1.15,
            ),
          ),
          if ((board?.roomNameEn ?? '').isNotEmpty)
            Text(
              board!.roomNameEn.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: unit * 1.0,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w600,
                color: colors.onHeader.withValues(alpha: 0.9),
              ),
            ),
          // AUTO ROTATION: จุดบอกว่ากำลังวนอยู่ที่ station ไหน
          if (controller.rotating)
            Padding(
              padding: EdgeInsets.only(top: unit * 0.3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < stations.length; i++)
                    Container(
                      width: unit * (i == controller.index ? 1.4 : 0.5),
                      height: unit * 0.5,
                      margin: EdgeInsets.symmetric(horizontal: unit * 0.15),
                      decoration: BoxDecoration(
                        color: colors.onHeader.withValues(
                          alpha: i == controller.index ? 1 : 0.45,
                        ),
                        borderRadius: BorderRadius.circular(unit),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DoctorBand extends StatelessWidget {
  final EmployeeInfoModel doctor;
  final bool compact;
  final QueueBoardColors colors;
  final double unit;

  const _DoctorBand({
    required this.doctor,
    required this.compact,
    required this.colors,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    final license = doctor.licenseNumber.trim();
    final showLicense = license.isNotEmpty && license.toLowerCase() != 'none';

    TextStyle style(double size, {FontWeight weight = FontWeight.w400}) =>
        TextStyle(
          fontSize: unit * size,
          fontWeight: weight,
          color: colors.onDoctorBand,
          height: 1.2,
        );

    if (compact) {
      return Container(
        color: colors.doctorBand,
        padding: EdgeInsets.symmetric(horizontal: unit, vertical: unit * 0.25),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(unit * 0.12),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: DoctorAvatar(
                path: doctor.avatarImagePath,
                size: unit * 2.3,
              ),
            ),
            SizedBox(width: unit * 0.6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctor.fullnameWithMid,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style(1.3, weight: FontWeight.w700),
                  ),
                  // ยาวกว่าที่ → ย่อทั้งบรรทัด ไม่ตัดคำ
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        if (doctor.fullnameEnWithMid.isNotEmpty)
                          Text(doctor.fullnameEnWithMid, style: style(0.85)),
                        if (doctor.fullnameEnWithMid.isNotEmpty && showLicense)
                          Text(' · ', style: style(0.85)),
                        if (showLicense)
                          Text('License Number : $license', style: style(0.85)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      color: colors.doctorBand,
      padding: EdgeInsets.symmetric(horizontal: unit, vertical: unit * 0.5),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(unit * 0.15),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: DoctorAvatar(path: doctor.avatarImagePath, size: unit * 3.6),
          ),
          SizedBox(width: unit * 0.8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doctor.fullnameWithMid,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style(1.45, weight: FontWeight.w700),
                ),
                if (doctor.fullnameEnWithMid.isNotEmpty)
                  Text(
                    doctor.fullnameEnWithMid,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style(1.0),
                  ),
                if (showLicense)
                  Text('License Number : $license', style: style(0.8)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// เลขกำลังตรวจใหม่ → ขยาย + จางเข้า
Widget _newNumberTransition(Widget child, Animation<double> animation) =>
    ScaleTransition(
      scale: Tween(
        begin: 1.35,
        end: 1.0,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutBack)),
      child: FadeTransition(opacity: animation, child: child),
    );

/// กำลังตรวจ — queue_channel ตัวเดียว = เลขใหญ่กลางจอ, หลายตัว = รายการเลขคิว + ชื่อช่อง
class _CurrentQueue extends StatelessWidget {
  final StationBoardModel board;
  final bool compact;
  final ValueListenable<String?>? announcing;
  final QueueBoardColors colors;
  final double unit;

  const _CurrentQueue({
    required this.board,
    required this.compact,
    required this.announcing,
    required this.colors,
    required this.unit,
  });

  /// กำลังประกาศเลขนี้ → กรอบ + พื้นเน้น (ช่วยคนที่ไม่ได้ยินเสียง)
  Widget _highlight(String number, Widget child) {
    final listenable = announcing;
    if (listenable == null || number.isEmpty) return child;

    return ValueListenableBuilder<String?>(
      valueListenable: listenable,
      builder: (context, value, _) {
        final on = value == number;
        return AnimatedContainer(
          key: on ? const ValueKey('announcing-highlight') : null,
          duration: const Duration(milliseconds: 300),
          margin: EdgeInsets.only(top: unit * 0.3),
          decoration: BoxDecoration(
            color: on ? colors.box : Colors.transparent,
            borderRadius: BorderRadius.circular(unit),
            border: Border.all(
              width: unit * 0.25,
              color: on ? colors.number : Colors.transparent,
            ),
          ),
          child: child,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final number = board.current?.displayQueue ?? '';
    final titleTh = Text(
      board.currentLabelTh,
      style: TextStyle(
        fontSize: unit * 1.6,
        fontWeight: FontWeight.w700,
        color: colors.label,
        height: 1.1,
      ),
    );
    final titleEn = Text(
      '(${board.currentLabelEn})',
      style: TextStyle(fontSize: unit * 0.95, color: colors.label),
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: unit, vertical: unit * 0.4),
      child: Column(
        children: [
          if (compact)
            // ยาวกว่าที่ → ย่อทั้งบรรทัด ไม่ล้น
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  titleTh,
                  SizedBox(width: unit * 0.5),
                  titleEn,
                ],
              ),
            )
          else ...[
            titleTh,
            titleEn,
          ],
          Expanded(
            child: board.showsChannelList
                ? _ChannelList(
                    channels: board.currents,
                    announcing: announcing,
                    colors: colors,
                    unit: unit,
                  )
                // เลขใหม่ → ขยาย + จางเข้า ให้คนในห้องรอสังเกตเห็น
                : _highlight(
                    number,
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 450),
                      transitionBuilder: _newNumberTransition,
                      child: FittedBox(
                        key: ValueKey(number),
                        fit: BoxFit.scaleDown,
                        child: Text(
                          number.isEmpty ? '—' : number,
                          style: TextStyle(
                            // ไม่มีคิว: ขีดเล็ก ไม่ให้ดูเหมือนแท่งสี่เหลี่ยม
                            fontSize: unit * (number.isEmpty ? 3 : 7),
                            fontWeight: FontWeight.w700,
                            color: colors.number,
                            height: 1.1,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// กำลังตรวจแบบรายการ — ช่องละแถว แสดงครบทุกช่อง สูงตามจำนวนบรรทัดเลขคิว;
/// แถวเตี้ยจนอ่านไม่ออก (เช่น คิวคู่ + การ์ดแพทย์ + 4 ช่อง) → แบ่ง 2 คอลัมน์
class _ChannelList extends StatelessWidget {
  /// ความสูงบรรทัดต่ำสุดก่อนแบ่ง 2 คอลัมน์ (คูณ unit)
  static const minRowUnits = 1.8;

  final List<ChannelQueues> channels;
  final ValueListenable<String?>? announcing;
  final QueueBoardColors colors;
  final double unit;

  const _ChannelList({
    required this.channels,
    required this.announcing,
    required this.colors,
    required this.unit,
  });

  int _lines(ChannelQueues c) =>
      max(1, (c.queues.length / _QueueBox.columns).ceil());

  int _rowLines(List<ChannelQueues> row) => row.map(_lines).reduce(max);

  /// 2 คอลัมน์: ช่องคิวเดียวจับคู่กัน, ช่องหลายคิวกินเต็มความกว้าง (เลขคิวต้องใช้ที่)
  List<List<ChannelQueues>> _paired() {
    final rows = <List<ChannelQueues>>[];
    for (final c in channels) {
      final last = rows.lastOrNull;
      if (c.queues.length <= 1 &&
          last != null &&
          last.length == 1 &&
          last.first.queues.length <= 1) {
        last.add(c);
      } else {
        rows.add([c]);
      }
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // ช่องเยอะ/พื้นที่น้อย → ระยะห่างกับขอบบนย่อตามแถวด้วย ไม่ให้ล้น
        final top = min(unit * 0.4, constraints.maxHeight * 0.05);
        final space = max(0.0, constraints.maxHeight - top);

        double gapOf(int rows) => min(unit * 0.45, space / rows * 0.15);
        double lineHeightOf(List<List<ChannelQueues>> rows) {
          final lines = rows.map(_rowLines).reduce((a, b) => a + b);
          final gaps = gapOf(rows.length) * (rows.length - 1);
          return min((space - gaps) / lines, unit * 5.2);
        }

        final oneColumn = [
          for (final c in channels) [c],
        ];
        final twoColumns =
            channels.length > 1 && lineHeightOf(oneColumn) < unit * minRowUnits;
        final rows = twoColumns ? _paired() : oneColumn;
        final gap = gapOf(rows.length);
        final lineHeight = lineHeightOf(rows);

        Widget cell(ChannelQueues c, double height) => _ChannelRow(
          channel: c.channel,
          numbers: [for (final q in c.queues) q.displayQueue],
          height: height,
          announcing: announcing,
          colors: colors,
          unit: unit,
        );

        return Padding(
          padding: EdgeInsets.only(top: top),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final (r, row) in rows.indexed) ...[
                if (r > 0) SizedBox(height: gap),
                if (twoColumns && row.first.queues.length <= 1)
                  Row(
                    children: [
                      Expanded(child: cell(row.first, lineHeight)),
                      SizedBox(width: unit * 0.45),
                      Expanded(
                        child: row.length > 1
                            ? cell(row.last, lineHeight)
                            : const SizedBox.shrink(),
                      ),
                    ],
                  )
                else
                  cell(row.first, lineHeight * _rowLines(row)),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// 1 ช่อง: แถบสี | เลขคิว ··· ป้ายชื่อช่อง (ชิดขวา)
/// คิวเดียว = เลขใหญ่ชิดซ้าย, หลายคิว = ตาราง 3 คอลัมน์แบบกล่องคิวรอ
class _ChannelRow extends StatelessWidget {
  final String channel;
  final List<String> numbers;
  final double height;
  final ValueListenable<String?>? announcing;
  final QueueBoardColors colors;
  final double unit;

  const _ChannelRow({
    required this.channel,
    required this.numbers,
    required this.height,
    required this.announcing,
    required this.colors,
    required this.unit,
  });

  bool get _isGrid => numbers.length > 1;

  /// เลขใหม่ → ขยาย + จางเข้า เฉพาะเลขนั้น
  Widget _number(String number, double lineHeight, Alignment alignment) {
    final hasQueue = number.isNotEmpty;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      transitionBuilder: _newNumberTransition,
      layoutBuilder: (current, previous) =>
          Stack(alignment: alignment, children: [...previous, ?current]),
      child: FittedBox(
        key: ValueKey(number),
        fit: BoxFit.scaleDown,
        alignment: alignment,
        child: Text(
          hasQueue ? number : '-',
          style: TextStyle(
            fontSize: lineHeight * 0.62,
            fontWeight: FontWeight.w800,
            color: colors.number.withValues(alpha: hasQueue ? 1 : 0.4),
            height: 1.1,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }

  Widget _numbers() {
    if (!_isGrid) {
      return _number(numbers.firstOrNull ?? '', height, Alignment.centerLeft);
    }

    const columns = _QueueBox.columns;
    final lines = (numbers.length / columns).ceil();
    return Column(
      children: [
        for (var line = 0; line < lines; line++)
          Expanded(
            child: Row(
              children: [
                for (var c = 0; c < columns; c++)
                  Expanded(
                    // เลขย่อเต็มช่องพอดีขอบ — ไม่เว้นระยะจะชนช่องข้าง ๆ ("C0022C0021")
                    child: line * columns + c < numbers.length
                        ? Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: unit * 0.4,
                            ),
                            child: _number(
                              numbers[line * columns + c],
                              height / lines,
                              Alignment.center,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _row(bool on) {
    final radius = BorderRadius.circular(unit * 0.7);
    // ป้ายคิดจากความสูง 1 บรรทัด — ช่องหลายบรรทัดป้ายไม่โตตาม
    final lineHeight =
        height / max(1, (numbers.length / _QueueBox.columns).ceil());

    // ความสูงไม่ animate — AUTO ROTATION สลับ station ที่จำนวนช่องต่างกันจะล้นระหว่างทาง
    return SizedBox(
      height: height,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: colors.box,
          borderRadius: radius,
          border: Border.all(
            width: unit * 0.2,
            color: on ? colors.number : Colors.transparent,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // key อยู่ที่แถบสี (ไม่มีลูก) — ใส่ที่กรอบจะสร้างทั้งแถวใหม่ กรอบ/เลขไม่ animate
            Container(
              key: on ? const ValueKey('announcing-highlight') : null,
              width: unit * 0.45,
              color: colors.number.withValues(
                alpha: numbers.isNotEmpty ? 1 : 0.3,
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: unit * 0.8,
                  vertical: lineHeight * 0.1,
                ),
                child: Row(
                  children: [
                    // หลายคิวให้ที่เลขคิวมากกว่า — ป้ายย่อตามที่เหลือ
                    Expanded(flex: _isGrid ? 4 : 3, child: _numbers()),
                    SizedBox(width: unit * 0.6),
                    Expanded(
                      flex: _isGrid ? 1 : 2,
                      child: Align(
                        alignment: Alignment.centerRight,
                        // ชื่อช่องยาวกว่าที่ → ย่อทั้งป้าย ไม่ตัดคำ ("ช่...")
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: unit * 0.7,
                              vertical: unit * 0.2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.header,
                              borderRadius: BorderRadius.circular(unit * 0.5),
                            ),
                            child: Text(
                              channel,
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: (lineHeight * 0.4).clamp(
                                  0.0,
                                  unit * 1.5,
                                ),
                                fontWeight: FontWeight.w700,
                                color: colors.onHeader,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final listenable = announcing;
    if (listenable == null || numbers.isEmpty) return _row(false);

    return ValueListenableBuilder<String?>(
      valueListenable: listenable,
      builder: (context, value, _) => _row(numbers.contains(value)),
    );
  }
}

class _QueueBox extends StatelessWidget {
  static const columns = 3;

  /// คิวเกินที่ → เพิ่มแถว + คอลัมน์ได้สูงสุดกี่ขั้น (เล็กกว่านี้อ่านจากไกลไม่ออก)
  static const maxShrinkSteps = 3;

  final String title;
  final List<AppointmentQueueModel> items;
  final int rows;
  final QueueBoardColors colors;
  final double unit;

  const _QueueBox({
    required this.title,
    required this.items,
    required this.rows,
    required this.colors,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    // เกินที่ → เพิ่มทีละ 1 แถว + 1 คอลัมน์ ตัวอักษรย่อตามแถว กล่องสูงเท่าเดิม
    var gridRows = rows;
    var gridColumns = columns;
    while (items.length > gridRows * gridColumns &&
        gridRows < rows + maxShrinkSteps) {
      gridRows++;
      gridColumns++;
    }

    // เกินขนาดเล็กสุดแล้วค่อยใช้ "+N"
    final capacity = gridRows * gridColumns;
    final overflow = items.length > capacity;
    final shown = overflow ? items.take(capacity - 1).toList() : items;
    final labels = [
      ...shown.map((e) => e.displayQueue),
      if (overflow) '+${items.length - shown.length}',
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: unit * 0.8,
        vertical: unit * 0.4,
      ),
      decoration: BoxDecoration(
        color: colors.box,
        borderRadius: BorderRadius.circular(unit * 0.7),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: unit * 1.05,
              fontWeight: FontWeight.w600,
              color: colors.boxTitle,
            ),
          ),
          for (var r = 0; r < gridRows; r++)
            Row(
              children: [
                for (var c = 0; c < gridColumns; c++)
                  Expanded(
                    child: Text(
                      _labelAt(labels, r * gridColumns + c, isFirstRow: r == 0),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: unit * 1.55 * rows / gridRows,
                        fontWeight: FontWeight.w700,
                        color: colors.boxItem,
                        height: 1.25,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  /// ช่องว่างเว้นไว้ให้กล่องสูงคงที่ — ไม่มีคิวเลยแสดง "—" ช่องกลางแถวแรก
  String _labelAt(List<String> labels, int i, {required bool isFirstRow}) {
    if (i < labels.length) return labels[i];
    if (labels.isEmpty && isFirstRow && i == 1) return '—';
    return '';
  }
}

class _Loading extends StatelessWidget {
  final QueueBoardController controller;
  final QueueBoardColors colors;
  final double unit;

  const _Loading({
    required this.controller,
    required this.colors,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    final error = controller.error;
    return Center(
      child: error == null
          ? CircularProgressIndicator(color: colors.number)
          : Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: unit * 1.1, color: colors.label),
            ),
    );
  }
}
