import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/features/loans/presentation/providers/application_history_provider.dart';
import 'package:loan_app/features/loans/data/models/application_history_models.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';

class MyApplicationsScreen extends ConsumerStatefulWidget {
  const MyApplicationsScreen({super.key});

  @override
  ConsumerState<MyApplicationsScreen> createState() => _MyApplicationsScreenState();
}

class _MyApplicationsScreenState extends ConsumerState<MyApplicationsScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    // Load applications when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(applicationHistoryProvider.notifier).loadApplications();
    });

    // Setup scroll listener for pagination
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels == _scrollController.position.maxScrollExtent) {
      _loadMoreApplications();
    }
  }

  Future<void> _loadMoreApplications() async {
    if (!_isLoadingMore && ref.read(applicationHistoryProvider).pagination?.hasNext == true) {
      setState(() {
        _isLoadingMore = true;
      });
      
      await ref.read(applicationHistoryProvider.notifier).loadNextPage();
      
      setState(() {
        _isLoadingMore = false;
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final applicationState = ref.watch(applicationHistoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Applications'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          // Filter button
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showFilterDialog(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Stats Summary
          if (applicationState.applications.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade300),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem('Total', applicationState.pagination?.totalApplications ?? 0),
                  _buildStatItem('Pending', applicationState.applications.where((app) => app.status == 'PENDING').length),
                  _buildStatItem('Approved', applicationState.applications.where((app) => app.status == 'APPROVED').length),
                  _buildStatItem('Rejected', applicationState.applications.where((app) => app.status == 'REJECTED').length),
                ],
              ),
            ),

          // Applications List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(applicationHistoryProvider.notifier).refreshApplications(),
              child: _buildApplicationsList(applicationState),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          context.push('/apply-loan');
        },
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildStatItem(String label, int count) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildApplicationsList(ApplicationHistoryState state) {
    if (state.isLoading && state.applications.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null && state.applications.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              state.error!,
              style: TextStyle(color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => ref.read(applicationHistoryProvider.notifier).refreshApplications(),
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    if (state.applications.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.description, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text(
              'No applications found',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            const Text(
              'Start by applying for your first loan',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                context.push('/apply-loan');
              },
              child: const Text('Apply for Loan'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: state.applications.length + (_isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == state.applications.length) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(),
            ),
          );
        }
        
        final application = state.applications[index];
        return _buildApplicationCard(context, application);
      },
    );
  }

  Widget _buildApplicationCard(BuildContext context, LoanApplication application) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(
          application.statusIcon,
          color: application.statusColor,
          size: 32,
        ),
        title: Text(
          application.formattedAmount,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              application.purpose,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              '${application.formattedTerm} • ${application.formattedDate}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: application.statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: application.statusColor),
          ),
          child: Text(
            application.statusDisplay,
            style: TextStyle(
              color: application.statusColor,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        onTap: () {
          context.push('/application-details', extra: application);
        },
      ),
    );
  }

  void _showFilterDialog(BuildContext context) {
    final List<String> filterOptions = [
      'ALL',
      'PENDING',
      'APPROVED',
      'REJECTED',
      'AMENDED',
    ];

    final Map<String, String> filterLabels = {
      'ALL': 'All Applications',
      'PENDING': 'Pending',
      'APPROVED': 'Approved',
      'REJECTED': 'Rejected',
      'AMENDED': 'Amended',
    };

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Filter Applications'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: filterOptions.map((status) {
              return RadioListTile<String>(
                title: Text(filterLabels[status]!),
                value: status,
                groupValue: ref.read(applicationHistoryProvider).filterStatus ?? 'ALL',
                onChanged: (value) {
                  Navigator.of(context).pop();
                  if (value == 'ALL') {
                    ref.read(applicationHistoryProvider.notifier).setFilter(null);
                  } else {
                    ref.read(applicationHistoryProvider.notifier).setFilter(value);
                  }
                },
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }
}