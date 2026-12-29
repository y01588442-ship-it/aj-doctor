import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models.dart';
import '../store.dart';

/// مركز خدمات العيادة المتقدم داخل تطبيق عَاج (بدون رسوم بيانية):
/// 1) العيادة المشتركة (إنشاء / كود دعوة / انضمام / صلاحيات / مغادرة)
/// 2) المخزون والمواد السنية (الكمية، حد التنبيه، تاريخ الصلاحية، تنبيهات النقص)
/// 3) ألبوم الأشعة وصور قبل/بعد (باستخدام image_picker عبر المنصات)
class ClinicHubScreen extends StatefulWidget {
  final ClinicStore store;
  final int initialTab;
  const ClinicHubScreen({super.key, required this.store, this.initialTab = 0});

  @override
  State<ClinicHubScreen> createState() => _ClinicHubScreenState();
}

class _ClinicHubScreenState extends State<ClinicHubScreen> {
  final _rng = Random();
  final _picker = ImagePicker();
  bool _loading = true;

  // 1) العيادة المشتركة
  String? _clinicCode;
  String _clinicName = '';
  String _myRole = 'مالك العيادة';
  List<Map<String, dynamic>> _members = [];

  // 3) المخزون
  List<Map<String, dynamic>> _inventory = [];

  // 4) الأشعة وصور قبل/بعد
  List<Map<String, dynamic>> _gallery = [];

  String get _docKey => (widget.store.currentDoc?['phone'] ?? 'default').toString();

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sharedRaw = prefs.getString('aaj_shared_clinic_$_docKey');
      if (sharedRaw != null && sharedRaw.isNotEmpty) {
        final m = Map<String, dynamic>.from(jsonDecode(sharedRaw) as Map);
        _clinicCode = m['code']?.toString();
        _clinicName = (m['name'] ?? '').toString();
        _myRole = (m['role'] ?? 'مالك العيادة').toString();
        _members = ((m['members'] as List?) ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
      final invRaw = prefs.getString('aaj_inventory_$_docKey');
      if (invRaw != null && invRaw.isNotEmpty) {
        _inventory = (jsonDecode(invRaw) as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
      final galRaw = prefs.getString('aaj_gallery_$_docKey');
      if (galRaw != null && galRaw.isNotEmpty) {
        _gallery = (jsonDecode(galRaw) as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveShared() async {
    final prefs = await SharedPreferences.getInstance();
    if (_clinicCode == null) {
      await prefs.remove('aaj_shared_clinic_$_docKey');
    } else {
      await prefs.setString(
        'aaj_shared_clinic_$_docKey',
        jsonEncode({
          'code': _clinicCode,
          'name': _clinicName,
          'role': _myRole,
          'members': _members,
        }),
      );
    }
  }

  Future<void> _saveInventory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('aaj_inventory_$_docKey', jsonEncode(_inventory));
  }

  Future<void> _saveGallery() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('aaj_gallery_$_docKey', jsonEncode(_gallery));
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTab.clamp(0, 2),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: AppColors.titaniumBg,
          appBar: AppBar(
            backgroundColor: AppColors.obsidian,
            foregroundColor: AppColors.iceCyan,
            title: const Text('مركز خدمات العيادة', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
            bottom: const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: AppColors.iceCyan,
              labelColor: AppColors.iceCyan,
              unselectedLabelColor: AppColors.muted,
              labelStyle: TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
              tabs: [
                Tab(text: 'العيادة المشتركة'),
                Tab(text: 'المخزون'),
                Tab(text: 'الأشعة والصور'),
              ],
            ),
          ),
          body: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.iceCyan))
              : TabBarView(
                  children: [
                    _buildSharedClinicTab(),
                    _buildInventoryTab(),
                    _buildGalleryTab(),
                  ],
                ),
        ),
      ),
    );
  }

  // ==================== 1) العيادة المشتركة ====================
  Widget _buildSharedClinicTab() {
    final myName = (widget.store.currentDoc?['name'] ?? 'طبيب').toString();
    if (_clinicCode == null) {
      return ListView(
        padding: const EdgeInsets.all(14),
        children: [
          _glassCard(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.groups_rounded, color: AppColors.iceCyan, size: 42),
                const SizedBox(height: 10),
                const Text('العيادة المشتركة', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.silverText)),
                const SizedBox(height: 6),
                const Text(
                  'أنشئ عيادة مشتركة مع كود دعوة خاص (CLN-XXXX) أو انضم لعيادة زميلك مع تحديد الصلاحية.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.5),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  icon: const Icon(Icons.add_business_rounded),
                  label: const Text('إنشاء عيادة مشتركة جديدة', style: TextStyle(fontWeight: FontWeight.w900)),
                  onPressed: () {
                    final code = 'CLN-${1000 + _rng.nextInt(9000)}';
                    setState(() {
                      _clinicCode = code;
                      _clinicName = (widget.store.currentDoc?['clinic'] ?? 'عيادة عَاج').toString();
                      _myRole = 'مالك العيادة';
                      _members = [
                        {'name': myName, 'role': 'مالك العيادة', 'phone': _docKey},
                      ];
                    });
                    _saveShared();
                  },
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.iceCyan), foregroundColor: AppColors.iceCyan),
                  icon: const Icon(Icons.key_rounded),
                  label: const Text('الانضمام بكود عيادة', style: TextStyle(fontWeight: FontWeight.w900)),
                  onPressed: _joinClinicDialog,
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _glassCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified_rounded, color: AppColors.emerald),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_clinicName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.silverText))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.goldSoft, borderRadius: BorderRadius.circular(99), border: Border.all(color: AppColors.iceCyan)),
                    child: Text(_myRole, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: AppColors.iceCyan)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(color: AppColors.titaniumBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.titaniumBorder)),
                child: Row(
                  children: [
                    const Text('كود الدعوة: ', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700, fontSize: 12.5)),
                    Expanded(child: Text(_clinicCode!, style: const TextStyle(color: AppColors.iceCyan, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1.5))),
                    IconButton(
                      tooltip: 'نسخ الكود',
                      icon: const Icon(Icons.copy_rounded, color: AppColors.iceCyan, size: 19),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _clinicCode!));
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ كود العيادة بنجاح')));
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.iceCyan), foregroundColor: AppColors.iceCyan),
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: const Text('إضافة عضو / طبيب شريك / سكرتيرة', style: TextStyle(fontWeight: FontWeight.w900)),
                onPressed: _addMemberDialog,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text('أعضاء العيادة (${_members.length})', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: AppColors.goldText)),
        const SizedBox(height: 8),
        ..._members.asMap().entries.map((entry) {
          final i = entry.key;
          final m = entry.value;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.titaniumCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.titaniumBorder)),
            child: Row(
              children: [
                const CircleAvatar(backgroundColor: AppColors.goldSoft, child: Icon(Icons.person_rounded, color: AppColors.iceCyan, size: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text((m['name'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.silverText, fontSize: 13)),
                      Text('${m['role'] ?? ''}${(m['phone'] ?? '').toString().isNotEmpty ? " • ${m['phone']}" : ""}', style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                    ],
                  ),
                ),
                if (i > 0)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppColors.rose, size: 19),
                    onPressed: () {
                      setState(() => _members.removeAt(i));
                      _saveShared();
                    },
                  ),
              ],
            ),
          );
        }),
        const SizedBox(height: 10),
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: AppColors.rose),
          icon: const Icon(Icons.exit_to_app_rounded),
          label: const Text('مغادرة العيادة المشتركة', style: TextStyle(fontWeight: FontWeight.w900)),
          onPressed: () {
            setState(() {
              _clinicCode = null;
              _members.clear();
            });
            _saveShared();
          },
        ),
      ],
    );
  }

  void _joinClinicDialog() {
    final codeCtrl = TextEditingController();
    String role = 'طبيب شريك';
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: AppColors.titaniumCard,
          title: const Text('الانضمام لعيادة مشتركة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: codeCtrl, decoration: const InputDecoration(labelText: 'كود العيادة (مثال: CLN-4821)')),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: role,
                decoration: const InputDecoration(labelText: 'صلاحيتك في العيادة'),
                items: const [
                  DropdownMenuItem(value: 'طبيب شريك', child: Text('طبيب شريك')),
                  DropdownMenuItem(value: 'سكرتيرة ومواعيد', child: Text('سكرتيرة ومواعيد')),
                ],
                onChanged: (v) => setD(() => role = v ?? role),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                final code = codeCtrl.text.trim().toUpperCase();
                if (code.length < 4) return;
                final myName = (widget.store.currentDoc?['name'] ?? 'طبيب').toString();
                setState(() {
                  _clinicCode = code;
                  _clinicName = 'عيادة مشتركة ($code)';
                  _myRole = role;
                  _members = [
                    {'name': myName, 'role': role, 'phone': _docKey},
                  ];
                });
                _saveShared();
                Navigator.pop(ctx);
              },
              child: const Text('انضمام'),
            ),
          ],
        ),
      ),
    );
  }

  void _addMemberDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String role = 'طبيب شريك';
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: AppColors.titaniumCard,
          title: const Text('إضافة عضو للعيادة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'الاسم الكامل')),
              const SizedBox(height: 8),
              TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم الهاتف (اختياري)')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: role,
                decoration: const InputDecoration(labelText: 'الصلاحية'),
                items: const [
                  DropdownMenuItem(value: 'طبيب شريك', child: Text('طبيب شريك')),
                  DropdownMenuItem(value: 'سكرتيرة ومواعيد', child: Text('سكرتيرة ومواعيد')),
                  DropdownMenuItem(value: 'مالك العيادة', child: Text('مالك العيادة')),
                ],
                onChanged: (v) => setD(() => role = v ?? role),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                setState(() {
                  _members.add({'name': nameCtrl.text.trim(), 'phone': phoneCtrl.text.trim(), 'role': role});
                });
                _saveShared();
                Navigator.pop(ctx);
              },
              child: const Text('إضافة'),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== 2) المخزون والمواد السنية ====================
  Widget _buildInventoryTab() {
    final lowCount = _inventory.where((m) => ((m['qty'] ?? 0) as num) <= ((m['min'] ?? 2) as num)).length;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _glassCard(
          Row(
            children: [
              Expanded(child: _kpiBox('الأصناف', '${_inventory.length}', AppColors.iceCyan)),
              const SizedBox(width: 8),
              Expanded(child: _kpiBox('تنبيه نقص', '$lowCount', lowCount > 0 ? AppColors.rose : AppColors.emerald)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          icon: const Icon(Icons.add_box_rounded),
          label: const Text('إضافة مادة للمخزون', style: TextStyle(fontWeight: FontWeight.w900)),
          onPressed: _addInventoryDialog,
        ),
        const SizedBox(height: 12),
        if (_inventory.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('لا توجد مواد مضافة للمخزون بعد.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
          )
        else
          ..._inventory.asMap().entries.map((entry) {
            final i = entry.key;
            final m = entry.value;
            final qty = ((m['qty'] ?? 0) as num).toInt();
            final min = ((m['min'] ?? 2) as num).toInt();
            final isLow = qty <= min;
            return Container(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.titaniumCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isLow ? AppColors.rose : AppColors.titaniumBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text((m['name'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.silverText, fontSize: 13.5))),
                            if (isLow)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(color: AppColors.rose.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(8)),
                                child: const Text('نقص كمية', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: AppColors.rose)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('الوحدة: ${m['unit'] ?? 'عبوة'} • الصلاحية: ${m['expiry'] ?? 'غير محدد'}', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline, color: AppColors.rose, size: 22),
                    onPressed: () {
                      setState(() => _inventory[i]['qty'] = (qty - 1).clamp(0, 9999));
                      _saveInventory();
                    },
                  ),
                  Text('$qty', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: isLow ? AppColors.rose : AppColors.iceCyan)),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline, color: AppColors.emerald, size: 22),
                    onPressed: () {
                      setState(() => _inventory[i]['qty'] = qty + 1);
                      _saveInventory();
                    },
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  void _addInventoryDialog() {
    final nameCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '5');
    final minCtrl = TextEditingController(text: '2');
    final unitCtrl = TextEditingController(text: 'عبوة');
    final expCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.titaniumCard,
        title: const Text('إضافة مادة سنية', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم المادة (مثل: كومبوزيت A2)')),
              const SizedBox(height: 8),
              TextField(controller: qtyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الكمية الحالية')),
              const SizedBox(height: 8),
              TextField(controller: minCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'حد التنبيه عند النقص')),
              const SizedBox(height: 8),
              TextField(controller: unitCtrl, decoration: const InputDecoration(labelText: 'الوحدة (عبوة / علبة / إبرة)')),
              const SizedBox(height: 8),
              TextField(controller: expCtrl, decoration: const InputDecoration(labelText: 'تاريخ الصلاحية (اختياري)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              setState(() {
                _inventory.insert(0, {
                  'name': nameCtrl.text.trim(),
                  'qty': int.tryParse(qtyCtrl.text.trim()) ?? 0,
                  'min': int.tryParse(minCtrl.text.trim()) ?? 2,
                  'unit': unitCtrl.text.trim().isEmpty ? 'عبوة' : unitCtrl.text.trim(),
                  'expiry': expCtrl.text.trim().isEmpty ? 'غير محدد' : expCtrl.text.trim(),
                });
              });
              _saveInventory();
              Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  // ==================== 3) ألبوم الأشعة وصور قبل/بعد ====================
  Widget _buildGalleryTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _glassCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('ألبوم الأشعة وصور قبل / بعد', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.silverText)),
              const SizedBox(height: 4),
              const Text('احفظ صور الأشعة أو مقارنة قبل وبعد العلاج مربوطة باسم المريض.', style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                icon: const Icon(Icons.add_a_photo_rounded),
                label: const Text('إضافة صورة من المعرض', style: TextStyle(fontWeight: FontWeight.w900)),
                onPressed: _pickPhotoDialog,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_gallery.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('لا توجد صور محفوظة بعد.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.85,
            ),
            itemCount: _gallery.length,
            itemBuilder: (_, i) {
              final g = _gallery[i];
              Uint8List? bytes;
              try {
                bytes = base64Decode((g['b64'] ?? '').toString());
              } catch (_) {}
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: bytes == null
                    ? null
                    : () => showDialog(
                          context: context,
                          builder: (ctx) => Dialog(
                            backgroundColor: AppColors.titaniumBg,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InteractiveViewer(child: Image.memory(bytes!)),
                                Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Text('${g['patient']} • ${g['tag']}', style: const TextStyle(color: AppColors.silverText, fontWeight: FontWeight.w900)),
                                ),
                              ],
                            ),
                          ),
                        ),
                child: Container(
                  decoration: BoxDecoration(color: AppColors.titaniumCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.titaniumBorder)),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: bytes != null
                            ? Image.memory(bytes, fit: BoxFit.cover)
                            : const Center(child: Icon(Icons.image_not_supported_rounded, color: AppColors.muted)),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text((g['patient'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: AppColors.silverText)),
                                  Text((g['tag'] ?? '').toString(), style: const TextStyle(fontSize: 10, color: AppColors.iceCyan, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                setState(() => _gallery.removeAt(i));
                                _saveGallery();
                              },
                              child: const Icon(Icons.delete_outline, color: AppColors.rose, size: 17),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Future<void> _pickPhotoDialog() async {
    final patCtrl = TextEditingController();
    String tag = 'أشعة سنية';
    final picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1024, imageQuality: 72);
    if (picked == null || !mounted) return;
    final bytes = await picked.readAsBytes();
    final b64 = base64Encode(bytes);
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: AppColors.titaniumCard,
          title: const Text('تفاصيل الصورة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: patCtrl, decoration: const InputDecoration(labelText: 'اسم المريض')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: tag,
                decoration: const InputDecoration(labelText: 'تصنيف الصورة'),
                items: const [
                  DropdownMenuItem(value: 'أشعة سنية', child: Text('أشعة سنية')),
                  DropdownMenuItem(value: 'قبل العلاج', child: Text('قبل العلاج')),
                  DropdownMenuItem(value: 'بعد العلاج', child: Text('بعد العلاج')),
                ],
                onChanged: (v) => setD(() => tag = v ?? tag),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _gallery.insert(0, {
                    'patient': patCtrl.text.trim().isEmpty ? 'مريض' : patCtrl.text.trim(),
                    'tag': tag,
                    'b64': b64,
                  });
                });
                _saveGallery();
                Navigator.pop(ctx);
              },
              child: const Text('حفظ الصورة'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _glassCard(Widget child) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.titaniumCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.iceCyan.withValues(alpha: 0.3)),
        ),
        child: child,
      );

  Widget _kpiBox(String label, String val, Color col) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.titaniumBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: col.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text(val, style: TextStyle(fontSize: 16, color: col, fontWeight: FontWeight.w900)),
          ],
        ),
      );
}
