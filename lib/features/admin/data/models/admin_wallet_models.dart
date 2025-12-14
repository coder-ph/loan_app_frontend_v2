import 'dart:convert';

class AdminWallet {
  final double balance;
  final double totalDeposited;
  final double totalDisbursed;
  final double availableBalance;
  final DateTime? lastUpdated;

  AdminWallet({
    required this.balance,
    required this.totalDeposited,
    required this.totalDisbursed,
    required this.availableBalance,
    this.lastUpdated,
  });

  factory AdminWallet.fromJson(Map<String, dynamic> json) {
    return AdminWallet(
      balance: (json['balance'] as num).toDouble(),
      totalDeposited: (json['totalDeposited'] as num).toDouble(),
      totalDisbursed: (json['totalDisbursed'] as num).toDouble(),
      availableBalance: (json['availableBalance'] as num).toDouble(),
      lastUpdated: json['lastUpdated'] != null 
        ? DateTime.parse(json['lastUpdated'])
        : null,
    );
  }
}

class DepositRequest {
  final String phoneNumber;
  final double amount;
  final String? description;

  DepositRequest({
    required this.phoneNumber,
    required this.amount,
    this.description,
  });

  Map<String, dynamic> toJson() {
    return {
      'phoneNumber': phoneNumber,
      'amount': amount,
      'description': description,
    };
  }
}

class DepositResponse {
  final String transactionId;
  final String checkoutRequestId;
  final String message;

  DepositResponse({
    required this.transactionId,
    required this.checkoutRequestId,
    required this.message,
  });

  factory DepositResponse.fromJson(Map<String, dynamic> json) {
    return DepositResponse(
      transactionId: json['transactionId'] ?? '',
      checkoutRequestId: json['checkoutRequestId'] ?? '',
      message: json['message'] ?? '',
    );
  }
}

class BorrowerBalance {
  final double availableBalance;
  final double totalBorrowed;
  final double totalRepaid;
  final int activeLoans;
  final List<LoanBalance> loans;

  BorrowerBalance({
    required this.availableBalance,
    required this.totalBorrowed,
    required this.totalRepaid,
    required this.activeLoans,
    required this.loans,
  });

  factory BorrowerBalance.fromJson(Map<String, dynamic> json) {
    return BorrowerBalance(
      availableBalance: (json['availableBalance'] as num).toDouble(),
      totalBorrowed: (json['totalBorrowed'] as num).toDouble(),
      totalRepaid: (json['totalRepaid'] as num).toDouble(),
      activeLoans: json['activeLoans'] ?? 0,
      loans: (json['loans'] as List)
          .map((loan) => LoanBalance.fromJson(loan))
          .toList(),
    );
  }
}

class LoanBalance {
  final String id;
  final double principalAmount;
  final double amountPaid;
  final double remainingBalance;
  final DateTime? disbursedAt;
  final String status;

  LoanBalance({
    required this.id,
    required this.principalAmount,
    required this.amountPaid,
    required this.remainingBalance,
    this.disbursedAt,
    required this.status,
  });

  factory LoanBalance.fromJson(Map<String, dynamic> json) {
    return LoanBalance(
      id: json['id'] ?? '',
      principalAmount: (json['principalAmount'] as num).toDouble(),
      amountPaid: (json['amountPaid'] as num).toDouble(),
      remainingBalance: (json['remainingBalance'] as num).toDouble(),
      disbursedAt: json['disbursedAt'] != null
        ? DateTime.parse(json['disbursedAt'])
        : null,
      status: json['status'] ?? 'PENDING',
    );
  }
}

class DisbursementAbility {
  final bool canDisburse;
  final double availableBalance;
  final double requiredAmount;
  final double? difference;

  DisbursementAbility({
    required this.canDisburse,
    required this.availableBalance,
    required this.requiredAmount,
    this.difference,
  });

  factory DisbursementAbility.fromJson(Map<String, dynamic> json) {
    return DisbursementAbility(
      canDisburse: json['canDisburse'] ?? false,
      availableBalance: (json['availableBalance'] as num).toDouble(),
      requiredAmount: (json['requiredAmount'] as num).toDouble(),
      difference: json['difference'] != null 
        ? (json['difference'] as num).toDouble()
        : null,
    );
  }
}

class DepositTransaction {
  final String id;
  final double amount;
  final String type;
  final String status;
  final String? description;
  final DateTime createdAt;
  final DateTime updatedAt;

  DepositTransaction({
    required this.id,
    required this.amount,
    required this.type,
    required this.status,
    this.description,
    required this.createdAt,
    required this.updatedAt,
  });

  factory DepositTransaction.fromJson(Map<String, dynamic> json) {
    return DepositTransaction(
      id: json['id'] ?? '',
      amount: (json['amount'] as num).toDouble(),
      type: json['type'] ?? '',
      status: json['status'] ?? '',
      description: json['description'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
}