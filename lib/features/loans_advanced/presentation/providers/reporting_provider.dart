import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:loan_app/features/loans_advanced/data/models/reporting_models.dart';
import 'package:loan_app/shared/services/api_service.dart';
import 'package:loan_app/core/utils/audit_logger.dart';

class ReportingState {
  final bool isLoading;
  final String? error;
  final FinancialReportSummary? financialSummary; 
  final ReportAnalyticsData? analyticsData; 
  final List<ReportTransaction> transactions; 
  final ReportFilter currentFilter;
  final int totalTransactions;
  final int currentPage;
  final int totalPages;
  final bool hasMoreTransactions;
  final bool isExporting;
  final double? exportProgress;
  final String? exportStatus;

  ReportingState({
    this.isLoading = false,
    this.error,
    this.financialSummary,
    this.analyticsData,
    this.transactions = const [],
    required this.currentFilter,
    this.totalTransactions = 0,
    this.currentPage = 1,
    this.totalPages = 1,
    this.hasMoreTransactions = true,
    this.isExporting = false,
    this.exportProgress,
    this.exportStatus,
  });

  ReportingState copyWith({
    bool? isLoading,
    String? error,
    FinancialReportSummary? financialSummary, 
    ReportAnalyticsData? analyticsData, 
    List<ReportTransaction>? transactions, 
    ReportFilter? currentFilter,
    int? totalTransactions,
    int? currentPage,
    int? totalPages,
    bool? hasMoreTransactions,
    bool? isExporting,
    double? exportProgress,
    String? exportStatus,
  }) {
    return ReportingState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      financialSummary: financialSummary ?? this.financialSummary,
      analyticsData: analyticsData ?? this.analyticsData,
      transactions: transactions ?? this.transactions,
      currentFilter: currentFilter ?? this.currentFilter,
      totalTransactions: totalTransactions ?? this.totalTransactions,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      hasMoreTransactions: hasMoreTransactions ?? this.hasMoreTransactions,
      isExporting: isExporting ?? this.isExporting,
      exportProgress: exportProgress ?? this.exportProgress,
      exportStatus: exportStatus ?? this.exportStatus,
    );
  }
}

class ReportingNotifier extends Notifier<ReportingState> {
  @override
  ReportingState build() {
    return ReportingState(
      currentFilter: ReportFilter(),
    );
  }

  Future<void> loadFinancialSummary() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.get('/reports/financial-summary');
      
      if (response.data['success'] == true) {
        final summary = FinancialReportSummary.fromJson(response.data['data']); 
        state = state.copyWith(
          isLoading: false,
          financialSummary: summary,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load financial summary',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading financial summary: $error',
      );
    }
  }

  Future<void> loadAnalyticsData() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.get('/reports/analytics');
      
      if (response.data['success'] == true) {
        final analytics = ReportAnalyticsData.fromJson(response.data['data']);
        state = state.copyWith(
          isLoading: false,
          analyticsData: analytics,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load analytics data',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading analytics data: $error',
      );
    }
  }

  Future<void> loadTransactions({ReportFilter? filter, int page = 1}) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final currentFilter = filter ?? state.currentFilter;
      final params = currentFilter.copyWith(page: page).toJson();
      
      final response = await ApiService.get('/reports/transactions', queryParameters: params, );
      
      if (response.data['success'] == true) {
        final reportResponse = ReportResponse.fromJson(response.data['data']);
        
        state = state.copyWith(
          isLoading: false,
          transactions: page == 1 
              ? reportResponse.transactions 
              : [...state.transactions, ...reportResponse.transactions],
          currentFilter: currentFilter,
          totalTransactions: reportResponse.totalTransactions,
          currentPage: reportResponse.currentPage,
          totalPages: reportResponse.totalPages,
          hasMoreTransactions: reportResponse.hasNext,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load transactions',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading transactions: $error',
      );
    }
  }

  Future<void> updateFilter(ReportFilter newFilter) async {
    await loadTransactions(filter: newFilter);
  }

  Future<bool> exportReport(ExportRequest request) async {
    state = state.copyWith(
      isExporting: true, 
      error: null,
      exportProgress: 0.0,
      exportStatus: 'Generating report...',
    );
    
    try {
      final response = await ApiService.post(
        '/reports/export',
        data: request.toJson(),
      );
      
      if (response.data['success'] == true) {
        final exportResponse = ExportResponse.fromJson(response.data['data']);
        
        // Log export generation
        await AuditLogger.logSecurityEvent(
          eventType: 'REPORT_EXPORT_GENERATED',
          description: 'Generated ${request.format} report: ${exportResponse.fileName}',
          metadata: {
            'format': request.format,
            'fileName': exportResponse.fileName,
            'fileSize': exportResponse.fileSize,
          },
        );
        
        // For now, we'll return success and let the UI handle the download
        // In a production app, you would implement the actual file download here
        state = state.copyWith(
          isExporting: false,
          exportProgress: 1.0,
          exportStatus: 'Report generated successfully!',
        );
        
        return true;
      } else {
        state = state.copyWith(
          isExporting: false,
          error: response.data['message'] ?? 'Failed to export report',
        );
        return false;
      }
    } catch (error) {
      state = state.copyWith(
        isExporting: false,
        error: 'Error exporting report: $error',
      );
      return false;
    }
  }

  Future<bool> exportToCsv(List<ReportTransaction> transactions, String fileName) async {
    state = state.copyWith(isExporting: true, error: null);
    
    try {
      // Create CSV content
      final csvContent = StringBuffer();
      
      // Add headers
      csvContent.writeln('Date,Type,Amount,Description,Status,Reference');
      
      // Add data rows
      for (final transaction in transactions) {
        csvContent.writeln(''
          '"${transaction.formattedDate}",'
          '"${transaction.typeDisplay}",'
          '"${transaction.formattedAmount}",'
          '"${transaction.description}",'
          '"${transaction.status}",'
          '"${transaction.reference ?? ''}"'
        );
      }
      
      // Save to file
      final Directory? downloadsDirectory = await getDownloadsDirectory();
      if (downloadsDirectory == null) {
        throw Exception('Could not access downloads directory');
      }
      
      final String filePath = '${downloadsDirectory.path}/$fileName.csv';
      final File file = File(filePath);
      await file.writeAsString(csvContent.toString());
      
      // In a production app, you would open the file here
      // For now, we'll just save it
      
      state = state.copyWith(isExporting: false);
      
      // Log CSV export
      await AuditLogger.logSecurityEvent(
        eventType: 'CSV_REPORT_EXPORTED',
        description: 'Exported CSV report: $fileName',
        metadata: {
          'fileName': fileName,
          'transactionCount': transactions.length,
          'filePath': filePath,
        },
      );
      
      return true;
    } catch (error) {
      state = state.copyWith(
        isExporting: false,
        error: 'Error exporting to CSV: $error',
      );
      return false;
    }
  }

  Future<bool> generateQuickReport(ReportFilter filter, String format) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final request = ExportRequest(
        format: format,
        filter: filter,
        columns: ['date', 'type', 'amount', 'description', 'status'],
        includeCharts: false,
      );
      
      return await exportReport(request);
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error generating quick report: $error',
      );
      return false;
    }
  }

  void clearExportProgress() {
    state = state.copyWith(
      exportProgress: null,
      exportStatus: null,
    );
  }

  Future<void> refreshAllData() async {
    await Future.wait([
      loadFinancialSummary(),
      loadAnalyticsData(),
      loadTransactions(),
    ]);
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  void resetFilters() {
    final newFilter = ReportFilter();
    loadTransactions(filter: newFilter);
  }
}

final reportingProvider = NotifierProvider<ReportingNotifier, ReportingState>(() {
  return ReportingNotifier();
});