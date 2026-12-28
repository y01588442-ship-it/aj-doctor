import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models.dart';
import 'realistic_tooth.dart';

/// مخطط الأسنان التشريحي الفاخر لتطبيق عَاج:
/// - وضع «القوس الواقعي (32)»: منحنى فك علوي وسفلي طبيعي فوق لثة ثلاثية الأبعاد مع تكبير/تحريك (Pinch-to-Zoom)
/// - وضع «تقسيم مريح (8×4)»: صفّان متناظران لكل فك لتسهيل الضغط السريع بيد واحدة على الجوال
/// - شريط إحصائيات فوري (سليم / متداخل / إجراءات) + شارات R/L + خط الوسط الجليدي
class LuxuryDentalArch extends StatefulWidget {
  final List<int> upperNums;
  final List<int> lowerNums;
  final Map<String, dynamic> teeth;
  final List<dynamic> history;
  final List<ToothProcMeta> allProcedures;
  final Set<int> selectedTeeth;
  final bool multiSelect;
  final List<String> Function(Map<String, dynamic> toothData, List<dynamic> hist, int tooth) resolveStatuses;
  final void Function(int toothNumber) onToothTap;

  const LuxuryDentalArch({
    super.key,
    required this.upperNums,
    required this.lowerNums,
    required this.teeth,
    required this.history,
    required this.allProcedures,
    required this.selectedTeeth,
    required this.multiSelect,
    required this.resolveStatuses,
    required this.onToothTap,
  });

  @override
  State<LuxuryDentalArch> createState() => _LuxuryDentalArchState();
}

class _LuxuryDentalArchState extends State<LuxuryDentalArch> {
  bool _fullArchMode = true;

  @override
  Widget build(BuildContext context) {
    int affected = 0;
    int totalProcs = 0;
    final all = [...widget.upperNums, ...widget.lowerNums];
    for (final n in all) {
      final tData = widget.teeth[n.toString()] is Map
          ? Map<String, dynamic>.from(widget.teeth[n.toString()] as Map)
          : <String, dynamic>{};
      final sts = widget.resolveStatuses(tData, widget.history, n);
      if (sts.isNotEmpty) {
        affected++;
        totalProcs += sts.length;
      }
    }
    final healthy = (all.length - affected).clamp(0, 32);

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF0E131A),
            Color(0xFF161E29),
            Color(0xFF0D1117),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.gold.withOpacity(0.55), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000).withOpacity(0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // ترويسة المخطط الفاخرة + زر التبديل + الإحصائيات الفورية
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.gold.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.gold.withOpacity(0.45)),
                      ),
                      child: const Icon(Icons.medical_services_rounded, color: AppColors.gold, size: 16),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'المخطط التشريحي للأسنان (1 ← 32)',
                            style: TextStyle(color: Color(0xFFF1F5F9), fontSize: 12.5, fontWeight: FontWeight.w900),
                          ),
                          Text(
                            'اضغط على أي سن لتسجيل الإجراء • قرّب بإصبعين في وضع القوس',
                            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 9.5, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.32),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.gold.withOpacity(0.25)),
                        ),
                        child: Row(
                          children: [
                            Expanded(child: _modeBtn('القوس الواقعي (32)', true)),
                            Expanded(child: _modeBtn('تقسيم مريح (8×4)', false)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    _miniStat('سليمة', '$healthy', const Color(0xFF34D399)),
                    const SizedBox(width: 6),
                    _miniStat('متداخلة', '$affected', const Color(0xFFF59E0B)),
                    const SizedBox(width: 6),
                    _miniStat('إجراءات', '$totalProcs', const Color(0xFF60A5FA)),
                    if (widget.multiSelect) ...[
                      const SizedBox(width: 6),
                      _miniStat('محددة', '${widget.selectedTeeth.length}', AppColors.gold),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // جسم المخطط التشريحي
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 12),
            child: _fullArchMode ? _buildFullRealisticArch() : _buildGridArch(),
          ),
        ],
      ),
    );
  }

  Widget _modeBtn(String label, bool isFull) {
    final active = _fullArchMode == isFull;
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: () => setState(() => _fullArchMode = isFull),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 6.5),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(colors: [Color(0xFF38BDF8), Color(0xFF0284C7)])
              : null,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w900,
            color: active ? const Color(0xFF0E131A) : const Color(0xFFCBD5E1),
          ),
        ),
      ),
    );
  }

  Widget _miniStat(String label, String val, Color col) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6),
        decoration: BoxDecoration(
          color: col.withOpacity(0.10),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: col.withOpacity(0.32)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 6, height: 6, decoration: BoxDecoration(color: col, shape: BoxShape.circle)),
            const SizedBox(width: 4),
            Text('$label: ', style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 9.5, fontWeight: FontWeight.w700)),
            Text(val, style: TextStyle(color: col, fontSize: 10.5, fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    );
  }

  Widget _buildFullRealisticArch() {
    // عرض ثابت داخلي عالي الدقة مع InteractiveViewer للتكبير والتحريك بسلاسة على الجوال واللابتوب
    const double canvasW = 700;
    const double toothW = 39;
    const double toothH = 66;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.38)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InteractiveViewer(
        minScale: 0.45,
        maxScale: 3.2,
        boundaryMargin: const EdgeInsets.all(24),
        constrained: true,
        child: FittedBox(
          fit: BoxFit.fitWidth,
          child: SizedBox(
            width: canvasW,
            height: 280,
            child: Stack(
              children: [
                // خلفية تجويف الفم واللثة ثلاثية الأبعاد
                Positioned.fill(
                  child: CustomPaint(painter: _GingivaArchPainter()),
                ),
                // شارات R / L التشريحية
                const Positioned(
                  right: 12,
                  top: 128,
                  child: _SideBadge('R • يمين'),
                ),
                const Positioned(
                  left: 12,
                  top: 128,
                  child: _SideBadge('L • يسار'),
                ),
                // الفك العلوي (1 ← 16) بمنحنى قوس طبيعي
                Positioned(
                  top: 18,
                  left: 16,
                  right: 16,
                  child: _curvedArchRow(widget.upperNums, true, toothW, toothH),
                ),
                // خط الإطباق الفاصل الذهبي الخفيف
                Positioned(
                  left: 40,
                  right: 40,
                  top: 139,
                  child: Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          AppColors.gold.withOpacity(0.55),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                // الفك السفلي (32 ← 17) بمنحنى قوس طبيعي معكوس
                Positioned(
                  bottom: 18,
                  left: 16,
                  right: 16,
                  child: _curvedArchRow(widget.lowerNums, false, toothW, toothH),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _curvedArchRow(List<int> nums, bool isUpper, double toothW, double toothH) {
    final items = <Widget>[];
    final count = nums.length;
    for (int i = 0; i < count; i++) {
      if (i == count ~/ 2) {
        items.add(
          Container(
            width: 1.8,
            height: toothH * 0.85,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: AppColors.gold.withOpacity(0.75),
              borderRadius: BorderRadius.circular(2),
              boxShadow: [BoxShadow(color: AppColors.gold.withOpacity(0.45), blurRadius: 5)],
            ),
          ),
        );
      }
      // إزاحة رأسية لطيفة تحاكي انحناء الابتسامة التشريحي (الأضراس أعمق قليلاً، القواطع في المقدمة)
      final norm = (i - (count - 1) / 2.0) / ((count - 1) / 2.0); // -1 .. +1
      final curveOffset = (norm * norm) * 14.0;
      final dy = isUpper ? -curveOffset : curveOffset;
      final angle = isUpper ? norm * 0.045 : -norm * 0.045;

      items.add(
        Transform.translate(
          offset: Offset(0, dy),
          child: Transform.rotate(
            angle: angle,
            child: _toothTile(nums[i], toothW, toothH),
          ),
        ),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: isUpper ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: items,
    );
  }

  Widget _buildGridArch() {
    Widget archSection(String titleRight, List<int> rightHalf, String titleLeft, List<int> leftHalf, bool isUpper) {
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF15202D), Color(0xFF0F1722)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.35)),
        ),
        child: LayoutBuilder(
          builder: (_, c) {
            final toothW = ((c.maxWidth - 22) / 8).clamp(32.0, 46.0);
            final toothH = toothW * 1.62;
            Widget rowOf(List<int> list) => Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: list.map((n) => _toothTile(n, toothW, toothH)).toList(),
                );
            return Column(
              children: [
                Text(titleRight, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Color(0xFFBAE6FD))),
                const SizedBox(height: 5),
                rowOf(rightHalf),
                const SizedBox(height: 10),
                Text(titleLeft, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Color(0xFFBAE6FD))),
                const SizedBox(height: 5),
                rowOf(leftHalf),
              ],
            );
          },
        ),
      );
    }

    return Column(
      children: [
        archSection(
          'يمين الفك العلوي (1 ← 8)',
          widget.upperNums.sublist(0, 8),
          'يسار الفك العلوي (9 ← 16)',
          widget.upperNums.sublist(8, 16),
          true,
        ),
        archSection(
          'يمين الفك السفلي (32 ← 25)',
          widget.lowerNums.sublist(0, 8),
          'يسار الفك السفلي (24 ← 17)',
          widget.lowerNums.sublist(8, 16),
          false,
        ),
      ],
    );
  }

  Widget _toothTile(int n, double w, double h) {
    final tData = widget.teeth[n.toString()] is Map
        ? Map<String, dynamic>.from(widget.teeth[n.toString()] as Map)
        : <String, dynamic>{};
    final sts = widget.resolveStatuses(tData, widget.history, n);
    final isSel = widget.selectedTeeth.contains(n);

    return GestureDetector(
      onTap: () => widget.onToothTap(n),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        margin: const EdgeInsets.symmetric(horizontal: 1),
        padding: EdgeInsets.all(isSel ? 1.5 : 0),
        decoration: isSel
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.gold, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gold.withOpacity(0.55),
                    blurRadius: 10,
                    spreadRadius: 0.5,
                  ),
                ],
              )
            : null,
        child: RealisticToothWidget(
          number: n,
          statuses: sts,
          allProcedures: widget.allProcedures,
          selected: isSel,
          width: w,
          height: h,
        ),
      ),
    );
  }
}

class _SideBadge extends StatelessWidget {
  final String text;
  const _SideBadge(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.45),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.gold.withOpacity(0.4)),
      ),
      child: Text(
        text,
        style: const TextStyle(color: AppColors.gold, fontSize: 9, fontWeight: FontWeight.w900),
      ),
    );
  }
}

/// رسّام اللثة التشريحية الواقعية (تدرجات وردية مرجانية ناعمة + عمق تجويف الفم + لمعان رطب)
class _GingivaArchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. خلفية تجويف الفم المخملية الداكنة
    final bgPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, 0),
        radius: 0.85,
        colors: [
          Color(0xFF2A1416),
          Color(0xFF180D0E),
          Color(0xFF110A0B),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // 2. شريط اللثة العلوية الواقعية (Upper Gingiva)
    final upperGum = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.27)
      ..quadraticBezierTo(w * 0.5, h * 0.43, 0, h * 0.27)
      ..close();

    final gumPaintUpper = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF6B2A30),
          Color(0xFFA94D54),
          Color(0xFFC86B70),
          Color(0xFF8C3B42),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.44));
    canvas.drawPath(upperGum, gumPaintUpper);

    // 3. شريط اللثة السفلية الواقعية (Lower Gingiva)
    final lowerGum = Path()
      ..moveTo(0, h)
      ..lineTo(w, h)
      ..lineTo(w, h * 0.73)
      ..quadraticBezierTo(w * 0.5, h * 0.57, 0, h * 0.73)
      ..close();

    final gumPaintLower = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          Color(0xFF6B2A30),
          Color(0xFFA94D54),
          Color(0xFFC86B70),
          Color(0xFF8C3B42),
        ],
      ).createShader(Rect.fromLTWH(0, h * 0.56, w, h * 0.44));
    canvas.drawPath(lowerGum, gumPaintLower);

    // 4. تفاصيل تموّج حواف اللثة (Scalloped Interdental Papillae)
    final sheenPaint = Paint()
      ..color = const Color(0xFFFFD8D6).withOpacity(0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    final upperScallop = Path();
    final lowerScallop = Path();
    const steps = 16;
    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = w * (0.03 + 0.94 * t);
      final arch = math.sin(t * math.pi);
      final uy = h * (0.24 + 0.14 * arch);
      final ly = h * (0.76 - 0.14 * arch);
      if (i == 0) {
        upperScallop.moveTo(x, uy);
        lowerScallop.moveTo(x, ly);
      } else {
        final px = w * (0.03 + 0.94 * ((i - 0.5) / steps));
        final parch = math.sin(((i - 0.5) / steps) * math.pi);
        upperScallop.quadraticBezierTo(px, h * (0.24 + 0.14 * parch) + 7, x, uy);
        lowerScallop.quadraticBezierTo(px, h * (0.76 - 0.14 * parch) - 7, x, ly);
      }
    }
    canvas.drawPath(upperScallop, sheenPaint);
    canvas.drawPath(lowerScallop, sheenPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
