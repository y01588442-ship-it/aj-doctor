import 'package:flutter/material.dart';
import '../models.dart';
import 'realistic_tooth.dart';

/// المخطط التشريحي الرباعي الحقيقي لتطبيق عَاج (1 ← 32)
/// مقسّم بخط طولي (منتصف الفك: يمين / يسار) وخط عرضي (خط الإطباق: علوي / سفلي)
/// مع تزامن كامل للأسنان المتقابلة وتمرير أفقي سلس للجوال وعرض كامل للابتوب.
class LuxuryDentalArch extends StatelessWidget {
  final List<int> upperNums;
  final List<int> lowerNums;
  final Map<String, dynamic> teeth;
  final List<dynamic> history;
  final List<ToothProcMeta> allProcedures;
  final Set<int> selectedTeeth;
  final bool multiSelect;
  final List<String> Function(Map<String, dynamic> teeth, List<dynamic> hist, int n) resolveStatuses;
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
  Widget build(BuildContext context) {
    int healthyCount = 0;
    int treatedCount = 0;
    int multiCount = 0;
    for (int n = 1; n <= 32; n++) {
      final sts = resolveStatuses(teeth, history, n);
      if (sts.isEmpty) {
        healthyCount++;
      } else {
        treatedCount++;
        if (sts.length > 1) multiCount++;
      }
    }

    final upperRight = upperNums.sublist(0, 8);
    final upperLeft = upperNums.sublist(8, 16);
    final lowerRight = lowerNums.sublist(0, 8);
    final lowerLeft = lowerNums.sublist(8, 16);

    const double toothW = 38;
    const double toothH = 68;
    const double toothGap = 3;
    const double midlineW = 2;
    const double halfPad = 8;
    const double halfWidth = (toothW * 8) + (toothGap * 7) + (halfPad * 2);
    const double totalChartWidth = (halfWidth * 2) + midlineW + 16;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF0E1622),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _statChip('سليمة', '$healthyCount', const Color(0xFF10B981))),
              const SizedBox(width: 6),
              Expanded(child: _statChip('متداخلة', '$multiCount', const Color(0xFFF59E0B))),
              const SizedBox(width: 6),
              Expanded(child: _statChip('إجراءات', '$treatedCount', const Color(0xFF38BDF8))),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF131D2B),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF2B3A4D)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'يمين المريض (Right)',
                  style: TextStyle(color: Color(0xFF7DD3FC), fontSize: 10.5, fontWeight: FontWeight.w900),
                ),
                Text(
                  'اسحب أفقياً ↔',
                  style: TextStyle(color: Color(0xFF64748B), fontSize: 9.5, fontWeight: FontWeight.w700),
                ),
                Text(
                  'يسار المريض (Left)',
                  style: TextStyle(color: Color(0xFF7DD3FC), fontSize: 10.5, fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF111A27),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF2B3A4D)),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final fitWidth = constraints.maxWidth >= totalChartWidth;
                final chart = Directionality(
                  textDirection: TextDirection.ltr,
                  child: SizedBox(
                    width: fitWidth ? constraints.maxWidth : totalChartWidth,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                      child: Column(
                        children: [
                          // === النصف العلوي (الفك العلوي: يمين | خط طولي | يسار) ===
                          Row(
                            children: [
                              Expanded(
                                child: _quadrantLabel('الربع العلوي الأيمن (1 ← 8)', Alignment.centerLeft),
                              ),
                              const SizedBox(width: midlineW),
                              Expanded(
                                child: _quadrantLabel('الربع العلوي الأيسر (9 ← 16)', Alignment.centerRight),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: _halfRow(upperRight, toothW, toothH, toothGap, halfPad)),
                                _verticalMidline(),
                                Expanded(child: _halfRow(upperLeft, toothW, toothH, toothGap, halfPad)),
                              ],
                            ),
                          ),
                          // === الخط العرضي (خط الإطباق بين الفكين) ===
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Expanded(child: _horizontalOcclusalLine()),
                                Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 6),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF38BDF8).withOpacity(0.16),
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.55)),
                                  ),
                                  child: const Text(
                                    'خط الإطباق',
                                    style: TextStyle(
                                      color: Color(0xFF7DD3FC),
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                Expanded(child: _horizontalOcclusalLine()),
                              ],
                            ),
                          ),
                          // === النصف السفلي (الفك السفلي: يمين | خط طولي | يسار) ===
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: _halfRow(lowerRight, toothW, toothH, toothGap, halfPad)),
                                _verticalMidline(),
                                Expanded(child: _halfRow(lowerLeft, toothW, toothH, toothGap, halfPad)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: _quadrantLabel('الربع السفلي الأيمن (32 ← 25)', Alignment.centerLeft),
                              ),
                              const SizedBox(width: midlineW),
                              Expanded(
                                child: _quadrantLabel('الربع السفلي الأيسر (24 ← 17)', Alignment.centerRight),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );

                if (fitWidth) return chart;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: chart,
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 5,
            children: [
              _legendDot('نخر', const Color(0xFF78350F)),
              _legendDot('حشوة', const Color(0xFF2563EB)),
              _legendDot('عصب', const Color(0xFFEA580C)),
              _legendDot('إعادة عصب', const Color(0xFFBE185D)),
              _legendDot('تاج/تلبيس', const Color(0xFFD6B164)),
              _legendDot('زراعة', const Color(0xFF059669)),
              _legendDot('تنظيف لثة', const Color(0xFF0284C7)),
              _legendDot('قلع', const Color(0xFF64748B)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withOpacity(0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 9.5, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _verticalMidline() {
    return Container(
      width: 2,
      decoration: BoxDecoration(
        color: const Color(0xFF38BDF8).withOpacity(0.85),
        borderRadius: BorderRadius.circular(2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF38BDF8).withOpacity(0.45),
            blurRadius: 4,
          ),
        ],
      ),
    );
  }

  Widget _horizontalOcclusalLine() {
    return Container(
      height: 2,
      decoration: BoxDecoration(
        color: const Color(0xFF38BDF8).withOpacity(0.8),
        borderRadius: BorderRadius.circular(2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF38BDF8).withOpacity(0.35),
            blurRadius: 4,
          ),
        ],
      ),
    );
  }

  Widget _quadrantLabel(String text, Alignment align) {
    return Align(
      alignment: align,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Text(
          text,
          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9.5, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  Widget _halfRow(List<int> nums, double toothW, double toothH, double gap, double pad) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: pad),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (int i = 0; i < nums.length; i++) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(
              child: GestureDetector(
                onTap: () => onToothTap(nums[i]),
                child: RealisticToothWidget(
                  number: nums[i],
                  statuses: resolveStatuses(teeth, history, nums[i]),
                  allProcedures: allProcedures,
                  selected: selectedTeeth.contains(nums[i]),
                  width: toothW,
                  height: toothH,
                ),
              ),
            ),
          ],
        ],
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
}
