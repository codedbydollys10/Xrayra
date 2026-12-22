import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../widgets/glass_container.dart';
import 'report_page.dart';

class AnalysisPage extends StatefulWidget {
  final Uint8List imageBytes;
  final String doctorName;
  final String doctorEmail;
  final String diagnosis;
  final String report;
  final List<String> findings;
  final List<String> highlights;
  final String heatmapBase64;

  const AnalysisPage({
    super.key,
    required this.imageBytes,
    required this.doctorName,
    required this.doctorEmail,
    required this.diagnosis,
    required this.report,
    required this.findings,
    required this.highlights,
    required this.heatmapBase64,
  });

  @override
  State<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends State<AnalysisPage> {
  String diagnosis = 'Pending';
  String report = '';
  String findings = '';
  String highlights = '';
  String precautions = '';
  String recommendations = '';

  bool showHeatmap = true;
  Uint8List? heatmapBytes;

  @override
  void initState() {
    super.initState();

    diagnosis = widget.diagnosis;
    report = widget.report;
    findings = widget.findings.join('\n\n');
    highlights = widget.highlights.join('\n\n');

    precautions =
        'Follow standard clinical precautions and correlate with patient symptoms.';
    recommendations =
        'Review the AI-generated result with a qualified radiologist or physician.';

    if (widget.heatmapBase64.isNotEmpty) {
      try {
        heatmapBytes = base64Decode(widget.heatmapBase64);
      } catch (_) {
        heatmapBytes = null;
      }
    }
  }

  Future<void> _openReport() async {
    final reportFindings = report.trim().isNotEmpty ? report : findings;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReportPage(
          doctorName: widget.doctorName,
          doctorEmail: widget.doctorEmail,
          diagnosis: diagnosis,
          findings: reportFindings,
          precautions: precautions,
          recommendations: recommendations,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayReport = report.trim().isNotEmpty ? report : findings;

    return Scaffold(
      appBar: AppBar(title: const Text('AI Analysis')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          physics: const BouncingScrollPhysics(),
          children: [
            _ImageAnalysisCard(
              imageBytes: widget.imageBytes,
              diagnosis: diagnosis,
              showHeatmap: showHeatmap,
              heatmapBytes: heatmapBytes,
              onHeatmapChanged: (value) {
                setState(() {
                  showHeatmap = value;
                });
              },
            ),
            const SizedBox(height: 16),
            _ReportCard(report: displayReport),
            const SizedBox(height: 16),
            _HighlightsCard(highlights: widget.highlights),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _openReport,
              icon: const Icon(Icons.description_outlined),
              label: const Text('Clinical Report'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImageAnalysisCard extends StatelessWidget {
  final Uint8List imageBytes;
  final String diagnosis;
  final bool showHeatmap;
  final Uint8List? heatmapBytes;
  final ValueChanged<bool> onHeatmapChanged;

  const _ImageAnalysisCard({
    required this.imageBytes,
    required this.diagnosis,
    required this.showHeatmap,
    required this.heatmapBytes,
    required this.onHeatmapChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Image Analysis',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          RepaintBoundary(
            child: AspectRatio(
              aspectRatio: 1.15,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.memory(
                      imageBytes,
                      fit: BoxFit.cover,
                      cacheWidth: 900,
                    ),
                    if (showHeatmap && heatmapBytes != null)
                      Positioned.fill(
                        child: Image.memory(
                          heatmapBytes!,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          cacheWidth: 900,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: showHeatmap,
            onChanged: heatmapBytes == null ? null : onHeatmapChanged,
            title: const Text('AI Heatmap'),
            subtitle: const Text(
              'Highlighted Area',
              style: TextStyle(color: AppColors.mutedCharcoal),
            ),
          ),
          const SizedBox(height: 6),
          _InfoRow(label: 'Diagnosis', value: diagnosis),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final String report;

  const _ReportCard({required this.report});

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Generated Report',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            report.trim().isNotEmpty
                ? report
                : 'No generated report was returned.',
            style: const TextStyle(height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _HighlightsCard extends StatelessWidget {
  final List<String> highlights;

  const _HighlightsCard({required this.highlights});

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Clinical Highlights',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          if (highlights.isEmpty)
            const Text(
              'No clinical highlights were extracted.',
              style: TextStyle(height: 1.5),
            )
          else
            ...highlights.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• '),
                    Expanded(
                      child: Text(item, style: const TextStyle(height: 1.4)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.warmNeutral),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.mutedCharcoal),
            ),
          ),
          Expanded(
            flex: 5,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
