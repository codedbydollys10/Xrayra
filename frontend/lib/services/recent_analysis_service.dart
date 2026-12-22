import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class RecentAnalysisItem {
  final String caseId;
  final String doctorEmail;
  final String doctorName;
  final String patientName;
  final String patientId;
  final String diagnosis;
  final int confidence;
  final String findings;
  final String precautions;
  final String recommendations;
  final String referredBy;
  final String createdAt;

  const RecentAnalysisItem({
    required this.caseId,
    required this.doctorEmail,
    required this.doctorName,
    required this.patientName,
    required this.patientId,
    required this.diagnosis,
    required this.confidence,
    required this.findings,
    required this.precautions,
    required this.recommendations,
    required this.referredBy,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'caseId': caseId,
      'doctorEmail': doctorEmail,
      'doctorName': doctorName,
      'patientName': patientName,
      'patientId': patientId,
      'diagnosis': diagnosis,
      'confidence': confidence,
      'findings': findings,
      'precautions': precautions,
      'recommendations': recommendations,
      'referredBy': referredBy,
      'createdAt': createdAt,
    };
  }

  factory RecentAnalysisItem.fromJson(Map<String, dynamic> json) {
    return RecentAnalysisItem(
      caseId: (json['caseId'] ?? '').toString(),
      doctorEmail: (json['doctorEmail'] ?? '').toString(),
      doctorName: (json['doctorName'] ?? '').toString(),
      patientName: (json['patientName'] ?? '').toString(),
      patientId: (json['patientId'] ?? '').toString(),
      diagnosis: (json['diagnosis'] ?? '').toString(),
      confidence: (json['confidence'] ?? 0) as int,
      findings: (json['findings'] ?? '').toString(),
      precautions: (json['precautions'] ?? '').toString(),
      recommendations: (json['recommendations'] ?? '').toString(),
      referredBy: (json['referredBy'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }
}

class RecentAnalysisService {
  RecentAnalysisService._();

  static final RecentAnalysisService instance = RecentAnalysisService._();

  static const _storageKey = 'recent_analyses';

  Future<List<RecentAnalysisItem>> _readAll() async {
    final preferences = await SharedPreferences.getInstance();
    final content = preferences.getString(_storageKey);
    if (content == null || content.trim().isEmpty) return [];

    final data = jsonDecode(content) as List<dynamic>;
    return data
        .map((e) => RecentAnalysisItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _writeAll(List<RecentAnalysisItem> items) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    final saved = await preferences.setString(_storageKey, encoded);
    if (!saved) throw StateError('Could not save recent analyses.');
  }

  Future<void> saveAnalysis(RecentAnalysisItem item) async {
    final items = await _readAll();

    items.removeWhere((e) => e.caseId == item.caseId);
    items.insert(0, item);

    await _writeAll(items);
  }

  Future<List<RecentAnalysisItem>> getAnalysesForDoctor(
      String doctorEmail, {
        int limit = 10,
      }) async {
    final all = await _readAll();

    final filtered = all.where((item) {
      return item.doctorEmail.trim().toLowerCase() ==
          doctorEmail.trim().toLowerCase();
    }).toList();

    filtered.sort((a, b) {
      final aDate = DateTime.tryParse(a.createdAt) ?? DateTime(2000);
      final bDate = DateTime.tryParse(b.createdAt) ?? DateTime(2000);
      return bDate.compareTo(aDate);
    });

    return filtered.take(limit).toList();
  }

  String formatRecentTime(String isoString) {
    final date = DateTime.tryParse(isoString);
    if (date == null) return 'Unknown time';

    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hour ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';

    return '${date.day}/${date.month}/${date.year}';
  }
}