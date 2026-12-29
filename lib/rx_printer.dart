import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';
import 'models.dart';
import 'store.dart';

class RxPrinter {
  static String _clinicName(ClinicStore store) {
    final c = (store.currentDoc?['clinic'] ?? '').toString().trim();
    return c.isNotEmpty ? c : 'عيادة عَاج';
  }

  static Future<void> printPdf({
    required BuildContext context,
    required ClinicStore store,
    required Map<String, dynamic> patient,
    required String medsText,
    required String notesText,
  }) async {
    final clinic = _clinicName(store);
    final doctor = (store.currentDoc?['name'] ?? '').toString().trim();
    final docPhone = (store.currentDoc?['phone'] ?? '').toString().trim();
    final patName = (patient['name'] ?? '').toString().trim();
    final patPhone = (patient['phone'] ?? '').toString().trim();
    final dateStr = DateTime.now().toString().substring(0, 10);

    try {
      final fontReg = await PdfGoogleFonts.tajawalRegular();
      final fontBold = await PdfGoogleFonts.tajawalBold();

      final pdf = pw.Document();
      const obsidian = PdfColor.fromInt(0xFF0B2524);
      const gold = PdfColor.fromInt(0xFFC6A15B);
      const ivory = PdfColor.fromInt(0xFFF6F3EC);
      const muted = PdfColor.fromInt(0xFF475569);

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a5,
          margin: const pw.EdgeInsets.all(20),
          textDirection: pw.TextDirection.rtl,
          theme: pw.ThemeData.withFont(base: fontReg, bold: fontBold),
          build: (pw.Context ctx) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                // Header with clinic name & doctor
                pw.Container(
                  padding: const pw.EdgeInsets.all(14),
                  decoration: pw.BoxDecoration(
                    color: obsidian,
                    borderRadius: pw.BorderRadius.circular(10),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        clinic,
                        style: pw.TextStyle(color: gold, fontSize: 18, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            doctor.isNotEmpty ? 'د. $doctor' : 'طبيب الأسنان',
                            style: const pw.TextStyle(color: PdfColors.white, fontSize: 12),
                          ),
                          if (docPhone.isNotEmpty)
                            pw.Text(
                              docPhone,
                              style: const pw.TextStyle(color: PdfColors.white, fontSize: 11),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 12),
                // Patient info strip
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: pw.BoxDecoration(
                    color: ivory,
                    borderRadius: pw.BorderRadius.circular(8),
                    border: pw.Border.all(color: gold, width: 0.8),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('المريض: $patName', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                      if (patPhone.isNotEmpty)
                        pw.Text(patPhone, style: const pw.TextStyle(fontSize: 10, color: muted)),
                      pw.Text('التاريخ: $dateStr', style: const pw.TextStyle(fontSize: 10, color: muted)),
                    ],
                  ),
                ),
                pw.SizedBox(height: 14),
                pw.Text('وصفة طبية  Rx', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: obsidian)),
                pw.Divider(color: gold, thickness: 1),
                pw.SizedBox(height: 8),
                // Medications body
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey300, width: 0.7),
                      borderRadius: pw.BorderRadius.circular(8),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          medsText.trim().isNotEmpty ? medsText.trim() : 'لا توجد أدوية مدخلة',
                          style: const pw.TextStyle(fontSize: 12.5, lineSpacing: 6),
                        ),
                        if (notesText.trim().isNotEmpty) ...[
                          pw.SizedBox(height: 14),
                          pw.Text('تعليمات وملاحظات:', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: obsidian)),
                          pw.SizedBox(height: 4),
                          pw.Text(notesText.trim(), style: const pw.TextStyle(fontSize: 11, color: muted, lineSpacing: 4)),
                        ],
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(height: 14),
                // Footer signature
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('نتمنى لكم الشفاء العاجل', style: const pw.TextStyle(fontSize: 10, color: muted)),
                    pw.Column(
                      children: [
                        pw.Text('توقيع وختم الطبيب', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: obsidian)),
                        pw.SizedBox(height: 16),
                        pw.Container(width: 110, height: 0.8, color: obsidian),
                      ],
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      );

      await Printing.layoutPdf(
        name: 'وصفة_${patName}_$dateStr.pdf',
        onLayout: (PdfPageFormat format) async => pdf.save(),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر تجهيز ملف PDF للطباعة: $e')),
        );
      }
    }
  }

  static void showPrescriptionDialog(
    BuildContext context, {
    required ClinicStore store,
    required Map<String, dynamic> patient,
  }) {
    final medsCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final clinic = _clinicName(store);
    final doctor = (store.currentDoc?['name'] ?? '').toString().trim();
    final patName = (patient['name'] ?? '').toString();
    final patPhone = (patient['phone'] ?? '').toString();
    final dateStr = DateTime.now().toString().substring(0, 10);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'وصفة طبية — $clinic',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.silverText),
              ),
              Text(
                'المريض: $patName • التاريخ: $dateStr',
                style: const TextStyle(fontSize: 11.5, color: AppColors.muted, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: const Text('+ مضاد حيوي', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                    onPressed: () => medsCtrl.text = '${medsCtrl.text}${medsCtrl.text.isEmpty ? '' : '\n'}• أموكسيسيلين 500 ملغ — حبة كل 8 ساعات لمدة 5 أيام',
                  ),
                  ActionChip(
                    label: const Text('+ مسكن ألم', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                    onPressed: () => medsCtrl.text = '${medsCtrl.text}${medsCtrl.text.isEmpty ? '' : '\n'}• إيبوبروفين 400 ملغ — حبة عند اللزوم بعد الطعام',
                  ),
                  ActionChip(
                    label: const Text('+ غسول فم', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                    onPressed: () => medsCtrl.text = '${medsCtrl.text}${medsCtrl.text.isEmpty ? '' : '\n'}• غسول كلورهيكسيدين — مضمضة مرتين يومياً لمدة 7 أيام',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: medsCtrl,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'الأدوية والجرعات',
                  hintText: 'اكتب أسماء الأدوية والجرعات هنا...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'تعليمات وملاحظات (اختياري)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.obsidian,
                        foregroundColor: const Color(0xFF38BDF8),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.print, size: 18),
                      label: const Text('طباعة / PDF', style: TextStyle(fontWeight: FontWeight.w900)),
                      onPressed: () {
                        Navigator.pop(ctx);
                        printPdf(
                          context: context,
                          store: store,
                          patient: patient,
                          medsText: medsCtrl.text,
                          notesText: notesCtrl.text,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.emerald,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.chat, size: 18),
                      label: const Text('إرسال واتساب', style: TextStyle(fontWeight: FontWeight.w900)),
                      onPressed: () {
                        final msg = StringBuffer()
                          ..writeln('وصفة طبية صادرة عن: $clinic')
                          ..writeln(doctor.isNotEmpty ? 'الطبيب: د. $doctor' : 'الطبيب: عيادة الأسنان')
                          ..writeln('المريض: $patName')
                          ..writeln('التاريخ: $dateStr')
                          ..writeln('------------------');
                        if (medsCtrl.text.trim().isNotEmpty) {
                          msg.writeln(medsCtrl.text.trim());
                        }
                        if (notesCtrl.text.trim().isNotEmpty) {
                          msg.writeln('\nتعليمات: ${notesCtrl.text.trim()}');
                        }
                        Navigator.pop(ctx);
                        launchUrl(Uri.parse(waUrl(patPhone, msg.toString())), mode: LaunchMode.externalApplication);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
