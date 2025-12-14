import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/features/loans_advanced/presentation/providers/provider_provider.dart';
import 'package:loan_app/features/loans_advanced/data/models/provider_models.dart';

class ProviderCommissionsScreen extends ConsumerStatefulWidget {
  const ProviderCommissionsScreen({super.key});

  @override
  ConsumerState<ProviderCommissionsScreen> createState() => _ProviderCommissionsScreenState();
}

class _ProviderCommissionsScreenState extends ConsumerState<ProviderCommissionsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(providerProvider.notifier).loadCommissions();
    });
  }

  void _refreshCommissions() {
    ref.read(providerProvider.notifier).loadCommissions();
  }

  @override
  Widget build(BuildContext context) {
    final providerState = ref.watch(providerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Commission History'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshCommissions,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: providerState.isLoading && providerState.commissions.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : providerState.commissions.isEmpty
              ? const Center(child: Text('No commission records found'))
              : ListView.builder(
                  itemCount: providerState.commissions.length,
                  itemBuilder: (context, index) {
                    final commission = providerState.commissions[index];
                    return CommissionListItem(commission: commission);
                  },
                ),
    );
  }
}

class CommissionListItem extends StatelessWidget {
  final CommissionRecord commission;

  const CommissionListItem({super.key, required this.commission});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: commission.statusColor.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.attach_money,
            color: commission.statusColor,
            size: 20,
          ),
        ),
        title: Text(commission.typeDisplay),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Earned: ${commission.formattedDate}'),
            Text('Loan ID: ${commission.loanId.substring(0, 8)}...'),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              commission.formattedAmount,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: commission.statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                commission.status,
                style: TextStyle(
                  color: commission.statusColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}