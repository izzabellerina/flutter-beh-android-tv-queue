import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_android_tv_queue/helper/format_date.dart';
import 'package:flutter_android_tv_queue/theme/app_theme.dart';
import 'package:flutter_android_tv_queue/widgets/app_version_text.dart';

/// แผงแบรนด์ของหน้า login (แนวนอน = ซ้าย, แนวตั้ง = บน) — โลโก้, ชื่อระบบ, นาฬิกา, เวอร์ชันแอป
class BrandPanel extends StatelessWidget {
  const BrandPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = TvColors.of(context);
    final onPanel = colors.onBrandPanel;
    final portrait = MediaQuery.orientationOf(context) == Orientation.portrait;

    final logo = Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Image.asset('assets/logo/logo.png', height: 56),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'BEH',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: onPanel,
                  height: 1.1,
                ),
              ),
              Text(
                'Bangkok Eye Hospital',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: onPanel.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
        ),
        // แนวตั้ง: เวลาขึ้นมาอยู่แถวโลโก้ ประหยัดความสูงให้ฟอร์มข้างล่าง
        if (portrait) _Clock(color: onPanel, part: _ClockPart.time),
      ],
    );
    final title = [
      Text(
        'ระบบเรียกคิว',
        style: theme.textTheme.headlineMedium?.copyWith(color: onPanel),
      ),
      Text(
        'จอแสดงคิวห้องตรวจ',
        style: theme.textTheme.titleMedium?.copyWith(
          color: onPanel.withValues(alpha: 0.75),
          fontWeight: FontWeight.w400,
        ),
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: colors.brandPanel,
        borderRadius: BorderRadius.circular(24),
      ),
      padding: portrait
          ? const EdgeInsets.fromLTRB(28, 20, 28, 20)
          : const EdgeInsets.fromLTRB(40, 36, 40, 32),
      // แนวตั้ง: สูงเท่าเนื้อหา (ไม่มี Spacer) — ที่เหลือให้ฟอร์ม login
      child: portrait
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                logo,
                const SizedBox(height: 16),
                ...title,
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: _Clock(color: onPanel, part: _ClockPart.date),
                    ),
                    const AppVersionText(),
                  ],
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                logo,
                const Spacer(),
                ...title,
                const Spacer(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(child: _Clock(color: onPanel)),
                    const AppVersionText(),
                  ],
                ),
              ],
            ),
    );
  }
}

enum _ClockPart { full, time, date }

class _Clock extends StatefulWidget {
  final Color color;
  final _ClockPart part;

  const _Clock({required this.color, this.part = _ClockPart.full});

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  late DateTime _now = DateTime.now();
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() => _now = DateTime.now()),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final time = Text(
      FormatDate.time(_now),
      style: theme.textTheme.displaySmall?.copyWith(
        color: widget.color,
        height: 1.1,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    final date = Text(
      FormatDate.thaiFullDate(_now),
      style: theme.textTheme.titleMedium?.copyWith(
        color: widget.color.withValues(alpha: 0.75),
        fontWeight: FontWeight.w400,
      ),
    );

    return switch (widget.part) {
      _ClockPart.time => time,
      _ClockPart.date => date,
      _ClockPart.full => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [time, date],
      ),
    };
  }
}
