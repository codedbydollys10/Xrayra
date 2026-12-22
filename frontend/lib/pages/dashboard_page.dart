import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_service.dart';
import '../services/recent_analysis_service.dart';
import '../services/xray_validator.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_container.dart';
import 'analysis_page.dart';
import 'login_page.dart';

class DashboardPage extends StatefulWidget {
  final String userName;
  final String email;

  const DashboardPage({super.key, required this.userName, required this.email});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  Uint8List? imageBytes;
  String? imageFilename;
  final ImagePicker _picker = ImagePicker();

  String? uploadError;
  bool isAnalyzing = false;

  List<RecentAnalysisItem> recentCases = [];
  bool recentCasesLoading = true;
  int studiesToday = 0;

  @override
  void initState() {
    super.initState();
    _loadRecentCases();
  }

  Future<void> _loadRecentCases() async {
    final items = await RecentAnalysisService.instance.getAnalysesForDoctor(
      widget.email,
      limit: 10,
    );

    final now = DateTime.now();

    final todayCount = items.where((item) {
      final date = DateTime.tryParse(item.createdAt);
      if (date == null) return false;

      return date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    }).length;

    if (!mounted) return;

    setState(() {
      recentCases = items;
      recentCasesLoading = false;
      studiesToday = todayCount;
    });
  }

  Future<void> pickImage() async {
    late final XFile selectedImage;
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (picked == null) return;
      selectedImage = picked;
    } catch (error) {
      final message = 'Image picker could not open the selected file: $error';
      if (!mounted) return;
      setState(() {
        uploadError = message;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
      );
      return;
    }

    final selectedLength = await selectedImage.length();
    if (selectedLength > 20 * 1024 * 1024) {
      const message = 'Image exceeds the 20 MB upload limit.';
      if (!mounted) return;
      setState(() {
        imageBytes = null;
        imageFilename = null;
        uploadError = message;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(message),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    late final Uint8List selectedBytes;
    try {
      selectedBytes = await selectedImage.readAsBytes();
    } catch (error) {
      final message = 'Could not read the selected image: $error';
      if (!mounted) return;
      setState(() {
        imageBytes = null;
        imageFilename = null;
        uploadError = message;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
      );
      return;
    }

    final validation = await XrayValidator.instance.validateImage(
      selectedBytes,
      selectedImage.name,
    );

    if (!mounted) return;

    if (!validation.isValid) {
      setState(() {
        imageBytes = null;
        imageFilename = null;
        uploadError = validation.message;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(validation.message),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      imageBytes = selectedBytes;
      imageFilename = selectedImage.name;
      uploadError = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Chest X-ray image verified successfully.')),
    );
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Do you want to logout from Xrayra?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (shouldLogout == true && mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );
    }
  }

  Future<void> _openAnalysisPage() async {
    if (imageBytes == null || imageFilename == null || isAnalyzing) return;

    setState(() {
      isAnalyzing = true;
    });

    try {
      final result = await ApiService.analyzeImage(imageBytes!, imageFilename!);

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AnalysisPage(
            imageBytes: imageBytes!,
            doctorName: widget.userName,
            doctorEmail: widget.email,
            diagnosis: result.diagnosis,
            report: result.report,
            findings: result.findings,
            highlights: result.highlights,
            heatmapBase64: result.heatmapBase64,
          ),
        ),
      );

      await _loadRecentCases();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Analysis failed: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isAnalyzing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 950;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              physics: const BouncingScrollPhysics(),
              children: [
                _buildHeroHeader(),
                const SizedBox(height: 14),
                _buildCompactStats(),
                const SizedBox(height: 16),
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 6,
                        child: Column(
                          children: [
                            _buildUploadPanel(),
                            const SizedBox(height: 16),
                            _buildWorkflowHighlights(),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 4,
                        child: Column(
                          children: [
                            _buildRecentCasesCard(),
                            const SizedBox(height: 16),
                            _buildSystemSummary(),
                          ],
                        ),
                      ),
                    ],
                  )
                else
                  Column(
                    children: [
                      _buildUploadPanel(),
                      const SizedBox(height: 16),
                      _buildRecentCasesCard(),
                      const SizedBox(height: 16),
                      _buildWorkflowHighlights(),
                      const SizedBox(height: 16),
                      _buildSystemSummary(),
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      titleSpacing: 16,
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: AppColors.background,
              border: Border.all(color: AppColors.warmNeutral),
            ),
            child: const Icon(
              Icons.monitor_heart_rounded,
              color: AppColors.sage,
              size: 24,
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'Dashboard',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Notifications',
          onPressed: () {},
          icon: const Icon(Icons.notifications_none_rounded),
        ),
        IconButton(
          tooltip: 'Logout',
          onPressed: _confirmLogout,
          icon: const Icon(Icons.logout_rounded),
        ),
        const SizedBox(width: 6),
      ],
    );
  }

  Widget _buildHeroHeader() {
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
              secondary.withValues(alpha: 0.08),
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
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: primary.withValues(alpha: 0.18),
                border: Border.all(color: primary.withValues(alpha: 0.25)),
              ),
              child: const Icon(Icons.person, size: 30),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome\n${widget.userName}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.email,
                    style: const TextStyle(
                      color: AppColors.mutedCharcoal,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildSmallBadge(
                    icon: Icons.verified_user_outlined,
                    label: 'Registered Doctor',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactStats() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final smallWidth = (constraints.maxWidth - 12) / 2;
        final wideWidth = (constraints.maxWidth - 24) / 3;
        final cardWidth = constraints.maxWidth > 700 ? wideWidth : smallWidth;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _buildCompactStatCard(
              width: cardWidth,
              title: 'Studies Today',
              value: studiesToday.toString().padLeft(2, '0'),
              icon: Icons.monitor_heart_outlined,
            ),
            _buildCompactStatCard(
              width: cardWidth,
              title: 'Recent Cases',
              value: recentCases.length.toString().padLeft(2, '0'),
              icon: Icons.pending_actions_outlined,
            ),
          ],
        );
      },
    );
  }

  Widget _buildCompactStatCard({
    required double width,
    required String title,
    required String value,
    required IconData icon,
  }) {
    final primary = Theme.of(context).colorScheme.primary;

    return SizedBox(
      width: width,
      child: GlassContainer(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: primary.withValues(alpha: 0.14),
              ),
              child: Icon(icon, size: 22, color: primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.mutedCharcoal,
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

  Widget _buildSmallBadge({required IconData icon, required String label}) {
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
              fontSize: 12.5,
              color: AppColors.mutedCharcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadPanel() {
    final hasImage = imageBytes != null;
    final primary = Theme.of(context).colorScheme.primary;

    return GlassContainer(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'New X-ray Analysis',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: hasImage
                      ? AppColors.lightSage.withValues(alpha: 0.35)
                      : AppColors.background,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: hasImage
                        ? AppColors.sage.withValues(alpha: 0.5)
                        : AppColors.warmNeutral,
                  ),
                ),
                child: Text(
                  hasImage ? 'X-ray Ready' : 'Awaiting X-ray',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: hasImage ? AppColors.sage : AppColors.mutedCharcoal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Upload a chest X-ray image to generate findings, and visual AI decision support.',
            style: TextStyle(
              color: AppColors.mutedCharcoal,
              height: 1.5,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Only chest X-ray images are allowed.',
            style: TextStyle(
              color: AppColors.sage,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (uploadError != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.redAccent.withValues(alpha: 0.30),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.redAccent,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      uploadError!,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          GestureDetector(
            onTap: isAnalyzing ? null : pickImage,
            child: RepaintBoundary(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                width: double.infinity,
                height: 250,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: hasImage
                        ? primary.withValues(alpha: 0.35)
                        : AppColors.warmNeutral,
                    width: 1.2,
                  ),
                  color: AppColors.background,
                ),
                child: hasImage
                    ? _SelectedImagePreview(imageBytes: imageBytes!)
                    : _EmptyImagePicker(primary: primary),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isAnalyzing ? null : pickImage,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    foregroundColor: AppColors.charcoal,
                    side: const BorderSide(color: AppColors.warmNeutral),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(hasImage ? 'Replace Image' : 'Choose Image'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: hasImage && !isAnalyzing
                      ? _openAnalysisPage
                      : null,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: isAnalyzing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.analytics_outlined),
                  label: Text(isAnalyzing ? 'Analyzing...' : 'Analyze'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecentCasesCard() {
    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Recent Analysis',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          if (recentCasesLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 22),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (recentCases.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.warmNeutral),
              ),
              child: const Text(
                'No recent analysis yet. Download a report to save it here.',
                style: TextStyle(color: AppColors.mutedCharcoal, height: 1.4),
              ),
            )
          else
            ...recentCases.map((item) => _RecentCaseTile(item: item)),
        ],
      ),
    );
  }

  Widget _buildWorkflowHighlights() {
    final features = const [
      {
        'icon': Icons.description_outlined,
        'title': 'Structured Findings',
        'subtitle': 'Generate organized radiology findings and impression.',
      },
      {
        'icon': Icons.auto_graph_outlined,
        'title': 'AI Decision Support',
        'subtitle': 'Assist review with confidence-oriented workflow support.',
      },
      {
        'icon': Icons.health_and_safety_outlined,
        'title': 'Clinical Readiness',
        'subtitle': 'Built for secure and focused chest imaging workflows.',
      },
    ];

    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Workflow Highlights',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          ...features.map(
            (item) => _FeatureTile(
              icon: item['icon'] as IconData,
              title: item['title'] as String,
              subtitle: item['subtitle'] as String,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSystemSummary() {
    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'System Summary',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildInfoTile(
                  icon: Icons.security_outlined,
                  title: 'Security',
                  value: 'Protected',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInfoTile(
                  icon: Icons.memory_outlined,
                  title: 'Model',
                  value: 'Online',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildInfoTile(
                  icon: Icons.folder_open_outlined,
                  title: 'Queue',
                  value: '${recentCases.length}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInfoTile(
                  icon: Icons.access_time_outlined,
                  title: 'Response',
                  value: '~12 sec',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warmNeutral),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 21),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.mutedCharcoal,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
          ),
        ],
      ),
    );
  }
}

class _SelectedImagePreview extends StatelessWidget {
  final Uint8List imageBytes;

  const _SelectedImagePreview({required this.imageBytes});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Image.memory(
            imageBytes,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            cacheWidth: 900,
            gaplessPlayback: true,
          ),
        ),
        Positioned(
          top: 12,
          right: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.42),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white24),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified_outlined, size: 15),
                SizedBox(width: 6),
                Text(
                  'Verified X-ray',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyImagePicker extends StatelessWidget {
  final Color primary;

  const _EmptyImagePicker({required this.primary});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 74,
          height: 74,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: primary.withValues(alpha: 0.12),
            border: Border.all(color: AppColors.warmNeutral),
          ),
          child: const Icon(Icons.cloud_upload_outlined, size: 36),
        ),
        const SizedBox(height: 16),
        const Text(
          'Tap to upload chest X-ray image',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        const Text(
          'Supported: JPG, PNG, JPEG',
          style: TextStyle(color: AppColors.subtleCharcoal, fontSize: 13),
        ),
      ],
    );
  }
}

class _RecentCaseTile extends StatelessWidget {
  final RecentAnalysisItem item;

  const _RecentCaseTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warmNeutral),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: primary.withValues(alpha: 0.12),
            ),
            child: const Icon(Icons.description_outlined),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.patientName != 'N/A' &&
                          item.patientName.trim().isNotEmpty
                      ? item.patientName
                      : item.caseId,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.diagnosis,
                  style: const TextStyle(
                    color: AppColors.mutedCharcoal,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Patient ID: ${item.patientId}',
                  style: const TextStyle(
                    color: AppColors.subtleCharcoal,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  RecentAnalysisService.instance.formatRecentTime(
                    item.createdAt,
                  ),
                  style: const TextStyle(
                    color: AppColors.subtleCharcoal,
                    fontSize: 12,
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

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warmNeutral),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              color: primary.withValues(alpha: 0.14),
            ),
            child: Icon(icon),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.mutedCharcoal,
                    height: 1.4,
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
