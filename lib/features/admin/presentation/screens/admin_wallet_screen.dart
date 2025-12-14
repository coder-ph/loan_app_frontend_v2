import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/admin/presentation/providers/admin_wallet_provider.dart';
import 'package:loan_app/features/admin/data/models/admin_wallet_models.dart';
import 'package:loan_app/core/utils/app_utils.dart';

class AdminWalletScreen extends ConsumerStatefulWidget {
  const AdminWalletScreen({super.key});

  @override
  ConsumerState<AdminWalletScreen> createState() => _AdminWalletScreenState();
}

class _AdminWalletScreenState extends ConsumerState<AdminWalletScreen> {
  final _phoneController = TextEditingController();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();

  @override
void initState() {
  super.initState();
  // Add delay to prevent concurrent requests
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    await Future.delayed(const Duration(milliseconds: 500)); // Stagger requests
    await ref.read(adminWalletProvider.notifier).getWalletBalance();
    await Future.delayed(const Duration(milliseconds: 300)); // Small delay
    await ref.read(adminWalletProvider.notifier).getDepositHistory();
  });
}

  @override
  void dispose() {
    _phoneController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _initiateDeposit() async {
    final phone = _phoneController.text.trim();
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;

    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter phone number')),
      );
      return;
    }

    if (amount < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Minimum deposit is Ksh 100')),
      );
      return;
    }

    final result = await ref.read(adminWalletProvider.notifier).initiateDeposit(
      phoneNumber: phone,
      amount: amount,
      description: _descriptionController.text.trim(),
    );

    if (result != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deposit initiated: ${result.message}')),
      );
      
      // Clear form
      _phoneController.clear();
      _amountController.clear();
      _descriptionController.clear();
    }
  }

  String _formatCurrency(double amount) {
    return AppUtils.formatCurrency(amount);
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final walletState = ref.watch(adminWalletProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Wallet'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(adminWalletProvider.notifier).getWalletBalance();
          await ref.read(adminWalletProvider.notifier).getDepositHistory();
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Wallet Balance Card
              Card(
                color: AppTheme.primaryColor.withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(
                        'Wallet Balance',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (walletState.wallet != null)
                        Text(
                          'Ksh ${walletState.wallet!.balance.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        )
                      else
                        const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildBalanceMetric(
                            'Total Deposited',
                            walletState.wallet?.totalDeposited ?? 0,
                          ),
                          _buildBalanceMetric(
                            'Total Disbursed',
                            walletState.wallet?.totalDisbursed ?? 0,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Deposit Form
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Deposit to Wallet',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _phoneController,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number',
                          hintText: '07XXXXXXXX or 2547XXXXXXXX',
                          prefixIcon: Icon(Icons.phone, color: AppTheme.primaryColor),
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _amountController,
                        decoration: const InputDecoration(
                          labelText: 'Amount (Ksh)',
                          hintText: '1000',
                          prefixIcon: Icon(Icons.attach_money, color: AppTheme.primaryColor),
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _descriptionController,
                        decoration: const InputDecoration(
                          labelText: 'Description (Optional)',
                          hintText: 'e.g., June funding',
                          prefixIcon: Icon(Icons.description, color: AppTheme.primaryColor),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 20),
                      PrimaryButton(
                        text: 'Deposit via MPesa',
                        onPressed: _initiateDeposit,
                        isLoading: walletState.isLoading, 
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Recent Deposits
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Recent Deposits',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.refresh, color: AppTheme.primaryColor),
                            onPressed: () =>
                                ref.read(adminWalletProvider.notifier).getDepositHistory(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (walletState.depositHistory != null &&
                          walletState.depositHistory!.isNotEmpty)
                        ...walletState.depositHistory!.map((deposit) => 
                          _buildDepositItem(deposit)
                        ).toList()
                      else
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Text('No deposits yet'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBalanceMetric(String label, double value) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Ksh ${value.toStringAsFixed(0)}',
          style: const TextStyle(
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildDepositItem(DepositTransaction deposit) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: deposit.status == 'COMPLETED'
              ? Colors.green.shade100
              : deposit.status == 'PENDING'
                  ? Colors.orange.shade100
                  : Colors.red.shade100,
          shape: BoxShape.circle,
        ),
        child: Icon(
          deposit.status == 'COMPLETED'
              ? Icons.check_circle
              : deposit.status == 'PENDING'
                  ? Icons.pending
                  : Icons.error,
          color: deposit.status == 'COMPLETED'
              ? Colors.green
              : deposit.status == 'PENDING'
                  ? Colors.orange
                  : Colors.red,
        ),
      ),
      title: Text(
        'Ksh ${deposit.amount.toStringAsFixed(0)}',
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        deposit.description ?? 'Deposit',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            _formatDate(deposit.createdAt),
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          Text(
            deposit.status,
            style: TextStyle(
              fontSize: 12,
              color: deposit.status == 'COMPLETED'
                  ? Colors.green
                  : deposit.status == 'PENDING'
                      ? Colors.orange
                      : Colors.red,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}