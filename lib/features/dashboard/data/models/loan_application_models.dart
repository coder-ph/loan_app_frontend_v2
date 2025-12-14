class LoanApplicationRequest {
  final double amount;
  final String purpose;
  final int term;

  LoanApplicationRequest({
    required this.amount,
    required this.purpose,
    required this.term,
  });

  Map<String, dynamic> toJson() {
    return {
      'amount': amount,
      'purpose': purpose,
      'term': term,
    };
  }
}

class LoanApplicationResponse {
  final String id;
  final double amount;
  final String purpose;
  final int term;
  final String status;
  final double? proposedAmount;
  final String userId;
  final DateTime createdAt;
  final DateTime updatedAt;

  LoanApplicationResponse({
    required this.id,
    required this.amount,
    required this.purpose,
    required this.term,
    required this.status,
    this.proposedAmount,
    required this.userId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory LoanApplicationResponse.fromJson(Map<String, dynamic> json) {
    return LoanApplicationResponse(
      id: json['id'],
      amount: (json['amount'] ?? 0).toDouble(),
      purpose: json['purpose'] ?? '',
      term: json['term'] ?? 0,
      status: json['status'] ?? 'PENDING',
      proposedAmount: json['proposedAmount'] != null ? (json['proposedAmount'] as num).toDouble() : null,
      userId: json['userId'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
}