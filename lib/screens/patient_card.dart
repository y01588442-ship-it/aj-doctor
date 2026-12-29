import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models.dart';
import '../rx_printer.dart';
import '../store.dart';
import '../widgets/realistic_tooth.dart';
import '../widgets/luxury_dental_arch.dart';

class PatientCardScreen extends StatefulWidget {
  final ClinicStore store;
  final String patientId;
  const PatientCardScreen({super.key, required this.store, required this.patientId});

  @override
  State<PatientCardScreen> createState() => _PatientCardScreenState();
}

class _PatientCardScreenState extends State<PatientCardScreen> {
  bool multiSelect = false;
  final Set<int> selectedTeeth = {};

  Map<String, dynamic>? get _patient {
    final i = widget.store.patients.indexWhere((e) => e['id'] == widget.patientId);
    return i == -1 ? null : widget.store.patients[i];
  }

  List<String> _toothStatuses(Map<String, dynamic> toothData, List<dynamic> hist, int tooth) {
    final list = <String>[];
    final fromHist = hist
        .where((e) => (e is Map) && (e['tooth']?.toString() == tooth.toString()))
        .map((e) => (e['status'] ?? '').toString())
        .where((s) => s.isNotEmpty && s != 'healthy')
        .toList();
    if (fromHist.isNotEmpty) return fromHist;
    final raw = toothData['statuses'];
    if (raw is List) {
      for (final x in raw) {
        final s = x.toString();
        if (s.isNotEmpty && s != 'healthy') list.add(s);
      }
    }
    if (list.isEmpty) {
      final st = (toothData['status'] ?? '').toString();
      if (st.isNotEmpty && st != 'healthy') list.add(st);
    }
    return list;
  }

  void _syncToothFromHistory(Map<String, dynamic> p, int tooth) {
    final teeth = Map<String, dynamic>.from((p['teeth'] ?? {}) as Map);
    final hist = List<dynamic>.from((p['history'] ?? []) as List);
    final items = hist
        .where((e) => (e is Map) && (e['tooth']?.toString() == tooth.toString()))
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    if (items.isEmpty) {
      teeth.remove(tooth.toString());
    } else {
      final statuses = items
          .map((e) => (e['status'] ?? 'healthy').toString())
          .where((s) => s.isNotEmpty)
          .toList();
      final latest = items.first;
      teeth[tooth.toString()] = {
        'status': (latest['status'] ?? 'healthy').toString(),
        'statuses': statuses,
        'note': (latest['note'] ?? '').toString(),
        'date': (latest['date'] ?? '').toString(),
      };
    }
    p['teeth'] = teeth;
  }

  num _sumSelectedPrices(Set<String> keys) {
    num total = 0;
    for (final k in keys) {
      total += (widget.store.procPrices[k] ?? 0);
    }
    return total;
  }

  void _openToothEditor(List<int> targetTeeth) {
    final p = _patient;
    if (p == null || targetTeeth.isEmpty) return;
    final sortedTeeth = [...targetTeeth]..sort();
    final isBatch = sortedTeeth.length > 1;
    final allProcs = widget.store.allProcedures;
    final teethMap = Map<String, dynamic>.from((p['teeth'] ?? {}) as Map);
    final histAll = List<dynamic>.from((p['history'] ?? []) as List);
    final existingEntries = isBatch
        ? <Map<String, dynamic>>[]
        : histAll
            .where((e) => (e is Map) && (e['tooth']?.toString() == sortedTeeth.first.toString()))
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();

    final selectedKeys = <String>{};
    final costCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    bool addIncome = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (!isBatch) ...[
                      Builder(
                        builder: (_) {
                          final baseStatuses = _toothStatuses(
                            Map<String, dynamic>.from((teethMap[sortedTeeth.first.toString()] ?? {}) as Map),
                            histAll,
                            sortedTeeth.first,
                          );
                          final previewStatuses = <String>[
                            ...baseStatuses,
                            ...selectedKeys.where((k) => k != 'healthy'),
                          ];
                          return Container(
                            width: 72,
                            height: 102,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppColors.ivory,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: RealisticToothWidget(
                              number: sortedTeeth.first,
                              statuses: previewStatuses,
                              allProcedures: allProcs,
                              width: 62,
                              height: 92,
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isBatch
                                ? 'تطبيق إجراءات على ${sortedTeeth.length} أسنان (${sortedTeeth.map((t) => '#$t').join('، ')})'
                                : 'السن #${sortedTeeth.first} — ${ToothAnatomy.of(sortedTeeth.first).label} ${ToothAnatomy.of(sortedTeeth.first).isUpper ? 'علوي' : 'سفلي'}',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.silverText),
                          ),
                          if (!isBatch)
                            Text(
                              'معاينة فورية • ${ToothAnatomy.of(sortedTeeth.first).rootCount} ${ToothAnatomy.of(sortedTeeth.first).rootCount == 1 ? 'جذر' : 'جذور'} — اختر إجراءً أو عدة إجراءات معاً',
                              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.muted),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (existingEntries.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const Text('الإجراءات المسجّلة سابقاً على هذا السن:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.muted)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: existingEntries.map((e) {
                      final sk = (e['status'] ?? '').toString();
                      final meta = allProcs.firstWhere((x) => x.key == sk, orElse: () => kBuiltInProcedures.first);
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: meta.bg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: meta.stroke, width: 1),
                        ),
                        child: Text(
                          '${widget.store.procLabel(sk)} • ${e['date'] ?? ''}',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: meta.stroke),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  isBatch
                      ? 'اختر الإجراء (أو الإجراءات) لتطبيقه على جميع الأسنان المحددة:'
                      : 'اختر إجراءً واحداً أو عدة إجراءات:',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.silverText),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: allProcs.map((proc) {
                    final active = selectedKeys.contains(proc.key);
                    return FilterChip(
                      label: Text(proc.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: active ? const Color(0xFF38BDF8) : AppColors.silverText)),
                      selected: active,
                      selectedColor: AppColors.obsidian,
                      checkmarkColor: const Color(0xFF38BDF8),
                      backgroundColor: AppColors.ivory,
                      side: BorderSide(color: active ? AppColors.obsidian : AppColors.border),
                      onSelected: (val) {
                        setM(() {
                          if (val) {
                            selectedKeys.add(proc.key);
                          } else {
                            selectedKeys.remove(proc.key);
                          }
                          final totalSum = _sumSelectedPrices(selectedKeys) * sortedTeeth.length;
                          costCtrl.text = totalSum > 0 ? totalSum.toString() : '';
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: costCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: isBatch
                        ? 'التكلفة الإجمالية للـ ${sortedTeeth.length} أسنان (ل.س جديدة)'
                        : selectedKeys.length > 1
                            ? 'التكلفة الإجمالية للـ ${selectedKeys.length} إجراءات (ل.س جديدة)'
                            : 'التكلفة (ل.س جديدة)',
                    filled: true,
                    fillColor: AppColors.ivory,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: InputDecoration(
                    labelText: 'ملاحظة علاجية',
                    filled: true,
                    fillColor: AppColors.ivory,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                CheckboxListTile(
                  value: addIncome,
                  onChanged: (v) => setM(() => addIncome = v ?? true),
                  title: const Text('تسجيل المبلغ كمدفوع / وارد فوراً', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  contentPadding: EdgeInsets.zero,
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.obsidian,
                    foregroundColor: const Color(0xFF38BDF8),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  onPressed: selectedKeys.isEmpty
                      ? null
                      : () async {
                          final totalCost = num.tryParse(costCtrl.text) ?? 0;
                          final date = DateTime.now().toIso8601String().substring(0, 10);
                          final note = noteCtrl.text.trim();
                          final keys = selectedKeys.toList();
                          final hist = List<dynamic>.from((p['history'] ?? []) as List);

                          final totalOps = sortedTeeth.length * keys.length;
                          final defaultPerToothSum = _sumSelectedPrices(selectedKeys);
                          final defaultGrandSum = defaultPerToothSum * sortedTeeth.length;
                          num assignedSum = 0;
                          int opIdx = 0;

                          for (final tooth in sortedTeeth) {
                            for (final k in keys) {
                              opIdx++;
                              num itemCost;
                              if (totalOps == 1) {
                                itemCost = totalCost;
                              } else if (opIdx == totalOps) {
                                itemCost = totalCost - assignedSum;
                              } else if (defaultGrandSum > 0) {
                                itemCost = ((totalCost * (widget.store.procPrices[k] ?? 0)) / defaultGrandSum).round();
                              } else {
                                itemCost = (totalCost / totalOps).round();
                              }
                              if (itemCost < 0) itemCost = 0;
                              assignedSum += itemCost;
                              hist.insert(0, {
                                'tooth': tooth,
                                'status': k,
                                'cost': itemCost,
                                'note': note,
                                'date': date,
                              });
                            }
                            final allForTooth = _toothStatuses(
                              Map<String, dynamic>.from((teethMap[tooth.toString()] ?? {}) as Map),
                              hist,
                              tooth,
                            );
                            teethMap[tooth.toString()] = {
                              'status': keys.last,
                              'statuses': allForTooth,
                              'note': note,
                              'date': date,
                            };
                          }

                          p['history'] = hist;
                          p['teeth'] = teethMap;
                          p['totalDue'] = ((p['totalDue'] ?? 0) as num) + totalCost;

                          if (totalCost > 0 && addIncome) {
                            p['paidAmount'] = ((p['paidAmount'] ?? 0) as num) + totalCost;
                            final label = keys.map((k) => widget.store.procLabel(k)).join(' + ');
                            final teethText = sortedTeeth.map((t) => '#$t').join('، ');
                            await widget.store.addTx('in', totalCost, '$label (أسنان: $teethText)', date, '${p['name']}');
                          }
                          await widget.store.savePatient(p);
                          if (mounted) {
                            setState(() {
                              selectedTeeth.clear();
                              multiSelect = false;
                            });
                            Navigator.pop(ctx);
                          }
                        },
                  child: Text(
                    selectedKeys.isEmpty
                        ? 'اختر إجراءً واحداً على الأقل'
                        : isBatch
                            ? 'حفظ على ${sortedTeeth.length} أسنان (${sortedTeeth.length * selectedKeys.length} عملية)'
                            : selectedKeys.length == 1
                                ? 'حفظ الإجراء'
                                : 'حفظ ${selectedKeys.length} إجراءات على السن #${sortedTeeth.first}',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openEditHistory(Map<String, dynamic> p, int idx) {
    final hist = List<dynamic>.from((p['history'] ?? []) as List);
    final h = Map<String, dynamic>.from(hist[idx] as Map);
    final allProcs = widget.store.allProcedures;
    String status = (h['status'] ?? 'healthy').toString();
    final costCtrl = TextEditingController(text: (h['cost'] ?? 0).toString());
    final noteCtrl = TextEditingController(text: (h['note'] ?? '').toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل الإجراء والتسعيرة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              value: allProcs.any((e) => e.key == status) ? status : allProcs.first.key,
              items: allProcs.map((e) => DropdownMenuItem(value: e.key, child: Text(e.label))).toList(),
              onChanged: (v) {
                if (v != null) status = v;
              },
            ),
            TextField(controller: costCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'التكلفة (ل.س جديدة)')),
            TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'ملاحظة')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              final oldCost = (h['cost'] ?? 0) as num;
              final newCost = num.tryParse(costCtrl.text) ?? 0;
              final toothNum = int.tryParse((h['tooth'] ?? '').toString()) ?? 0;
              h['status'] = status;
              h['cost'] = newCost;
              h['note'] = noteCtrl.text.trim();
              hist[idx] = h;
              p['history'] = hist;
              if (toothNum > 0) _syncToothFromHistory(p, toothNum);
              final newDue = ((p['totalDue'] ?? 0) as num) - oldCost + newCost;
              p['totalDue'] = newDue < 0 ? 0 : newDue;
              await widget.store.savePatient(p);
              if (mounted) Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  void _openPaymentDialog(Map<String, dynamic> p) {
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تسجيل دفعة — ${p['name']}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ (ل.س جديدة)')),
            TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'ملاحظة (اختياري)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              final amt = num.tryParse(amtCtrl.text) ?? 0;
              if (amt > 0) await widget.store.recordPayment(p['id'], amt, noteCtrl.text.trim());
              if (mounted) Navigator.pop(ctx);
            },
            child: const Text('حفظ الدفعة'),
          ),
        ],
      ),
    );
  }

  Widget _buildToothTap(int n, Map<String, dynamic> teeth, List<dynamic> hist, double toothW, double toothH) {
    final tData = teeth[n.toString()] is Map ? Map<String, dynamic>.from(teeth[n.toString()] as Map) : <String, dynamic>{};
    final sts = _toothStatuses(tData, hist, n);
    final isSel = selectedTeeth.contains(n);
    return InkWell(
      onTap: () {
        if (multiSelect) {
          setState(() {
            if (isSel) {
              selectedTeeth.remove(n);
            } else {
              selectedTeeth.add(n);
            }
          });
        } else {
          _openToothEditor([n]);
        }
      },
      borderRadius: BorderRadius.circular(10),
      child: RealisticToothWidget(
        number: n,
        statuses: sts,
        allProcedures: widget.store.allProcedures,
        selected: isSel,
        width: toothW,
        height: toothH,
      ),
    );
  }

  Widget _buildArch(List<int> nums, Map<String, dynamic> teeth, List<dynamic> hist) {
    final isUpper = nums.first <= 16;
    return LayoutBuilder(
      builder: (ctx, c) {
        final totalW = c.maxWidth;
        final fitAll = totalW >= 540;
        final perRow = fitAll ? 16 : 8;
        final toothW = ((totalW - (perRow - 1) * 2 - 12) / perRow).clamp(32.0, 44.0);
        final toothH = toothW * 1.62;

        Widget buildRow(List<int> rowNums, {bool showMidline = false}) {
          final items = <Widget>[];
          for (int i = 0; i < rowNums.length; i++) {
            if (showMidline && i == rowNums.length ~/ 2) {
              items.add(
                Container(
                  width: 1.5,
                  height: toothH * 0.72,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  color: AppColors.gold.withOpacity(0.55),
                ),
              );
            }
            items.add(_buildToothTap(rowNums[i], teeth, hist, toothW, toothH));
          }
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: items,
          );
        }

        if (fitAll) {
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF18202B),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border.withOpacity(0.7)),
            ),
            child: buildRow(nums, showMidline: true),
          );
        }

        // على شاشة الجوال: صفّان متناظران من 8 أسنان لكل فك لتكون الأشكال التشريحية واضحة وكبيرة
        final rightHalf = nums.sublist(0, 8);
        final leftHalf = nums.sublist(8, 16);
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF18202B),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border.withOpacity(0.7)),
          ),
          child: Column(
            children: [
              Text(
                isUpper ? 'يمين الفك العلوي (1 ← 8)' : 'يمين الفك السفلي (32 ← 25)',
                style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.muted),
              ),
              const SizedBox(height: 3),
              buildRow(rightHalf),
              const SizedBox(height: 8),
              Text(
                isUpper ? 'يسار الفك العلوي (9 ← 16)' : 'يسار الفك السفلي (24 ← 17)',
                style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.muted),
              ),
              const SizedBox(height: 3),
              buildRow(leftHalf),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLegend() {
    const items = [
      ('caries', 'نخر', Color(0xFFDC2626)),
      ('filling', 'حشوة', Color(0xFF2563EB)),
      ('rct', 'عصب', Color(0xFF7C3AED)),
      ('post_core', 'وتد', Color(0xFF6D28D9)),
      ('retreat', 'إعادة', Color(0xFFBE185D)),
      ('crown', 'تاج ذهبي', Color(0xFFB45309)),
      ('crown_porcelain', 'خزفي', Color(0xFFD97706)),
      ('crown_zircon', 'زيركون', Color(0xFF475569)),
      ('implant', 'زراعة', Color(0xFF059669)),
      ('extract', 'قلع/فارغ', Color(0xFF64748B)),
      ('scaling', 'تنظيف', Color(0xFF0284C7)),
      ('denture', 'تعويضات', Color(0xFF0369A1)),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(
        spacing: 6,
        runSpacing: 5,
        alignment: WrapAlignment.center,
        children: items.map((it) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
            decoration: BoxDecoration(
              color: AppColors.ivory,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: it.$1 == 'extract' ? Colors.transparent : it.$3,
                    shape: BoxShape.circle,
                    border: Border.all(color: it.$3, width: 1.4),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  it.$2,
                  style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.silverText),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (_, __) {
        final p = _patient;
        if (p == null) {
          return Scaffold(appBar: AppBar(title: const Text('بطاقة المريض')), body: const Center(child: Text('المريض غير موجود')));
        }
        final tot = (p['totalDue'] ?? 0) as num;
        final paid = (p['paidAmount'] ?? 0) as num;
        final rem = (tot - paid) > 0 ? (tot - paid) : 0;
        final teeth = Map<String, dynamic>.from((p['teeth'] ?? {}) as Map);
        final hist = List<dynamic>.from((p['history'] ?? []) as List);

        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppColors.obsidian,
            foregroundColor: const Color(0xFF38BDF8),
            title: Text(p['name'].toString(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
            actions: [
              IconButton(
                icon: const Icon(Icons.chat),
                onPressed: () => launchUrl(Uri.parse(waUrl(p['phone'].toString(), 'مرحباً ${p['name']}')), mode: LaunchMode.externalApplication),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Row(
                children: [
                  _kpi('المستحق', '${fmtNum(tot)} ل.س', AppColors.iceCyan),
                  const SizedBox(width: 8),
                  _kpi('المدفوع', '${fmtNum(paid)} ل.س', AppColors.emerald),
                  const SizedBox(width: 8),
                  _kpi('المتبقي', '${fmtNum(rem)} ل.س', rem > 0 ? AppColors.rose : AppColors.emerald),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.emerald, foregroundColor: Colors.white),
                      icon: const Icon(Icons.payments, size: 18),
                      label: const Text('تسجيل دفعة', style: TextStyle(fontWeight: FontWeight.w900)),
                      onPressed: () => _openPaymentDialog(p),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.goldSoft, foregroundColor: AppColors.goldText),
                      icon: const Icon(Icons.print, size: 18),
                      label: const Text('وصفة / طباعة PDF', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                      onPressed: () => RxPrinter.showPrescriptionDialog(context, store: widget.store, patient: p),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('المخطط السني (1 ← 32)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.silverText)),
                        FilterChip(
                          label: Text(
                            multiSelect ? 'إلغاء التحديد المتعدد' : 'تحديد عدة أسنان',
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: multiSelect ? const Color(0xFF38BDF8) : AppColors.silverText),
                          ),
                          selected: multiSelect,
                          selectedColor: AppColors.obsidian,
                          checkmarkColor: const Color(0xFF38BDF8),
                          backgroundColor: AppColors.obsidian,
                          side: BorderSide(color: multiSelect ? AppColors.iceCyan : AppColors.border),
                          visualDensity: VisualDensity.compact,
                          onSelected: (v) {
                            setState(() {
                              multiSelect = v;
                              if (!v) selectedTeeth.clear();
                            });
                          },
                        ),
                      ],
                    ),
                    if (multiSelect) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        alignment: WrapAlignment.center,
                        children: [
                          ActionChip(
                            label: const Text('الفك العلوي', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
                            visualDensity: VisualDensity.compact,
                            onPressed: () => setState(() => selectedTeeth.addAll(List.generate(16, (i) => i + 1))),
                          ),
                          ActionChip(
                            label: const Text('الفك السفلي', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
                            visualDensity: VisualDensity.compact,
                            onPressed: () => setState(() => selectedTeeth.addAll(List.generate(16, (i) => i + 17))),
                          ),
                          ActionChip(
                            label: const Text('مسح التحديد', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
                            visualDensity: VisualDensity.compact,
                            onPressed: () => setState(() => selectedTeeth.clear()),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 6),
                    LuxuryDentalArch(
                      upperNums: List.generate(16, (i) => i + 1),
                      lowerNums: List.generate(16, (i) => 32 - i),
                      teeth: teeth,
                      history: hist,
                      allProcedures: widget.store.allProcedures,
                      selectedTeeth: selectedTeeth,
                      multiSelect: multiSelect,
                      resolveStatuses: _toothStatuses,
                      onToothTap: (n) {
                        if (multiSelect) {
                          setState(() {
                            if (selectedTeeth.contains(n)) {
                              selectedTeeth.remove(n);
                            } else {
                              selectedTeeth.add(n);
                            }
                          });
                        } else {
                          _openToothEditor([n]);
                        }
                      },
                    ),
                    _buildLegend(),
                    if (multiSelect && selectedTeeth.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.obsidian,
                            foregroundColor: const Color(0xFF38BDF8),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                          icon: const Icon(Icons.playlist_add_check, size: 18),
                          label: Text(
                            'تطبيق إجراء على ${selectedTeeth.length} أسنان محددة',
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
                          ),
                          onPressed: () => _openToothEditor(selectedTeeth.toList()),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text('سجل الإجراءات العلاجية', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.silverText)),
              const SizedBox(height: 6),
              if (hist.isEmpty)
                const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('اضغط على أي سن أعلاه أو فعّل التحديد المتعدد لتسجيل إجراء.', textAlign: TextAlign.center))),
              ...List.generate(hist.length, (i) {
                final h = Map<String, dynamic>.from(hist[i] as Map);
                return Card(
                  color: AppColors.card,
                  child: ListTile(
                    title: Text('السن #${h['tooth']} — ${widget.store.procLabel((h['status'] ?? '').toString())}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                    subtitle: Text('${h['date'] ?? ''}${(h['note'] ?? '').toString().isNotEmpty ? ' • ${h['note']}' : ''}', style: const TextStyle(fontSize: 11)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${fmtNum((h['cost'] ?? 0) as num)} ل.س', style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.emerald, fontSize: 11)),
                        IconButton(icon: const Icon(Icons.edit, size: 18), onPressed: () => _openEditHistory(p, i)),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.rose),
                          onPressed: () async {
                            final oldCost = (h['cost'] ?? 0) as num;
                            final toothNum = int.tryParse((h['tooth'] ?? '').toString()) ?? 0;
                            hist.removeAt(i);
                            p['history'] = hist;
                            if (toothNum > 0) _syncToothFromHistory(p, toothNum);
                            final due = ((p['totalDue'] ?? 0) as num) - oldCost;
                            p['totalDue'] = due < 0 ? 0 : due;
                            await widget.store.savePatient(p);
                          },
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _kpi(String label, String val, Color color) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
          child: Column(
            children: [
              Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.muted)),
              const SizedBox(height: 3),
              Text(val, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: color)),
            ],
          ),
        ),
      );
}
