import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../models/goal.dart';
import '../models/habit.dart';
import '../utils/constants.dart';
import 'storage_service.dart';

/// Report Generation Service
/// Generates PDF reports for goals, habits, and progress
class ReportService {
  static final ReportService _instance = ReportService._internal();
  factory ReportService() => _instance;
  ReportService._internal();

  /// Generate a comprehensive progress report
  Future<String?> generateProgressReport() async {
    try {
      final pdf = pw.Document();
      final goals = StorageService.getAllGoals();
      final habits = StorageService.getAllHabits();
      final progress = StorageService.getUserProgress();
      final dateFormat = DateFormat('MMM dd, yyyy');

      // Title Page
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (context) => pw.Center(
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(
                  'Reflect Plan',
                  style: pw.TextStyle(
                    fontSize: 42,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.indigo,
                  ),
                ),
                pw.SizedBox(height: 20),
                pw.Text(
                  'Progress Report ${AppConstants.planYear}',
                  style: const pw.TextStyle(
                    fontSize: 24,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.SizedBox(height: 40),
                pw.Text(
                  'Generated on ${dateFormat.format(DateTime.now())}',
                  style: const pw.TextStyle(
                    fontSize: 14,
                    color: PdfColors.grey500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      // Summary Page
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _buildSectionHeader('Summary'),
              pw.SizedBox(height: 20),
              _buildStatRow('Total Goals', '${goals.length}'),
              _buildStatRow('Completed Goals', '${goals.where((g) => g.isCompleted).length}'),
              _buildStatRow('Active Goals', '${goals.where((g) => !g.isCompleted).length}'),
              pw.SizedBox(height: 10),
              _buildStatRow('Total Habits', '${habits.length}'),
              _buildStatRow('Best Streak', habits.isEmpty ? '0' : '${habits.map((h) => h.bestStreak).reduce((a, b) => a > b ? a : b)} days'),
              pw.SizedBox(height: 10),
              _buildStatRow('Level', '${progress.level} (${progress.levelName})'),
              _buildStatRow('Total Points', '${progress.totalPoints}'),
              pw.SizedBox(height: 30),
              
              // Completion Rate Chart
              if (goals.isNotEmpty) ...[
                pw.Text(
                  'Goal Completion Rate',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Container(
                  height: 30,
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                        flex: goals.where((g) => g.isCompleted).length,
                        child: pw.Container(
                          color: PdfColors.green,
                          child: pw.Center(
                            child: pw.Text(
                              '${(goals.where((g) => g.isCompleted).length / goals.length * 100).toStringAsFixed(0)}%',
                              style: const pw.TextStyle(color: PdfColors.white),
                            ),
                          ),
                        ),
                      ),
                      if (goals.where((g) => !g.isCompleted).isNotEmpty)
                        pw.Expanded(
                          flex: goals.where((g) => !g.isCompleted).length,
                          child: pw.Container(
                            color: PdfColors.grey300,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      );

      // Goals Detail Page
      if (goals.isNotEmpty) {
        pdf.addPage(
          pw.MultiPage(
            pageFormat: PdfPageFormat.a4,
            build: (context) => [
              _buildSectionHeader('Goals Overview'),
              pw.SizedBox(height: 20),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.indigo50),
                    children: [
                      _buildTableHeader('Goal'),
                      _buildTableHeader('Category'),
                      _buildTableHeader('Progress'),
                      _buildTableHeader('Deadline'),
                      _buildTableHeader('Status'),
                    ],
                  ),
                  ...goals.map((goal) => pw.TableRow(
                    children: [
                      _buildTableCell(goal.name),
                      _buildTableCell(goal.category),
                      _buildTableCell('${goal.progress.toStringAsFixed(0)}%'),
                      _buildTableCell(dateFormat.format(goal.deadline)),
                      _buildTableCell(goal.isCompleted ? '✓ Done' : 'Active'),
                    ],
                  )),
                ],
              ),
            ],
          ),
        );
      }

      // Habits Detail Page
      if (habits.isNotEmpty) {
        pdf.addPage(
          pw.MultiPage(
            pageFormat: PdfPageFormat.a4,
            build: (context) => [
              _buildSectionHeader('Habits Overview'),
              pw.SizedBox(height: 20),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.teal50),
                    children: [
                      _buildTableHeader('Habit'),
                      _buildTableHeader('Category'),
                      _buildTableHeader('Frequency'),
                      _buildTableHeader('Current Streak'),
                      _buildTableHeader('Best Streak'),
                    ],
                  ),
                  ...habits.map((habit) => pw.TableRow(
                    children: [
                      _buildTableCell(habit.name),
                      _buildTableCell(habit.category),
                      _buildTableCell(habit.frequency),
                      _buildTableCell('${habit.currentStreak} days'),
                      _buildTableCell('${habit.bestStreak} days'),
                    ],
                  )),
                ],
              ),
            ],
          ),
        );
      }

      // Save PDF
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
      final fileName = 'reflect_plan_report_$timestamp.pdf';
      final file = File('${directory.path}/$fileName');
      
      await file.writeAsBytes(await pdf.save());
      
      if (kDebugMode) {
        debugPrint('✅ PDF Report created: ${file.path}');
      }
      
      return file.path;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Report generation failed: $e');
      }
      return null;
    }
  }

  /// Share the generated report
  Future<bool> shareReport() async {
    try {
      final filePath = await generateProgressReport();
      if (filePath == null) return false;
      
      await Share.shareXFiles(
        [XFile(filePath)],
        subject: 'Reflect Plan Progress Report',
        text: 'My progress report for ${AppConstants.planYear}',
      );
      
      return true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Share failed: $e');
      }
      return false;
    }
  }

  /// Generate goals-only report
  Future<String?> generateGoalsReport() async {
    try {
      final pdf = pw.Document();
      final goals = StorageService.getAllGoals();
      final dateFormat = DateFormat('MMM dd, yyyy');

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          header: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Goals Report - ${AppConstants.planYear}',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.indigo,
                ),
              ),
              pw.SizedBox(height: 5),
              pw.Text(
                'Generated: ${dateFormat.format(DateTime.now())}',
                style: const pw.TextStyle(color: PdfColors.grey500),
              ),
              pw.Divider(),
            ],
          ),
          build: (context) => goals.map((goal) => pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 20),
            padding: const pw.EdgeInsets.all(15),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        goal.name,
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: pw.BoxDecoration(
                        color: goal.isCompleted ? PdfColors.green100 : PdfColors.orange100,
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      child: pw.Text(
                        goal.isCompleted ? 'Completed' : 'In Progress',
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: goal.isCompleted ? PdfColors.green800 : PdfColors.orange800,
                        ),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Text('Category: ${goal.category}'),
                pw.Text('Priority: ${goal.priority}'),
                pw.Text('Deadline: ${dateFormat.format(goal.deadline)}'),
                pw.Text('Progress: ${goal.progress.toStringAsFixed(0)}%'),
                if (goal.description.isNotEmpty) ...[
                  pw.SizedBox(height: 5),
                  pw.Text(
                    goal.description,
                    style: const pw.TextStyle(color: PdfColors.grey600),
                  ),
                ],
                if (goal.milestones.isNotEmpty) ...[
                  pw.SizedBox(height: 10),
                  pw.Text(
                    'Milestones:',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  ...goal.milestones.map((m) => pw.Padding(
                    padding: const pw.EdgeInsets.only(left: 10, top: 2),
                    child: pw.Row(
                      children: [
                        pw.Text(m.isCompleted ? '✓ ' : '○ '),
                        pw.Expanded(child: pw.Text(m.title)),
                      ],
                    ),
                  )),
                ],
              ],
            ),
          )).toList(),
        ),
      );

      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
      final fileName = 'goals_report_$timestamp.pdf';
      final file = File('${directory.path}/$fileName');
      
      await file.writeAsBytes(await pdf.save());
      return file.path;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Goals report failed: $e');
      }
      return null;
    }
  }

  // Helper methods for PDF generation
  pw.Widget _buildSectionHeader(String title) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 15),
      decoration: const pw.BoxDecoration(
        color: PdfColors.indigo,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 20,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
      ),
    );
  }

  pw.Widget _buildStatRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 14)),
          pw.Text(
            value,
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildTableHeader(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  pw.Widget _buildTableCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(text, style: const pw.TextStyle(fontSize: 10)),
    );
  }
}
