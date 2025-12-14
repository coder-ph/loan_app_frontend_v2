import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/admin/presentation/providers/admin_wallet_provider.dart';

class PendingDisbursementsScreen extends ConsumerStatefulWidget {
  const PendingDisbursementsScreen({super.key});

  @override
  ConsumerState<PendingDisbursementsScreen> createState() => _PendingDisbursementsScreenState();
}

class _PendingDisbursementsScreenState extends ConsumerState<PendingDisbursementsScreen> {
  @override
  void initState() {
    super.initState();
    // You'll need to add a method to fetch pending disbursements
    // For now, we'll use a placeholder
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pending Disbursements'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.pending_actions,
                size: 64,
                color: Colors.orange,
              ),
              SizedBox(height: 16),
              Text(
                'Pending Disbursements',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'This screen will show loans that are approved but not yet disbursed.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey,
                ),
              ),
              SizedBox(height: 24),
              Text(
                'To disburse loans, go to the Loan Applications screen and approve loans.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.go('/admin/applications');
        },
        icon: const Icon(Icons.list),
        label: const Text('View Applications'),
        backgroundColor: AppTheme.primaryColor,
      ),
    );
  }
}