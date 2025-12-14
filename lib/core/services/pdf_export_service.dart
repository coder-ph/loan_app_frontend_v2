import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';

class PDFExportService {
  static Future<File> generateLoanApplicationsPDF(
    List<LoanApplication> applications, {
    String? filterStatus,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          _buildHeader(filterStatus),
          pw.SizedBox(height: 20),
          _buildApplicationsTable(applications),
          pw.SizedBox(height: 20),
          _buildFooter(applications.length),
        ],
      ),
    );

    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/loan_applications_${DateTime.now().millisecondsSinceEpoch}.pdf');
    await file.writeAsBytes(await pdf.save());
    
    return file;
  }

  static pw.Widget _buildHeader(String? filterStatus) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'LOAN APPLICATIONS REPORT',
          style: pw.TextStyle(
            fontSize: 24,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Text(
          'Generated: ${DateTime.now().toString()}',
          style: pw.TextStyle(fontSize: 12),
        ),
        if (filterStatus != null && filterStatus != 'PENDING')
          pw.Text(
            'Filter: $filterStatus',
            style: pw.TextStyle(fontSize: 12),
          ),
        pw.Divider(thickness: 2),
      ],
    );
  }

  static pw.Widget _buildApplicationsTable(List<LoanApplication> applications) {
    return pw.Table(
      border: pw.TableBorder.all(),
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColors.grey300),
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text('ID', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text('Applicant', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text('Amount', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text('Term', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text('Purpose', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text('Status', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text('Applied Date', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ),
          ],
        ),
        for (final app in applications)
          pw.TableRow(
            children: [
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text(app.id.substring(0, 8)),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text(app.applicantName ?? 'N/A'),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text('KSh ${app.amount.toStringAsFixed(0)}'),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text('${app.term} months'),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text(app.purpose.length > 30 ? '${app.purpose.substring(0, 30)}...' : app.purpose),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text(app.statusDisplay),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text(app.formattedDate),
              ),
            ],
          ),
      ],
    );
  }

  static pw.Widget _buildFooter(int totalApplications) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      child: pw.Text(
        'Total Applications: $totalApplications',
        style: pw.TextStyle(
          fontSize: 14,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }
}