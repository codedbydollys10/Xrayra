import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../services/recent_analysis_service.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_container.dart';

class ReportPage extends StatefulWidget {
  final String doctorName;
  final String doctorEmail;
  final String diagnosis;
  final String findings;
  final String precautions;
  final String recommendations;

  const ReportPage({
    super.key,
    required this.doctorName,
    required this.doctorEmail,
    required this.diagnosis,
    required this.findings,
    required this.precautions,
    required this.recommendations,
  });

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  final patientNameController = TextEditingController();
  final patientIdController = TextEditingController();
  final ageController = TextEditingController();
  final genderController = TextEditingController();
  final referredByController = TextEditingController();

  late final TextEditingController findingsController;
  late final TextEditingController precautionsController;
  late final TextEditingController recommendationsController;

  late final String caseId;
  bool _savedToRecent = false;

  @override
  void initState() {
    super.initState();

    caseId = _generateCaseId();

    findingsController = TextEditingController(text: widget.findings);
    precautionsController = TextEditingController(text: widget.precautions);
    recommendationsController = TextEditingController(
      text: widget.recommendations,
    );
  }

  @override
  void dispose() {
    patientNameController.dispose();
    patientIdController.dispose();
    ageController.dispose();
    genderController.dispose();
    referredByController.dispose();

    findingsController.dispose();
    precautionsController.dispose();
    recommendationsController.dispose();

    super.dispose();
  }

  String _generateCaseId() {
    final now = DateTime.now().millisecondsSinceEpoch.toString();
    final tail = now.substring(now.length - 6);
    return 'CX-$tail';
  }

  String _safeValue(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? 'N/A' : trimmed;
  }

  Future<void> _saveAnalysisToRecent() async {
    if (_savedToRecent) return;

    final item = RecentAnalysisItem(
      caseId: caseId,
      doctorEmail: widget.doctorEmail,
      doctorName: widget.doctorName,
      patientName: _safeValue(patientNameController.text),
      patientId: _safeValue(patientIdController.text),
      diagnosis: _safeValue(widget.diagnosis),
      confidence: 0,
      findings: _safeValue(findingsController.text),
      precautions: _safeValue(precautionsController.text),
      recommendations: _safeValue(recommendationsController.text),
      referredBy: _safeValue(referredByController.text),
      createdAt: DateTime.now().toIso8601String(),
    );

    await RecentAnalysisService.instance.saveAnalysis(item);
    _savedToRecent = true;
  }

  Future<Uint8List> _buildPdf(PdfPageFormat format) async {
    final pdf = pw.Document();

    final primary = PdfColor.fromHex('#647A68');
    final darkText = PdfColor.fromHex('#202622');
    final softText = PdfColor.fromHex('#647A68');
    final border = PdfColor.fromHex('#C9BDA8');
    final lightBg = PdfColor.fromHex('#E9EDE5');
    final surface = PdfColor.fromHex('#F8F9F6');

    pw.Widget sectionCard({required String title, required String content}) {
      return pw.Container(
        width: double.infinity,
        margin: const pw.EdgeInsets.only(bottom: 14),
        padding: const pw.EdgeInsets.all(14),
        decoration: pw.BoxDecoration(
          color: surface,
          border: pw.Border.all(color: border, width: 1),
          borderRadius: pw.BorderRadius.circular(10),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              title,
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: primary,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Text(
              _safeValue(content),
              style: pw.TextStyle(
                fontSize: 11,
                color: darkText,
                lineSpacing: 3,
              ),
            ),
          ],
        ),
      );
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(28),
        header: (context) {
          return pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 18),
            padding: const pw.EdgeInsets.only(bottom: 12),
            decoration: pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: border, width: 1)),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Container(
                  width: 54,
                  height: 54,
                  padding: const pw.EdgeInsets.all(6),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: border),
                    borderRadius: pw.BorderRadius.circular(12),
                    color: surface,
                  ),
                  child: pw.Center(
                    child: pw.Text(
                      'XR',
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: primary,
                      ),
                    ),
                  ),
                ),
                pw.SizedBox(width: 12),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Xrayra',
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                          color: darkText,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Xrayra Clinical Report',
                        style: pw.TextStyle(fontSize: 12, color: softText),
                      ),
                    ],
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: pw.BoxDecoration(
                    color: lightBg,
                    borderRadius: pw.BorderRadius.circular(20),
                    border: pw.Border.all(color: border),
                  ),
                  child: pw.Text(
                    'Generated Report',
                    style: pw.TextStyle(
                      fontSize: 10,
                      color: softText,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        footer: (context) {
          return pw.Container(
            margin: const pw.EdgeInsets.only(top: 14),
            padding: const pw.EdgeInsets.only(top: 10),
            decoration: pw.BoxDecoration(
              border: pw.Border(top: pw.BorderSide(color: border, width: 1)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Xrayra • Clinical decision support document',
                  style: pw.TextStyle(fontSize: 9, color: softText),
                ),
                pw.Text(
                  'Page ${context.pageNumber} / ${context.pagesCount}',
                  style: pw.TextStyle(fontSize: 9, color: softText),
                ),
              ],
            ),
          );
        },
        build: (context) => [
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: lightBg,
              borderRadius: pw.BorderRadius.circular(12),
              border: pw.Border.all(color: border),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Patient Information',
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: primary,
                  ),
                ),
                pw.SizedBox(height: 12),
                pw.Table(
                  columnWidths: {
                    0: const pw.FlexColumnWidth(1),
                    1: const pw.FlexColumnWidth(1),
                  },
                  children: [
                    _buildPdfTableRow(
                      'Patient Name',
                      _safeValue(patientNameController.text),
                      'Patient ID',
                      _safeValue(patientIdController.text),
                      darkText,
                      softText,
                    ),
                    _buildPdfTableRow(
                      'Age',
                      _safeValue(ageController.text),
                      'Gender',
                      _safeValue(genderController.text),
                      darkText,
                      softText,
                    ),
                    _buildPdfTableRow(
                      'Referred By',
                      _safeValue(referredByController.text),
                      'Case ID',
                      caseId,
                      darkText,
                      softText,
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: surface,
              borderRadius: pw.BorderRadius.circular(12),
              border: pw.Border.all(color: border),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Diagnosis',
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: primary,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Text(
                  _safeValue(widget.diagnosis),
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: darkText,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          sectionCard(
            title: 'Findings / Impression',
            content: findingsController.text,
          ),
          sectionCard(
            title: 'Precautions',
            content: precautionsController.text,
          ),
          sectionCard(
            title: 'Recommendations',
            content: recommendationsController.text,
          ),
          pw.SizedBox(height: 10),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: surface,
              borderRadius: pw.BorderRadius.circular(10),
              border: pw.Border.all(color: border),
            ),
            child: pw.Text(
              'Disclaimer: This report is AI-assisted and should be reviewed by a qualified clinician or radiologist before final medical use.',
              style: pw.TextStyle(
                fontSize: 9.5,
                color: softText,
                lineSpacing: 2,
              ),
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  pw.TableRow _buildPdfTableRow(
    String label1,
    String value1,
    String label2,
    String value2,
    PdfColor textColor,
    PdfColor labelColor,
  ) {
    pw.Widget cell(String label, String value) {
      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 10, right: 12),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 9.5,
                color: labelColor,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 3),
            pw.Text(value, style: pw.TextStyle(fontSize: 11, color: textColor)),
          ],
        ),
      );
    }

    return pw.TableRow(children: [cell(label1, value1), cell(label2, value2)]);
  }

  Future<void> openPdfPreview() async {
    await _saveAnalysisToRecent();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report saved to Recent Analyses.')),
    );

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PdfPreviewPage(buildPdf: _buildPdf)),
    );
  }

  InputDecoration reportInput(String label, {IconData? icon}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: icon != null
          ? Icon(icon, color: AppColors.mutedCharcoal)
          : null,
      labelStyle: const TextStyle(
        fontWeight: FontWeight.w600,
        color: AppColors.mutedCharcoal,
      ),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.warmNeutral),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.warmNeutral),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.sage, width: 1.4),
      ),
    );
  }

  Widget _buildHeaderChip({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.warmNeutral),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.mutedCharcoal),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.mutedCharcoal,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle({required IconData icon, required String title}) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            color: Theme.of(
              context,
            ).colorScheme.primary.withValues(alpha: 0.14),
            border: Border.all(color: AppColors.warmNeutral),
          ),
          child: Icon(icon, color: Theme.of(context).colorScheme.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _buildTopHeader() {
    final primary = Theme.of(context).colorScheme.primary;
    final secondary = Theme.of(context).colorScheme.secondary;

    return GlassContainer(
      padding: const EdgeInsets.all(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            colors: [
              primary.withValues(alpha: 0.18),
              secondary.withValues(alpha: 0.10),
              AppColors.surface,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: AppColors.warmNeutral),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 62,
              height: 62,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: AppColors.background,
                border: Border.all(color: AppColors.warmNeutral),
              ),
              child: const Icon(
                Icons.monitor_heart_rounded,
                color: AppColors.sage,
                size: 38,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Xrayra Clinical Report',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Review, edit, and export a radiology report.',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.mutedCharcoal,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientInfoSection() {
    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            icon: Icons.badge_outlined,
            title: 'Patient Details',
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: patientNameController,
                  style: const TextStyle(color: AppColors.charcoal),
                  decoration: reportInput(
                    'Patient Name',
                    icon: Icons.person_outline,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: patientIdController,
                  style: const TextStyle(color: AppColors.charcoal),
                  decoration: reportInput(
                    'Patient ID',
                    icon: Icons.badge_outlined,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: ageController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppColors.charcoal),
                  decoration: reportInput('Age', icon: Icons.cake_outlined),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: genderController,
                  style: const TextStyle(color: AppColors.charcoal),
                  decoration: reportInput('Gender', icon: Icons.wc_outlined),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: referredByController,
            style: const TextStyle(color: AppColors.charcoal),
            decoration: reportInput(
              'Referred By',
              icon: Icons.local_hospital_outlined,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiagnosisCard() {
    return GlassContainer(
      padding: const EdgeInsets.all(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            colors: [
              AppColors.lightSage.withValues(alpha: 0.22),
              AppColors.background,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: AppColors.warmNeutral),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Diagnosis Summary',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            Text(
              widget.diagnosis,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w800,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 16),
            _buildHeaderChip(
              icon: Icons.auto_awesome_outlined,
              label: 'AI Assisted',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionEditor({
    required String title,
    required TextEditingController controller,
    required int maxLines,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle(icon: icon, title: title),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              maxLines: maxLines,
              style: const TextStyle(
                color: AppColors.charcoal,
                height: 1.6,
                fontSize: 15,
              ),
              decoration: reportInput(title),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.mutedCharcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppColors.charcoal, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportPreviewCard() {
    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            icon: Icons.visibility_outlined,
            title: 'Live Report Preview',
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: AppColors.surface,
              border: Border.all(color: AppColors.warmNeutral),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Xrayra Clinical Report',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                _buildPreviewLine(
                  'Patient Name',
                  _safeValue(patientNameController.text),
                ),
                _buildPreviewLine(
                  'Patient ID',
                  _safeValue(patientIdController.text),
                ),
                _buildPreviewLine('Age', _safeValue(ageController.text)),
                _buildPreviewLine('Gender', _safeValue(genderController.text)),
                _buildPreviewLine(
                  'Referred By',
                  _safeValue(referredByController.text),
                ),
                const Divider(color: AppColors.warmNeutral, height: 26),
                _buildPreviewLine('Diagnosis', _safeValue(widget.diagnosis)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExportButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: openPdfPreview,
        icon: const Icon(Icons.picture_as_pdf_outlined),
        label: const Text('Download PDF'),
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(58),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mergedListenable = Listenable.merge([
      patientNameController,
      patientIdController,
      ageController,
      genderController,
      referredByController,
      findingsController,
      precautionsController,
      recommendationsController,
    ]);

    return Scaffold(
      appBar: AppBar(title: const Text('Clinical Report'), centerTitle: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          physics: const BouncingScrollPhysics(),
          children: [
            AnimatedBuilder(
              animation: mergedListenable,
              builder: (context, _) {
                return Column(
                  children: [
                    _buildTopHeader(),
                    const SizedBox(height: 16),
                    _buildPatientInfoSection(),
                    const SizedBox(height: 16),
                    _buildDiagnosisCard(),
                    const SizedBox(height: 16),
                    _buildSectionEditor(
                      title: 'Findings / Impression',
                      controller: findingsController,
                      maxLines: 7,
                      icon: Icons.description_outlined,
                    ),
                    _buildSectionEditor(
                      title: 'Precautions',
                      controller: precautionsController,
                      maxLines: 5,
                      icon: Icons.warning_amber_rounded,
                    ),
                    _buildSectionEditor(
                      title: 'Recommendations',
                      controller: recommendationsController,
                      maxLines: 5,
                      icon: Icons.medical_services_outlined,
                    ),
                    _buildReportPreviewCard(),
                    const SizedBox(height: 22),
                    _buildExportButton(),
                    const SizedBox(height: 10),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class PdfPreviewPage extends StatelessWidget {
  final Future<Uint8List> Function(PdfPageFormat format) buildPdf;

  const PdfPreviewPage({super.key, required this.buildPdf});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PDF Preview'), centerTitle: true),
      body: PdfPreview(
        build: (format) => buildPdf(format),
        canChangePageFormat: false,
        canDebug: false,
        allowPrinting: true,
        allowSharing: true,
        pdfFileName: 'xrayra_clinical_report.pdf',
      ),
    );
  }
}
