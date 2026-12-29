import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models.dart';
import 'realistic_tooth.dart';

/// مخطط الأسنان التشريحي ثلاثي الأبعاد التفاعلي (Matte Titanium & Ice-Cyan 3D Arch)
/// - وضع «مجسّم 3D تفاعلي»: فك علوي وسفلي ثلاثي الأبعاد قابل للإمالة والتدوير باللمس (Matrix4 Perspective)
///   مع تيجان أسنان منحوتة وإضاءة لمّاعة وهالات حالة متوهّجة.
/// - وضع «تقسيم مريح (8×4)»: شبكة مريحة لسرعة الضغط بيد واحدة على الجوال.
class LuxuryDentalArch extends StatefulWidget {
  final List<int> upperNums;
  final List<int> lowerNums;
  final Map<String, dynamic> teeth;
  final List<dynamic> history;
  final List<ToothProcMeta> allProcedures;
  final Set<int> selectedTeeth;
  final bool multiSelect;
  final List<String> Function(int n, Map<String, dynamic> teeth, List<dynamic> hist) resolveStatuses;
  final void Function(int n) onToothTap;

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
  bool _is3DMode = true;
  double _tiltX = 0.28; // زاوية ميلان 3D افتراضية فخمة
  double _tiltY = 0.0;
  double _zoom = 1.0;

  void _setViewPreset(String preset) {
    setState(() {
      if (preset == 'front') {
        _tiltX = 0.0;
        _tiltY = 0.0;
        _zoom = 1.0;
      } else if (preset == 'iso') {
        _tiltX = 0.34;
        _tiltY = -0.14;
        _zoom = 1.02;
      } else if (preset == 'top') {
        _tiltX = 0.52;
        _tiltY = 0.0;
        _zoom = 1.0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    int healthyCount = 0;
    int treatedCount = 0;
    int multiCount = 0;
    for (int n = 1; n <= 32; n++) {
      final sts = widget.resolveStatuses(n, widget.teeth, widget.history);
      if (sts.isEmpty) {
        healthyCount++;
      } else {
        treatedCount++;
        if (sts.length > 1) multiCount++;
      }
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0E1622),
            Color(0xFF141D2A),
            Color(0xFF0B111A),
          ],
        ),
        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.42), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0284C7).withOpacity(0.18),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ترويسة المخطط ثلاثي الأبعاد
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF38BDF8).withOpacity(0.14),
                  Colors.transparent,
                ],
              ),
              border: Border(bottom: BorderSide(color: const Color(0xFF2B3A4D).withOpacity(0.9))),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF38BDF8).withOpacity(0.16),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.5)),
                      ),
                      child: const Icon(Icons.view_in_ar_rounded, color: Color(0xFF38BDF8), size: 20),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'المخطط السني ثلاثي الأبعاد (3D)',
                            style: TextStyle(color: Color(0xFFE2E8F0), fontSize: 13.5, fontWeight: FontWeight.w900),
                          ),
                          SizedBox(height: 1),
                          Text(
                            'اسحب بإصبعك لتدوير الفك 3D • اضغط على أي سن لتعديله',
                            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10.2, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // مفتاح التبديل بين مجسّم 3D وتقسيم مريح
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A1018),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF2B3A4D)),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: _modeBtn('مجسّم 3D تفاعلي', true)),
                      Expanded(child: _modeBtn('تقسيم مريح (8×4)', false)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // شريط الإحصائيات السريعة
                Row(
                  children: [
                    Expanded(child: _statChip('سليمة', '$healthyCount', const Color(0xFF10B981))),
                    const SizedBox(width: 6),
                    Expanded(child: _statChip('متداخلة', '$multiCount', const Color(0xFFF59E0B))),
                    const SizedBox(width: 6),
                    Expanded(child: _statChip('إجراءات', '$treatedCount', const Color(0xFF38BDF8))),
                  ],
                ),
              ],
            ),
          ),

          // جسم المخطط
          Padding(
            padding: const EdgeInsets.all(10),
            child: _is3DMode ? _buildInteractive3DArch() : _buildGridArch(),
          ),
        ],
      ),
    );
  }

  Widget _modeBtn(String label, bool is3D) {
    final active = _is3DMode == is3D;
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: () => setState(() => _is3DMode = is3D),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(colors: [Color(0xFF0EA5E9), Color(0xFF38BDF8)])
              : null,
          borderRadius: BorderRadius.circular(9),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.2,
            fontWeight: FontWeight.w900,
            color: active ? const Color(0xFF071019) : const Color(0xFFCBD5E1),
          ),
        ),
      ),
    );
  }

  Widget _statChip(String label, String val, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withOpacity(0.38)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(
            '$label: $val',
            style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  // ==================== 1) مجسّم 3D تفاعلي بزاوية منظور حقيقية ====================
  Widget _buildInteractive3DArch() {
    return Column(
      children: [
        // أزرار زوايا الكاميرا السريعة (3D Presets)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _presetChip('مائل 3D', Icons.threed_rotation_rounded, () => _setViewPreset('iso')),
            _presetChip('أمامي', Icons.crop_landscape_rounded, () => _setViewPreset('front')),
            _presetChip('علوي', Icons.visibility_rounded, () => _setViewPreset('top')),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _zoomIcon(Icons.remove, () => setState(() => _zoom = (_zoom - 0.12).clamp(0.85, 1.55))),
                const SizedBox(width: 4),
                _zoomIcon(Icons.add, () => setState(() => _zoom = (_zoom + 0.12).clamp(0.85, 1.55))),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),

        // مسرح العرض ثلاثي الأبعاد القابل للتدوير باللمس
        GestureDetector(
          onPanUpdate: (d) {
            setState(() {
              _tiltY = (_tiltY + d.delta.dx * 0.0065).clamp(-0.65, 0.65);
              _tiltX = (_tiltX - d.delta.dy * 0.0055).clamp(-0.35, 0.72);
            });
          },
          child: Container(
            height: 350,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.45), width: 1.2),
              gradient: const RadialGradient(
                center: Alignment(0, -0.05),
                radius: 0.95,
                colors: [
                  Color(0xFF172638),
                  Color(0xFF0D1522),
                  Color(0xFF080D15),
                ],
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                // شبكة عمق هولوغرافية خفيفة في الخلفية
                Positioned.fill(
                  child: CustomPaint(painter: _HoloStagePainter()),
                ),

                // شارات الاتجاه R / L الواضحة
                const Positioned(
                  right: 10,
                  top: 10,
                  child: _SideBadge('R • يمين'),
                ),
                const Positioned(
                  left: 10,
                  top: 10,
                  child: _SideBadge('L • يسار'),
                ),

                // تلميح زاوية الميلان
                Positioned(
                  bottom: 8,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF08111B).withOpacity(0.75),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.35)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.touch_app_rounded, size: 12, color: Color(0xFF38BDF8)),
                          SizedBox(width: 4),
                          Text(
                            'اسحب للتدوير ثلاثي الأبعاد • المس أي سن',
                            style: TextStyle(fontSize: 9.8, color: Color(0xFFBAE6FD), fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // المجسّم ثلاثي الأبعاد (Matrix4 Perspective Transform)
                Center(
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.00145)
                      ..scale(_zoom)
                      ..rotateX(_tiltX)
                      ..rotateY(_tiltY),
                    child: SizedBox(
                      width: 332,
                      height: 300,
                      child: Stack(
                        children: [
                          // اللثة المنحوتة والظلال الثلاثية الأبعاد
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _Sculpted3DGumPainter(),
                            ),
                          ),
                          // الأسنان العلوية (1 ← 16) على منحنى حدوة حصان 3D
                          ..._buildHorseshoeTeeth(widget.upperNums, true, 332, 300),
                          // الأسنان السفلية (32 ← 17) على منحنى حدوة حصان 3D
                          ..._buildHorseshoeTeeth(widget.lowerNums, false, 332, 300),
                          // خط المنتصف الجليدي المتوهّج
                          Center(
                            child: Container(
                              width: 1.5,
                              height: 110,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    const Color(0xFF38BDF8).withOpacity(0.55),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _presetChip(String label, IconData icon, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF152233),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: const Color(0xFF38BDF8)),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 10.2, fontWeight: FontWeight.w800, color: Color(0xFFE2E8F0))),
          ],
        ),
      ),
    );
  }

  Widget _zoomIcon(IconData icon, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(4.5),
        decoration: BoxDecoration(
          color: const Color(0xFF152233),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF2B3A4D)),
        ),
        child: Icon(icon, size: 15, color: const Color(0xFF38BDF8)),
      ),
    );
  }

  /// تموضع كل سن على منحنى حدوة حصان تشريحي حقيقي مع تدوير وإضاءة 3D
  List<Widget> _buildHorseshoeTeeth(List<int> nums, bool isUpper, double w, double h) {
    final widgets = <Widget>[];
    final cx = w / 2.0;
    final cy = isUpper ? h * 0.44 : h * 0.56;
    const rx = 142.0; // نصف القطر الأفقي للقوس
    const ry = 104.0; // نصف القطر العمودي للقوس
    final count = nums.length;

    for (int i = 0; i < count; i++) {
      final n = nums[i];
      // زاوية منتظمة على القوس (الأضراس بالخلف، القواطع بالأمام)
      final t = i / (count - 1); // 0 .. 1
      final angle = isUpper
          ? math.pi * (0.95 - t * 0.90) // من اليسار للأعلى لليمين
          : math.pi * (1.05 + t * 0.90); // من اليسار للأسفل لليمين

      final x = cx + math.cos(angle) * rx;
      final y = cy - math.sin(angle) * ry;

      // مقاس تشريحي: الأضراس أعرض، القواطع أنحف، والأمامية أقرب (تأثير عمق 3D)
      final depthBoost = 0.88 + 0.24 * math.sin(t * math.pi);
      final isMolar = (n >= 1 && n <= 3) || (n >= 14 && n <= 19) || (n >= 30 && n <= 32);
      final isPremolar = (n == 4 || n == 5 || n == 12 || n == 13 || n == 20 || n == 21 || n == 28 || n == 29);
      final baseW = isMolar ? 23.5 : (isPremolar ? 20.0 : 18.0);
      final baseH = isMolar ? 26.0 : (isPremolar ? 24.0 : 23.0);
      final tw = baseW * depthBoost;
      final th = baseH * depthBoost;

      final sts = widget.resolveStatuses(n, widget.teeth, widget.history);
      final selected = widget.selectedTeeth.contains(n);
      final isExtracted = sts.contains('extract');

      Color glowColor = const Color(0xFF38BDF8);
      Color bodyTop = const Color(0xFFF8FAFC);
      Color bodyBot = const Color(0xFF94A3B8);
      if (sts.isNotEmpty) {
        final meta = _procMeta(sts.last);
        glowColor = meta.stroke;
        if (!isExtracted) {
          bodyTop = Color.lerp(const Color(0xFFFFFFFF), meta.stroke, 0.28)!;
          bodyBot = Color.lerp(const Color(0xFF64748B), meta.stroke, 0.65)!;
        }
      }
      if (selected) glowColor = const Color(0xFF38BDF8);

      // زاوية ميلان التاج باتجاه مركز الفك
      final rot = isUpper ? (0.5 - t) * 1.15 : (t - 0.5) * 1.15;

      widgets.add(
        Positioned(
          left: x - tw / 2,
          top: y - th / 2,
          child: GestureDetector(
            onTap: () => widget.onToothTap(n),
            child: Transform.rotate(
              angle: rot,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: tw,
                height: th,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(isMolar ? 8 : 10),
                  gradient: isExtracted
                      ? LinearGradient(
                          colors: [
                            const Color(0xFF1E293B).withOpacity(0.55),
                            const Color(0xFF0F172A).withOpacity(0.75),
                          ],
                        )
                      : LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            bodyTop,
                            Colors.white.withOpacity(0.92),
                            bodyBot,
                          ],
                          stops: const [0.0, 0.35, 1.0],
                        ),
                  border: Border.all(
                    color: selected
                        ? const Color(0xFF7DD3FC)
                        : (sts.isNotEmpty ? glowColor : const Color(0xFF38BDF8).withOpacity(0.45)),
                    width: selected ? 2.2 : (sts.isNotEmpty ? 1.7 : 0.9),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (selected || sts.isNotEmpty ? glowColor : const Color(0xFF0284C7))
                          .withOpacity(selected ? 0.85 : (sts.isNotEmpty ? 0.58 : 0.25)),
                      blurRadius: selected ? 12 : (sts.isNotEmpty ? 8 : 5),
                      offset: const Offset(0, 3),
                    ),
                    BoxShadow(
                      color: Colors.black.withOpacity(0.55),
                      blurRadius: 4,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // لمعة المينا ثلاثية الأبعاد (Specular Highlight)
                    if (!isExtracted)
                      Positioned(
                        top: 2,
                        left: 3,
                        right: 3,
                        height: th * 0.34,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withOpacity(0.85),
                                Colors.white.withOpacity(0.05),
                              ],
                            ),
                          ),
                        ),
                      ),
                    // رقم السن
                    Text(
                      '$n',
                      style: TextStyle(
                        fontSize: tw < 19 ? 8.0 : 9.0,
                        fontWeight: FontWeight.w900,
                        color: isExtracted ? const Color(0xFF64748B) : const Color(0xFF0F172A),
                        decoration: isExtracted ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    // مؤشر تعدد الإجراءات
                    if (sts.length > 1)
                      Positioned(
                        top: 1,
                        right: 1,
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF59E0B),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 0.7),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return widgets;
  }

  ToothProcMeta _procMeta(String key) {
    for (final p in widget.allProcedures) {
      if (p.key == key) return p;
    }
    return kBuiltInProcedures.first;
  }

  // ==================== 2) وضع التقسيم المريح (8×4) ====================
  Widget _buildGridArch() {
    Widget archSection(String titleRight, List<int> rightHalf, String titleLeft, List<int> leftHalf, bool isUpper) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF101925),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF2B3A4D)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(titleRight, style: const TextStyle(color: Color(0xFF7DD3FC), fontSize: 10.5, fontWeight: FontWeight.w900)),
                Text(titleLeft, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 8),
            _toothWrapRow(rightHalf, isUpper),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Divider(color: const Color(0xFF38BDF8).withOpacity(0.22), height: 1),
            ),
            _toothWrapRow(leftHalf, isUpper),
          ],
        ),
      );
    }

    return Column(
      children: [
        archSection(
          'الفك العلوي • يمين (1 ← 8)',
          widget.upperNums.sublist(0, 8),
          'يسار (9 ← 16)',
          widget.upperNums.sublist(8, 16),
          true,
        ),
        archSection(
          'الفك السفلي • يمين (32 ← 25)',
          widget.lowerNums.sublist(0, 8),
          'يسار (24 ← 17)',
          widget.lowerNums.sublist(8, 16),
          false,
        ),
      ],
    );
  }

  Widget _toothWrapRow(List<int> nums, bool isUpper) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: nums.map((n) {
        final sts = widget.resolveStatuses(n, widget.teeth, widget.history);
        final selected = widget.selectedTeeth.contains(n);
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.5),
            child: GestureDetector(
              onTap: () => widget.onToothTap(n),
              child: RealisticToothWidget(
                number: n,
                statuses: sts,
                allProcedures: widget.allProcedures,
                selected: selected,
                width: 36,
                height: 58,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _SideBadge extends StatelessWidget {
  final String text;
  const _SideBadge(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1420).withOpacity(0.85),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.45)),
      ),
      child: Text(text, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: Color(0xFF7DD3FC))),
    );
  }
}

/// خلفية المسرح الهولوغرافي ثلاثي الأبعاد (حلقات عمق وتوهّج جليدي)
class _HoloStagePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = const Color(0xFF38BDF8).withOpacity(0.11);

    for (final r in [75.0, 120.0, 165.0]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy), width: r * 2.1, height: r * 1.45), ringPaint);
    }

    // محاور خفيفة جداً تعطي إحساس العمق الهندسي
    final axisPaint = Paint()
      ..color = const Color(0xFF38BDF8).withOpacity(0.08)
      ..strokeWidth = 0.8;
    canvas.drawLine(Offset(0, cy), Offset(size.width, cy), axisPaint);
    canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), axisPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// رسّام الفك واللثة المنحوتة بتدرج ثلاثي الأبعاد وهالة جليدية
class _Sculpted3DGumPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cyUpper = size.height * 0.44;
    final cyLower = size.height * 0.56;
    const rx = 142.0;
    const ry = 104.0;

    // 1. قوس اللثة العلوي (Maxilla 3D Arc)
    final upperArcRect = Rect.fromCenter(center: Offset(cx, cyUpper), width: rx * 2, height: ry * 2);
    final upperShadow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 36
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF000000).withOpacity(0.45);
    canvas.drawArc(upperArcRect.shift(const Offset(0, 8)), math.pi * 1.05, math.pi * 0.90, false, upperShadow);

    final upperGum = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 30
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF28425E), Color(0xFF1B2B40), Color(0xFF472534)],
      ).createShader(upperArcRect);
    canvas.drawArc(upperArcRect, math.pi * 1.05, math.pi * 0.90, false, upperGum);

    final upperRim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFF38BDF8).withOpacity(0.55);
    canvas.drawArc(upperArcRect, math.pi * 1.05, math.pi * 0.90, false, upperRim);

    // 2. قوس اللثة السفلي (Mandible 3D Arc)
    final lowerArcRect = Rect.fromCenter(center: Offset(cx, cyLower), width: rx * 2, height: ry * 2);
    final lowerShadow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 36
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF000000).withOpacity(0.45);
    canvas.drawArc(lowerArcRect.shift(const Offset(0, 8)), math.pi * 0.05, math.pi * 0.90, false, lowerShadow);

    final lowerGum = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 30
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [Color(0xFF28425E), Color(0xFF1B2B40), Color(0xFF472534)],
      ).createShader(lowerArcRect);
    canvas.drawArc(lowerArcRect, math.pi * 0.05, math.pi * 0.90, false, lowerGum);

    final lowerRim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFF38BDF8).withOpacity(0.55);
    canvas.drawArc(lowerArcRect, math.pi * 0.05, math.pi * 0.90, false, lowerRim);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
