import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/features/admin/data/models/admin_wallet_models.dart';
import 'package:loan_app/shared/services/api_service.dart';

class AdminWalletState {
  final bool isLoading;
  final String? error;
  final AdminWallet? wallet;
  final BorrowerBalance? borrowerBalance;
  final List<DepositTransaction>? depositHistory;

  AdminWalletState({
    this.isLoading = false,
    this.error,
    this.wallet,
    this.borrowerBalance,
    this.depositHistory,
  });

  AdminWalletState copyWith({
    bool? isLoading,
    String? error,
    AdminWallet? wallet,
    BorrowerBalance? borrowerBalance,
    List<DepositTransaction>? depositHistory,
  }) {
    return AdminWalletState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      wallet: wallet ?? this.wallet,
      borrowerBalance: borrowerBalance ?? this.borrowerBalance,
      depositHistory: depositHistory ?? this.depositHistory,
    );
  }
}

class AdminWalletNotifier extends Notifier<AdminWalletState> {
  DateTime? _lastBalanceFetch;
  DateTime? _lastDepositHistoryFetch;
  static const Duration _fetchCooldown = Duration(seconds: 30);

  @override
  AdminWalletState build() {
    Future.delayed(const Duration(milliseconds: 500), () {
      getWalletBalance();
    });
    return AdminWalletState();
  }

  Future<void> getWalletBalance({bool forceRefresh = false}) async {
    // Throttle requests
    final now = DateTime.now();
    if (!forceRefresh && 
        _lastBalanceFetch != null && 
        now.difference(_lastBalanceFetch!) < _fetchCooldown) {
      return; // Skip if called too soon
    }

    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.get('/admin/wallet/balance');
      
      if (response.data['success'] == true) {
        final wallet = AdminWallet.fromJson(response.data['data']);
        state = state.copyWith(
          isLoading: false,
          wallet: wallet,
        );
        _lastBalanceFetch = now; // Update timestamp
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.data['message'] ?? 'Failed to load wallet balance',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading wallet balance: $error',
      );
    }
  }

  Future<DepositResponse?> initiateDeposit({
    required String phoneNumber,
    required double amount,
    String? description,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.post(
        '/admin/wallet/deposit',
        data: {
          'phoneNumber': phoneNumber,
          'amount': amount,
          'description': description,
        },
      );
      
      if (response.data['success'] == true) {
        final depositResponse = DepositResponse.fromJson(response.data['data']);
        
        // Reload wallet balance
        await getWalletBalance(forceRefresh: true);
        
        state = state.copyWith(isLoading: false);
        return depositResponse;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.data['message'] ?? 'Failed to initiate deposit',
        );
        return null;
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error initiating deposit: $error',
      );
      return null;
    }
  }

  Future<void> getBorrowerBalance() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.get('/borrower/balance');
      
      if (response.data['success'] == true) {
        final balance = BorrowerBalance.fromJson(response.data['data']);
        state = state.copyWith(
          isLoading: false,
          borrowerBalance: balance,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.data['message'] ?? 'Failed to load borrower balance',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading borrower balance: $error',
      );
    }
  }

  Future<DisbursementAbility?> checkDisbursementAbility(String loanId, double amount) async {
    try {
      final response = await ApiService.get('/loans/$loanId/can-disburse');
      
      if (response.data['success'] == true) {
        return DisbursementAbility.fromJson(response.data['data']);
      }
      return null;
    } catch (error) {
      return null;
    }
  }

  Future<bool> disburseLoan(String loanId) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.post('/loans/$loanId/disburse');
      
      if (response.data['success'] == true) {
        // Reload wallet balance after disbursement
        await getWalletBalance(forceRefresh: true);
        
        state = state.copyWith(isLoading: false);
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.data['message'] ?? 'Failed to disburse loan',
        );
        return false;
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error disbursing loan: $error',
      );
      return false;
    }
  }

  Future<void> getDepositHistory({bool forceRefresh = false}) async {
    // Throttle requests
    final now = DateTime.now();
    if (!forceRefresh && 
        _lastDepositHistoryFetch != null && 
        now.difference(_lastDepositHistoryFetch!) < _fetchCooldown) {
      return; // Skip if called too soon
    }

    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.get('/admin/wallet/deposits');
      
      if (response.data['success'] == true) {
        final historyData = response.data['data'];
        if (historyData is Map<String, dynamic> && historyData.containsKey('deposits')) {
          final history = (historyData['deposits'] as List)
              .map((deposit) => DepositTransaction.fromJson(deposit))
              .toList();
          
          state = state.copyWith(
            isLoading: false,
            depositHistory: history,
          );
          _lastDepositHistoryFetch = now; // Update timestamp
        } else {
          state = state.copyWith(
            isLoading: false,
            depositHistory: [],
          );
        }
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.data['message'] ?? 'Failed to load deposit history',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading deposit history: $error',
      );
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

final adminWalletProvider = NotifierProvider<AdminWalletNotifier, AdminWalletState>(() {
  return AdminWalletNotifier();
});