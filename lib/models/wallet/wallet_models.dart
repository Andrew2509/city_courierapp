import 'dart:convert';

class WalletApiException implements Exception {
  final String message;
  final String? errorCode;
  final int? statusCode;

  const WalletApiException(
    this.message, {
    this.errorCode,
    this.statusCode,
  });

  @override
  String toString() => message;
}

class CustomerWalletSummary {
  final int walletId;
  final String walletType;
  final String currency;
  final String status;
  final bool isFrozen;
  final String? freezeReason;
  final int availableBalance;
  final int pendingBalance;
  final int reservedBalance;
  final int totalBalance;
  final int totalWithdrawn;
  final int totalCredited;
  final int totalDebited;
  final String mode;
  final bool isSandboxOrDemo;
  final String activePaymentProvider;
  final bool topupProviderEnabled;
  final bool withdrawalProviderEnabled;
  final bool withdrawalEnabled;
  final String? withdrawalBlockedReason;
  final int withdrawalMinIdr;
  final int withdrawalMaxIdr;
  final int withdrawalFeeIdr;
  final int topupMinIdr;
  final int topupMaxIdr;
  final bool hasTransactionPin;
  final bool biometricEnabled;
  final bool requiresOtpForDestinationChange;

  int get effectiveTotalBalance =>
      totalBalance > 0 ? totalBalance : (availableBalance + reservedBalance);

  const CustomerWalletSummary({
    required this.walletId,
    required this.walletType,
    required this.currency,
    required this.status,
    required this.isFrozen,
    this.freezeReason,
    required this.availableBalance,
    required this.pendingBalance,
    required this.reservedBalance,
    this.totalBalance = 0,
    this.totalWithdrawn = 0,
    required this.totalCredited,
    required this.totalDebited,
    required this.mode,
    required this.isSandboxOrDemo,
    required this.activePaymentProvider,
    this.topupProviderEnabled = true,
    this.withdrawalProviderEnabled = true,
    required this.withdrawalEnabled,
    this.withdrawalBlockedReason,
    required this.withdrawalMinIdr,
    required this.withdrawalMaxIdr,
    this.withdrawalFeeIdr = 0,
    required this.topupMinIdr,
    required this.topupMaxIdr,
    this.hasTransactionPin = false,
    this.biometricEnabled = false,
    this.requiresOtpForDestinationChange = false,
  });

  factory CustomerWalletSummary.fromJson(Map<String, dynamic> json) {
    final wd = (json['withdrawal_policy'] as Map?)?.cast<String, dynamic>() ?? {};
    final topup = (json['topup_policy'] as Map?)?.cast<String, dynamic>() ?? {};
    final security = (json['security'] as Map?)?.cast<String, dynamic>() ?? {};
    final avail = _asInt(json['available_balance']);
    final reserved = _asInt(json['reserved_balance']);
    return CustomerWalletSummary(
      walletId: _asInt(json['wallet_id']),
      walletType: (json['wallet_type'] ?? 'customer').toString(),
      currency: (json['currency'] ?? 'IDR').toString(),
      status: (json['status'] ?? 'active').toString(),
      isFrozen: json['is_frozen'] == true,
      freezeReason: json['freeze_reason']?.toString(),
      availableBalance: avail,
      pendingBalance: _asInt(json['pending_balance']),
      reservedBalance: reserved,
      totalBalance: _asInt(json['total_balance'], fallback: avail + reserved),
      totalWithdrawn: _asInt(json['total_withdrawn']),
      totalCredited: _asInt(json['total_credited']),
      totalDebited: _asInt(json['total_debited']),
      mode: (json['mode'] ?? 'sandbox').toString(),
      isSandboxOrDemo: json['is_sandbox_or_demo'] != false,
      activePaymentProvider: (json['active_payment_provider'] ?? 'mock').toString(),
      topupProviderEnabled: json['topup_provider_enabled'] != false,
      withdrawalProviderEnabled: wd['provider_enabled'] != false,
      withdrawalEnabled: wd['enabled'] == true,
      withdrawalBlockedReason: wd['blocked_reason']?.toString(),
      withdrawalMinIdr: _asInt(wd['min_amount_idr'], fallback: 10000),
      withdrawalMaxIdr: _asInt(wd['max_amount_idr'], fallback: 5000000),
      withdrawalFeeIdr: _asInt(wd['fee_idr'], fallback: 0),
      topupMinIdr: _asInt(topup['min_amount_idr'], fallback: 10000),
      topupMaxIdr: _asInt(topup['max_amount_idr'], fallback: 10000000),
      hasTransactionPin: security['has_transaction_pin'] == true,
      biometricEnabled: security['biometric_enabled'] == true,
      requiresOtpForDestinationChange:
          security['requires_otp_for_destination_change'] == true,
    );
  }
}

class WalletTransactionV1 {
  final int id;
  final String type;
  final String direction;
  final int amount;
  final int signedAmount;
  final int? balanceAfter;
  final String status;
  final String? referenceId;
  final String description;
  final String mode;
  final Map<String, dynamic> metadata;
  final DateTime? createdAt;

  const WalletTransactionV1({
    required this.id,
    required this.type,
    required this.direction,
    required this.amount,
    required this.signedAmount,
    this.balanceAfter,
    required this.status,
    this.referenceId,
    required this.description,
    required this.mode,
    required this.metadata,
    this.createdAt,
  });

  bool get isCredit => direction == 'credit' || signedAmount >= 0;

  factory WalletTransactionV1.fromJson(Map<String, dynamic> json) {
    final amountVal = _asInt(json['amount']);
    final direction = (json['direction'] ?? (amountVal >= 0 ? 'credit' : 'debit')).toString();
    final absAmount = amountVal.abs();
    final signedVal = json['signed_amount'] != null
        ? _asInt(json['signed_amount'])
        : (direction.toLowerCase() == 'debit' ? -absAmount : absAmount);

    Map<String, dynamic> parsedMetadata = const {};
    final rawMeta = json['metadata'];
    if (rawMeta is Map) {
      parsedMetadata = Map<String, dynamic>.from(rawMeta);
    } else if (rawMeta is String && rawMeta.trim().startsWith('{')) {
      try {
        final decoded = jsonDecode(rawMeta);
        if (decoded is Map) {
          parsedMetadata = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    return WalletTransactionV1(
      id: _asInt(json['id']),
      type: (json['type'] ?? '').toString(),
      direction: direction,
      amount: absAmount,
      signedAmount: signedVal,
      balanceAfter: json['balance_after'] != null ? _asInt(json['balance_after']) : null,
      status: (json['status'] ?? 'completed').toString(),
      referenceId: (json['reference_id'] ?? json['reference'])?.toString(),
      description: (json['description'] ?? '').toString(),
      mode: (json['mode'] ?? 'sandbox').toString(),
      metadata: parsedMetadata,
      createdAt: _parseDate(json['created_at']),
    );
  }
}

class TopupMethodOption {
  final String paymentType;
  final String channelCode;
  final String label;
  final int feeIdr;

  const TopupMethodOption({
    required this.paymentType,
    required this.channelCode,
    required this.label,
    required this.feeIdr,
  });

  factory TopupMethodOption.fromJson(Map<String, dynamic> json) {
    return TopupMethodOption(
      paymentType: (json['payment_type'] ?? 'va').toString(),
      channelCode: (json['channel_code'] ?? '').toString(),
      label: (json['label'] ?? json['channel_code'] ?? '').toString(),
      feeIdr: _asInt(json['fee_idr']),
    );
  }
}

class TopupMethodsBundle {
  final String mode;
  final String activeProvider;
  final bool providerEnabled;
  final String? disabledReason;
  final bool isSimulated;
  final int minAmountIdr;
  final int maxAmountIdr;
  final List<TopupMethodOption> methods;

  const TopupMethodsBundle({
    required this.mode,
    required this.activeProvider,
    this.providerEnabled = true,
    this.disabledReason,
    required this.isSimulated,
    required this.minAmountIdr,
    required this.maxAmountIdr,
    required this.methods,
  });

  factory TopupMethodsBundle.fromJson(Map<String, dynamic> json) {
    final list = (json['methods'] as List? ?? [])
        .whereType<Map>()
        .map((m) => TopupMethodOption.fromJson(Map<String, dynamic>.from(m)))
        .toList();
    final providerEnabled = json['provider_enabled'] != false;
    return TopupMethodsBundle(
      mode: (json['mode'] ?? 'sandbox').toString(),
      activeProvider: (json['active_provider'] ?? 'mock').toString(),
      providerEnabled: providerEnabled,
      disabledReason: json['disabled_reason']?.toString(),
      isSimulated: json['is_simulated'] == true,
      minAmountIdr: _asInt(json['min_amount_idr'], fallback: 10000),
      maxAmountIdr: _asInt(json['max_amount_idr'], fallback: 10000000),
      methods: providerEnabled ? list : const [],
    );
  }
}

class TopupTransactionV1 {
  final int id;
  final String reference;
  final String provider;
  final String mode;
  final bool isSimulated;
  final String paymentType;
  final String channelCode;
  final int amount;
  final int fee;
  final int netAmount;
  final String status;
  final String? providerReference;
  final String? vaNumber;
  final String? qrString;
  final String? paymentUrl;
  final List<String> instructions;
  final DateTime? expiredAt;
  final DateTime? paidAt;
  final DateTime? settledAt;
  final String? failureReason;
  final DateTime? createdAt;

  const TopupTransactionV1({
    required this.id,
    required this.reference,
    required this.provider,
    required this.mode,
    required this.isSimulated,
    required this.paymentType,
    required this.channelCode,
    required this.amount,
    required this.fee,
    required this.netAmount,
    required this.status,
    this.providerReference,
    this.vaNumber,
    this.qrString,
    this.paymentUrl,
    required this.instructions,
    this.expiredAt,
    this.paidAt,
    this.settledAt,
    this.failureReason,
    this.createdAt,
  });

  bool get isSettled => status == 'settled' || status == 'paid';

  factory TopupTransactionV1.fromJson(Map<String, dynamic> json) {
    return TopupTransactionV1(
      id: _asInt(json['id']),
      reference: (json['reference'] ?? '').toString(),
      provider: (json['provider'] ?? 'mock').toString(),
      mode: (json['mode'] ?? 'sandbox').toString(),
      isSimulated: json['is_simulated'] == true,
      paymentType: (json['payment_type'] ?? 'va').toString(),
      channelCode: (json['channel_code'] ?? '').toString(),
      amount: _asInt(json['amount']),
      fee: _asInt(json['fee']),
      netAmount: _asInt(json['net_amount']),
      status: (json['status'] ?? 'pending').toString(),
      providerReference: json['provider_reference']?.toString(),
      vaNumber: json['va_number']?.toString(),
      qrString: json['qr_string']?.toString(),
      paymentUrl: json['payment_url']?.toString(),
      instructions: (json['instructions'] as List? ?? []).map((e) => e.toString()).toList(),
      expiredAt: _parseDate(json['expired_at']),
      paidAt: _parseDate(json['paid_at']),
      settledAt: _parseDate(json['settled_at']),
      failureReason: json['failure_reason']?.toString(),
      createdAt: _parseDate(json['created_at']),
    );
  }
}

class PayoutDestinationV1 {
  final int id;
  final String ownerType;
  final String destinationType;
  final String channelCode;
  final String channelName;
  final String accountNumberMasked;
  final String accountHolderName;
  final bool isVerified;
  final String verificationStatus;
  final bool isDefault;
  final bool isActive;

  const PayoutDestinationV1({
    required this.id,
    required this.ownerType,
    required this.destinationType,
    required this.channelCode,
    required this.channelName,
    required this.accountNumberMasked,
    required this.accountHolderName,
    required this.isVerified,
    required this.verificationStatus,
    required this.isDefault,
    required this.isActive,
  });

  factory PayoutDestinationV1.fromJson(Map<String, dynamic> json) {
    final verified = json['is_verified'] == true;
    final rawStatus = (json['verification_status'] ??
            (verified ? 'auto_verified' : 'unverified'))
        .toString();
    return PayoutDestinationV1(
      id: _asInt(json['id']),
      ownerType: (json['owner_type'] ?? 'customer').toString(),
      destinationType: (json['destination_type'] ?? 'bank').toString(),
      channelCode: (json['channel_code'] ?? '').toString(),
      channelName: (json['channel_name'] ?? '').toString(),
      accountNumberMasked: (json['account_number_masked'] ?? '').toString(),
      accountHolderName: (json['account_holder_name'] ?? '').toString(),
      isVerified: verified,
      verificationStatus: rawStatus,
      isDefault: json['is_default'] == true,
      isActive: json['is_active'] != false,
    );
  }

  String get normalizedVerificationStatus {
    final lower = verificationStatus.toLowerCase();
    if (lower == 'auto_verified' || lower == 'verified') {
      return 'auto_verified';
    }
    if (lower == 'verification_failed' || lower == 'failed') {
      return 'verification_failed';
    }
    if (lower == 'unavailable' || lower == 'provider_disabled') {
      return 'unavailable';
    }
    return isVerified ? 'auto_verified' : 'unverified';
  }

  bool get isAutoVerified => normalizedVerificationStatus == 'auto_verified';
}

class PayoutTransactionV1 {
  final int id;
  final String reference;
  final String ownerType;
  final String payoutType;
  final String provider;
  final String mode;
  final bool isSimulated;
  final String channelCode;
  final String accountNumberMasked;
  final String accountHolderName;
  final int amount;
  final int fee;
  final int netAmount;
  final String status;
  final String statusCode;
  final String statusLabel;
  final bool requiresAction;
  final String? providerReference;
  final String? estimatedArrivalTime;
  final String? failureCode;
  final String? failureReason;
  final List<Map<String, dynamic>> statusHistory;
  final DateTime? scheduledAt;
  final DateTime? submittedAt;
  final DateTime? completedAt;
  final DateTime? failedAt;
  final DateTime? createdAt;

  const PayoutTransactionV1({
    required this.id,
    required this.reference,
    required this.ownerType,
    required this.payoutType,
    required this.provider,
    required this.mode,
    required this.isSimulated,
    required this.channelCode,
    required this.accountNumberMasked,
    required this.accountHolderName,
    required this.amount,
    required this.fee,
    required this.netAmount,
    required this.status,
    this.statusCode = '',
    this.statusLabel = '',
    this.requiresAction = false,
    this.providerReference,
    this.estimatedArrivalTime,
    this.failureCode,
    this.failureReason,
    required this.statusHistory,
    this.scheduledAt,
    this.submittedAt,
    this.completedAt,
    this.failedAt,
    this.createdAt,
  });

  factory PayoutTransactionV1.fromJson(Map<String, dynamic> json) {
    final status = (json['status'] ?? 'pending').toString();
    return PayoutTransactionV1(
      id: _asInt(json['id']),
      reference: (json['reference'] ?? '').toString(),
      ownerType: (json['owner_type'] ?? 'courier').toString(),
      payoutType: (json['payout_type'] ?? 'courier_auto_payout').toString(),
      provider: (json['provider'] ?? 'mock').toString(),
      mode: (json['mode'] ?? 'sandbox').toString(),
      isSimulated: json['is_simulated'] == true,
      channelCode: (json['channel_code'] ?? '').toString(),
      accountNumberMasked: (json['account_number_masked'] ?? '').toString(),
      accountHolderName: (json['account_holder_name'] ?? '').toString(),
      amount: _asInt(json['amount']),
      fee: _asInt(json['fee']),
      netAmount: _asInt(json['net_amount']),
      status: status,
      statusCode: (json['status_code'] ?? status.toUpperCase()).toString(),
      statusLabel: (json['status_label'] ?? '').toString(),
      requiresAction: json['requires_action'] == true,
      providerReference:
          (json['provider_reference'] ?? json['xendit_reference_id'])?.toString(),
      estimatedArrivalTime: json['estimated_arrival_time']?.toString(),
      failureCode: json['failure_code']?.toString(),
      failureReason: json['failure_reason']?.toString(),
      statusHistory: (json['status_history'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
      scheduledAt: _parseDate(json['scheduled_at']),
      submittedAt: _parseDate(json['submitted_at']),
      completedAt: _parseDate(json['completed_at']),
      failedAt: _parseDate(json['failed_at']),
      createdAt: _parseDate(json['created_at']),
    );
  }
}

class CustomerWalletNotificationItem {
  final String id;
  final int? payoutId;
  final String? reference;
  final String type;
  final String level;
  final String status;
  final String title;
  final String message;
  final DateTime? createdAt;

  const CustomerWalletNotificationItem({
    required this.id,
    this.payoutId,
    this.reference,
    required this.type,
    required this.level,
    required this.status,
    required this.title,
    required this.message,
    this.createdAt,
  });

  factory CustomerWalletNotificationItem.fromJson(Map<String, dynamic> json) {
    return CustomerWalletNotificationItem(
      id: (json['id'] ?? '').toString(),
      payoutId: json['payout_id'] is num ? (json['payout_id'] as num).toInt() : null,
      reference: json['reference']?.toString(),
      type: (json['type'] ?? 'info').toString(),
      level: (json['level'] ?? 'info').toString(),
      status: (json['status'] ?? 'info').toString(),
      title: (json['title'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
      createdAt: _parseDate(json['created_at']),
    );
  }
}

class EligibleRefundShipment {
  final int id;
  final String shipmentNumber;
  final String status;
  final int totalCost;

  const EligibleRefundShipment({
    required this.id,
    required this.shipmentNumber,
    required this.status,
    required this.totalCost,
  });

  factory EligibleRefundShipment.fromJson(Map<String, dynamic> json) {
    return EligibleRefundShipment(
      id: _asInt(json['id']),
      shipmentNumber: (json['shipment_number'] ?? '#${json['id']}').toString(),
      status: (json['status'] ?? '').toString(),
      totalCost: _asInt(json['total_cost']),
    );
  }
}

class RefundTransactionV1 {
  final int id;
  final String reference;
  final int? shipmentId;
  final int amount;
  final String reason;
  final String status;
  final String refundMethod;
  final String mode;
  final String? reviewNotes;
  final DateTime? processedAt;
  final DateTime? createdAt;

  const RefundTransactionV1({
    required this.id,
    required this.reference,
    this.shipmentId,
    required this.amount,
    required this.reason,
    required this.status,
    required this.refundMethod,
    required this.mode,
    this.reviewNotes,
    this.processedAt,
    this.createdAt,
  });

  factory RefundTransactionV1.fromJson(Map<String, dynamic> json) {
    return RefundTransactionV1(
      id: _asInt(json['id']),
      reference: (json['reference'] ?? '').toString(),
      shipmentId: json['shipment_id'] != null ? _asInt(json['shipment_id']) : null,
      amount: _asInt(json['amount']),
      reason: (json['reason'] ?? '').toString(),
      status: (json['status'] ?? 'requested').toString(),
      refundMethod: (json['refund_method'] ?? 'wallet_credit').toString(),
      mode: (json['mode'] ?? 'sandbox').toString(),
      reviewNotes: json['review_notes']?.toString(),
      processedAt: _parseDate(json['processed_at']),
      createdAt: _parseDate(json['created_at']),
    );
  }
}

class CourierEarningsSummaryV1 {
  final int pendingEarnings;
  final int availableEarnings;
  final int reservedEarnings;
  final int paidEarnings;
  final int totalGrossEarnings;
  final int totalCommissionDeducted;
  final double commissionRatePercent;
  final int settlementWaitingMinutes;

  const CourierEarningsSummaryV1({
    required this.pendingEarnings,
    required this.availableEarnings,
    required this.reservedEarnings,
    required this.paidEarnings,
    required this.totalGrossEarnings,
    required this.totalCommissionDeducted,
    required this.commissionRatePercent,
    required this.settlementWaitingMinutes,
  });

  factory CourierEarningsSummaryV1.fromJson(Map<String, dynamic> json) {
    return CourierEarningsSummaryV1(
      pendingEarnings: _asInt(json['pending_earnings']),
      availableEarnings: _asInt(json['available_earnings']),
      reservedEarnings: _asInt(json['reserved_earnings']),
      paidEarnings: _asInt(json['paid_earnings']),
      totalGrossEarnings: _asInt(json['total_gross_earnings']),
      totalCommissionDeducted: _asInt(json['total_commission_deducted']),
      commissionRatePercent: (json['commission_rate_percent'] as num?)?.toDouble() ?? 10.0,
      settlementWaitingMinutes: _asInt(json['settlement_waiting_minutes'], fallback: 1440),
    );
  }
}

class CourierEarningV1 {
  final int id;
  final String reference;
  final int orderId;
  final int grossAmount;
  final double commissionRate;
  final int commissionAmount;
  final int netAmount;
  final String status;
  final String mode;
  final DateTime? earnedAt;
  final DateTime? availableAt;
  final DateTime? releasedAt;
  final DateTime? paidAt;

  const CourierEarningV1({
    required this.id,
    required this.reference,
    required this.orderId,
    required this.grossAmount,
    required this.commissionRate,
    required this.commissionAmount,
    required this.netAmount,
    required this.status,
    required this.mode,
    this.earnedAt,
    this.availableAt,
    this.releasedAt,
    this.paidAt,
  });

  factory CourierEarningV1.fromJson(Map<String, dynamic> json) {
    return CourierEarningV1(
      id: _asInt(json['id']),
      reference: (json['reference'] ?? '').toString(),
      orderId: _asInt(json['order_id']),
      grossAmount: _asInt(json['gross_amount']),
      commissionRate: (json['commission_rate'] as num?)?.toDouble() ?? 10.0,
      commissionAmount: _asInt(json['commission_amount']),
      netAmount: _asInt(json['net_amount']),
      status: (json['status'] ?? 'pending').toString(),
      mode: (json['mode'] ?? 'sandbox').toString(),
      earnedAt: _parseDate(json['earned_at']),
      availableAt: _parseDate(json['available_at']),
      releasedAt: _parseDate(json['released_at']),
      paidAt: _parseDate(json['paid_at']),
    );
  }
}

class CourierWalletV1Summary {
  final int walletId;
  final int courierId;
  final String status;
  final bool isFrozen;
  final String? freezeReason;
  final int availableBalance;
  final int pendingBalance;
  final int reservedBalance;
  final String mode;
  final bool isSandboxOrDemo;
  final String activePayoutProvider;
  final bool autoPayoutEnabled;
  final bool payoutProviderEnabled;
  final int minPayoutIdr;
  final int maxPayoutIdr;
  final int feeIdr;
  final String scheduleCron;
  final bool eligibleForNextAutoPayout;
  final bool hasTransactionPin;
  final bool biometricEnabled;
  final CourierEarningsSummaryV1 earningsSummary;
  final PayoutDestinationV1? defaultDestination;

  const CourierWalletV1Summary({
    required this.walletId,
    required this.courierId,
    required this.status,
    required this.isFrozen,
    this.freezeReason,
    required this.availableBalance,
    required this.pendingBalance,
    required this.reservedBalance,
    required this.mode,
    required this.isSandboxOrDemo,
    required this.activePayoutProvider,
    required this.autoPayoutEnabled,
    this.payoutProviderEnabled = true,
    required this.minPayoutIdr,
    this.maxPayoutIdr = 5000000,
    required this.feeIdr,
    required this.scheduleCron,
    required this.eligibleForNextAutoPayout,
    this.hasTransactionPin = false,
    this.biometricEnabled = false,
    required this.earningsSummary,
    this.defaultDestination,
  });

  factory CourierWalletV1Summary.fromJson(Map<String, dynamic> json) {
    final policy = (json['payout_policy'] as Map?)?.cast<String, dynamic>() ?? {};
    final security = (json['security'] as Map?)?.cast<String, dynamic>() ?? {};
    final earnings = (json['earnings_summary'] as Map?)?.cast<String, dynamic>() ?? {};
    final dest = json['default_destination'] is Map
        ? PayoutDestinationV1.fromJson(Map<String, dynamic>.from(json['default_destination'] as Map))
        : null;

    return CourierWalletV1Summary(
      walletId: _asInt(json['wallet_id']),
      courierId: _asInt(json['courier_id']),
      status: (json['status'] ?? 'active').toString(),
      isFrozen: json['is_frozen'] == true,
      freezeReason: json['freeze_reason']?.toString(),
      availableBalance: _asInt(json['available_balance']),
      pendingBalance: _asInt(json['pending_balance']),
      reservedBalance: _asInt(json['reserved_balance']),
      mode: (json['mode'] ?? 'sandbox').toString(),
      isSandboxOrDemo: json['is_sandbox_or_demo'] != false,
      activePayoutProvider: (json['active_payout_provider'] ?? 'mock').toString(),
      autoPayoutEnabled: policy['auto_payout_enabled'] != false,
      payoutProviderEnabled: policy['provider_enabled'] != false,
      minPayoutIdr: _asInt(policy['min_payout_idr'], fallback: 20000),
      maxPayoutIdr: _asInt(policy['max_payout_idr'], fallback: 5000000),
      feeIdr: _asInt(policy['fee_idr']),
      scheduleCron: (policy['schedule_cron'] ?? '0 * * * *').toString(),
      eligibleForNextAutoPayout: policy['eligible_for_next_auto_payout'] == true,
      hasTransactionPin: security['has_transaction_pin'] == true,
      biometricEnabled: security['biometric_enabled'] == true,
      earningsSummary: CourierEarningsSummaryV1.fromJson(earnings),
      defaultDestination: dest,
    );
  }
}

class DestinationInquiryResult {
  final bool supported;
  final bool found;
  final String verificationStatus;
  final bool canInputManually;
  final String? accountHolderName;
  final String channelCode;
  final String accountNumber;
  final String mode;
  final bool isSimulated;
  final String provider;
  final String? message;

  const DestinationInquiryResult({
    required this.supported,
    required this.found,
    String? verificationStatus,
    bool? canInputManually,
    this.accountHolderName,
    this.channelCode = '',
    this.accountNumber = '',
    this.mode = 'sandbox',
    this.isSimulated = true,
    this.provider = 'xendit',
    this.message,
  })  : verificationStatus = verificationStatus ??
            (found
                ? 'auto_verified'
                : (supported ? 'verification_failed' : 'unverified')),
        canInputManually = canInputManually ?? !found;

  bool get isAutoVerified => verificationStatus == 'auto_verified';
  bool get isUnverified => verificationStatus == 'unverified';
  bool get isUnavailable => verificationStatus == 'unavailable';
  bool get isVerificationFailed => verificationStatus == 'verification_failed';

  factory DestinationInquiryResult.fromJson(Map<String, dynamic> json) {
    final rawName = json['account_holder_name']?.toString().trim();
    final hasName = rawName != null && rawName.isNotEmpty;
    final found = json['found'] == true && hasName;
    final supported = json['supported'] == true;
    final rawStatus = json['verification_status']?.toString().trim().toLowerCase();
    final resolvedStatus = (rawStatus != null && rawStatus.isNotEmpty)
        ? rawStatus
        : (found
            ? 'auto_verified'
            : (supported ? 'verification_failed' : 'unverified'));
    final canManual = json.containsKey('can_input_manually')
        ? json['can_input_manually'] == true
        : (resolvedStatus != 'unavailable' && resolvedStatus != 'auto_verified');

    return DestinationInquiryResult(
      supported: supported,
      found: found,
      verificationStatus: resolvedStatus,
      canInputManually: canManual,
      accountHolderName: hasName ? rawName : null,
      channelCode: (json['channel_code'] ?? '').toString(),
      accountNumber: (json['account_number'] ?? '').toString(),
      mode: (json['mode'] ?? 'sandbox').toString(),
      isSimulated: json['is_simulated'] == true,
      provider: (json['provider'] ?? 'xendit').toString(),
      message: json['message']?.toString(),
    );
  }
}

class PayoutDestinationsBundle {
  final List<PayoutDestinationV1> items;
  final List<(String, String)> bankChannels;
  final List<(String, String)> ewalletChannels;
  final bool hasServerChannels;

  const PayoutDestinationsBundle({
    required this.items,
    required this.bankChannels,
    required this.ewalletChannels,
    required this.hasServerChannels,
  });

  static List<(String, String)> _parseChannels(dynamic raw) {
    final List<(String, String)> result = [];
    if (raw is Map) {
      raw.forEach((key, value) {
        final code = key.toString().trim().toUpperCase();
        final label = value.toString().trim();
        if (code.isNotEmpty && label.isNotEmpty) {
          result.add((code, label));
        }
      });
    } else if (raw is List) {
      for (final entry in raw) {
        if (entry is Map) {
          final code = (entry['code'] ?? entry['channel_code'] ?? '')
              .toString()
              .trim()
              .toUpperCase();
          final label = (entry['name'] ?? entry['label'] ?? code)
              .toString()
              .trim();
          if (code.isNotEmpty && label.isNotEmpty) {
            result.add((code, label));
          }
        }
      }
    }
    return result;
  }

  factory PayoutDestinationsBundle.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List? ?? [])
        .whereType<Map>()
        .map((e) => PayoutDestinationV1.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final supported = json['supported_channels'];
    final hasServerChannels = supported is Map;
    final banks = hasServerChannels ? _parseChannels(supported['bank']) : const <(String, String)>[];
    final ewallets = hasServerChannels ? _parseChannels(supported['ewallet']) : const <(String, String)>[];

    return PayoutDestinationsBundle(
      items: items,
      bankChannels: banks,
      ewalletChannels: ewallets,
      hasServerChannels: hasServerChannels,
    );
  }
}

class CourierAutoPayoutStatusV1 {
  final bool autoPayoutEnabled;
  final bool eligibleNow;
  final int availableBalance;
  final int reservedBalance;
  final int minPayoutIdr;
  final String scheduleCron;
  final PayoutDestinationV1? defaultDestination;
  final List<String> missingRequirements;

  const CourierAutoPayoutStatusV1({
    required this.autoPayoutEnabled,
    required this.eligibleNow,
    required this.availableBalance,
    required this.reservedBalance,
    required this.minPayoutIdr,
    required this.scheduleCron,
    this.defaultDestination,
    required this.missingRequirements,
  });

  factory CourierAutoPayoutStatusV1.fromJson(Map<String, dynamic> json) {
    return CourierAutoPayoutStatusV1(
      autoPayoutEnabled: json['auto_payout_enabled'] != false,
      eligibleNow: json['eligible_now'] == true,
      availableBalance: _asInt(json['available_balance']),
      reservedBalance: _asInt(json['reserved_balance']),
      minPayoutIdr: _asInt(json['min_payout_idr'], fallback: 20000),
      scheduleCron: (json['schedule_cron'] ?? '0 * * * *').toString(),
      defaultDestination: json['default_destination'] is Map
          ? PayoutDestinationV1.fromJson(Map<String, dynamic>.from(json['default_destination'] as Map))
          : null,
      missingRequirements: (json['missing_requirements'] as List? ?? []).map((e) => e.toString()).toList(),
    );
  }
}

class CourierPayoutNotificationV1 {
  final String id;
  final int payoutId;
  final String reference;
  final String status;
  final String title;
  final String message;
  final String mode;
  final DateTime? createdAt;

  const CourierPayoutNotificationV1({
    required this.id,
    required this.payoutId,
    required this.reference,
    required this.status,
    required this.title,
    required this.message,
    required this.mode,
    this.createdAt,
  });

  factory CourierPayoutNotificationV1.fromJson(Map<String, dynamic> json) {
    return CourierPayoutNotificationV1(
      id: (json['id'] ?? '').toString(),
      payoutId: _asInt(json['payout_id']),
      reference: (json['reference'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      title: (json['title'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
      mode: (json['mode'] ?? 'sandbox').toString(),
      createdAt: _parseDate(json['created_at']),
    );
  }
}

class CourierEarningsChartPoint {
  final String dateKey;
  final String label;
  final int grossAmount;
  final int commissionAmount;
  final int netAmount;
  final int ordersCount;

  const CourierEarningsChartPoint({
    required this.dateKey,
    required this.label,
    required this.grossAmount,
    required this.commissionAmount,
    required this.netAmount,
    required this.ordersCount,
  });

  factory CourierEarningsChartPoint.fromJson(Map<String, dynamic> json) {
    return CourierEarningsChartPoint(
      dateKey: (json['date_key'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      grossAmount: _asInt(json['gross_amount']),
      commissionAmount: _asInt(json['commission_amount']),
      netAmount: _asInt(json['net_amount']),
      ordersCount: _asInt(json['orders_count']),
    );
  }
}

class CourierCalendarDaySummary {
  final String date;
  final int netAmount;
  final int grossAmount;
  final int ordersCount;

  const CourierCalendarDaySummary({
    required this.date,
    required this.netAmount,
    required this.grossAmount,
    required this.ordersCount,
  });

  factory CourierCalendarDaySummary.fromJson(
    String dateKey,
    Map<String, dynamic> json,
  ) {
    return CourierCalendarDaySummary(
      date: (json['date'] ?? dateKey).toString(),
      netAmount: _asInt(json['net_amount']),
      grossAmount: _asInt(json['gross_amount']),
      ordersCount: _asInt(json['orders_count']),
    );
  }
}

class CourierMonthlyBreakdown {
  final String monthKey;
  final String label;
  final int netAmount;
  final int grossAmount;
  final int ordersCount;

  const CourierMonthlyBreakdown({
    required this.monthKey,
    required this.label,
    required this.netAmount,
    required this.grossAmount,
    required this.ordersCount,
  });

  factory CourierMonthlyBreakdown.fromJson(Map<String, dynamic> json) {
    return CourierMonthlyBreakdown(
      monthKey: (json['month_key'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      netAmount: _asInt(json['net_amount']),
      grossAmount: _asInt(json['gross_amount']),
      ordersCount: _asInt(json['orders_count']),
    );
  }
}

class CourierEarningReportItem {
  final int? id;
  final int? orderId;
  final String reference;
  final String orderNumber;
  final String trackingNumber;
  final String? senderName;
  final String? receiverName;
  final String? pickupAddress;
  final String? deliveryAddress;
  final String? paymentMethod;
  final int grossAmount;
  final double commissionRate;
  final int commissionAmount;
  final int netAmount;
  final String status;
  final String statusLabel;
  final DateTime? earnedAt;

  const CourierEarningReportItem({
    this.id,
    this.orderId,
    required this.reference,
    required this.orderNumber,
    required this.trackingNumber,
    this.senderName,
    this.receiverName,
    this.pickupAddress,
    this.deliveryAddress,
    this.paymentMethod,
    required this.grossAmount,
    required this.commissionRate,
    required this.commissionAmount,
    required this.netAmount,
    required this.status,
    required this.statusLabel,
    this.earnedAt,
  });

  factory CourierEarningReportItem.fromJson(Map<String, dynamic> json) {
    return CourierEarningReportItem(
      id: json['id'] != null ? _asInt(json['id']) : null,
      orderId: json['order_id'] != null ? _asInt(json['order_id']) : null,
      reference: (json['reference'] ?? '').toString(),
      orderNumber: (json['order_number'] ?? '').toString(),
      trackingNumber: (json['tracking_number'] ?? json['order_number'] ?? '').toString(),
      senderName: _nonEmptyString(json['sender_name']),
      receiverName: _nonEmptyString(json['receiver_name']),
      pickupAddress: _nonEmptyString(json['pickup_address']),
      deliveryAddress: _nonEmptyString(json['delivery_address']),
      paymentMethod: _nonEmptyString(json['payment_method']),
      grossAmount: _asInt(json['gross_amount']),
      commissionRate: (json['commission_rate'] is num)
          ? (json['commission_rate'] as num).toDouble()
          : (double.tryParse(json['commission_rate']?.toString() ?? '') ?? 10.0),
      commissionAmount: _asInt(json['commission_amount']),
      netAmount: _asInt(json['net_amount']),
      status: (json['status'] ?? 'available').toString(),
      statusLabel: (json['status_label'] ?? json['status'] ?? '').toString(),
      earnedAt: _parseDate(json['earned_at']),
    );
  }
}

class CourierWithdrawalReportItem {
  final int id;
  final String reference;
  final String channel;
  final String? accountMasked;
  final int amount;
  final int fee;
  final int netAmount;
  final String status;
  final String statusLabel;
  final String? failureReason;
  final DateTime? createdAt;

  const CourierWithdrawalReportItem({
    required this.id,
    required this.reference,
    required this.channel,
    this.accountMasked,
    required this.amount,
    required this.fee,
    required this.netAmount,
    required this.status,
    required this.statusLabel,
    this.failureReason,
    this.createdAt,
  });

  factory CourierWithdrawalReportItem.fromJson(Map<String, dynamic> json) {
    return CourierWithdrawalReportItem(
      id: _asInt(json['id']),
      reference: (json['reference'] ?? '').toString(),
      channel: (json['channel'] ?? 'Transfer').toString(),
      accountMasked: json['account_masked']?.toString(),
      amount: _asInt(json['amount']),
      fee: _asInt(json['fee']),
      netAmount: _asInt(json['net_amount']),
      status: (json['status'] ?? 'pending').toString(),
      statusLabel: (json['status_label'] ?? json['status'] ?? '').toString(),
      failureReason: json['failure_reason']?.toString(),
      createdAt: _parseDate(json['created_at']),
    );
  }
}

class CourierEarningsReportV1 {
  final String timezone;
  final String periodType;
  final String periodLabel;
  final String startDate;
  final String endDate;
  final int totalNetEarnings;
  final int totalGrossEarnings;
  final int totalCommission;
  final double commissionRatePercent;
  final int todayEarnings;
  final int weekEarnings;
  final int monthEarnings;
  final int yearEarnings;
  final int todayOrdersCount;
  final int completedOrdersCount;
  final int earningOrdersCount;
  final int periodNetEarnings;
  final int periodGrossEarnings;
  final int periodCommission;
  final int periodCompletedOrdersCount;
  final int periodEarningOrdersCount;
  final int? previousPeriodNetEarnings;
  final int? previousPeriodOrdersCount;
  final double? comparisonPercent;
  final String? comparisonLabel;
  final int availableBalance;
  final int pendingSettlementBalance;
  final int processingWithdrawalBalance;
  final int totalWithdrawn;
  final bool hasChartData;
  final List<CourierEarningsChartPoint> chart;
  final Map<String, CourierCalendarDaySummary> calendarDays;
  final List<CourierMonthlyBreakdown> monthlyBreakdown;
  final List<CourierEarningReportItem> earningsHistory;
  final List<CourierWithdrawalReportItem> withdrawalsHistory;

  const CourierEarningsReportV1({
    required this.timezone,
    required this.periodType,
    required this.periodLabel,
    required this.startDate,
    required this.endDate,
    required this.totalNetEarnings,
    required this.totalGrossEarnings,
    required this.totalCommission,
    required this.commissionRatePercent,
    required this.todayEarnings,
    required this.weekEarnings,
    required this.monthEarnings,
    this.yearEarnings = 0,
    required this.todayOrdersCount,
    required this.completedOrdersCount,
    required this.earningOrdersCount,
    required this.periodNetEarnings,
    required this.periodGrossEarnings,
    required this.periodCommission,
    required this.periodCompletedOrdersCount,
    required this.periodEarningOrdersCount,
    this.previousPeriodNetEarnings,
    this.previousPeriodOrdersCount,
    this.comparisonPercent,
    this.comparisonLabel,
    required this.availableBalance,
    required this.pendingSettlementBalance,
    required this.processingWithdrawalBalance,
    required this.totalWithdrawn,
    required this.hasChartData,
    required this.chart,
    this.calendarDays = const {},
    this.monthlyBreakdown = const [],
    required this.earningsHistory,
    required this.withdrawalsHistory,
  });

  factory CourierEarningsReportV1.fromJson(Map<String, dynamic> json) {
    final period = (json['period'] is Map)
        ? Map<String, dynamic>.from(json['period'] as Map)
        : const <String, dynamic>{};
    final summary = (json['summary'] is Map)
        ? Map<String, dynamic>.from(json['summary'] as Map)
        : const <String, dynamic>{};
    final wallet = (json['wallet'] is Map)
        ? Map<String, dynamic>.from(json['wallet'] as Map)
        : const <String, dynamic>{};

    final rawCalendar = json['calendar_days'];
    final calendarMap = <String, CourierCalendarDaySummary>{};
    if (rawCalendar is Map) {
      rawCalendar.forEach((key, value) {
        if (value is Map) {
          calendarMap[key.toString()] = CourierCalendarDaySummary.fromJson(
            key.toString(),
            Map<String, dynamic>.from(value),
          );
        }
      });
    }

    final monthlyList = (json['monthly_breakdown'] as List? ?? [])
        .whereType<Map>()
        .map((e) => CourierMonthlyBreakdown.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final compRaw = summary['comparison_percent'];
    final double? compPercent = compRaw is num
        ? compRaw.toDouble()
        : (compRaw != null ? double.tryParse(compRaw.toString()) : null);

    return CourierEarningsReportV1(
      timezone: (json['timezone'] ?? 'Asia/Jakarta').toString(),
      periodType: (period['type'] ?? 'month').toString(),
      periodLabel: (period['label'] ?? 'Bulan Ini').toString(),
      startDate: (period['start_date'] ?? '').toString(),
      endDate: (period['end_date'] ?? '').toString(),
      totalNetEarnings: _asInt(summary['total_net_earnings']),
      totalGrossEarnings: _asInt(summary['total_gross_earnings']),
      totalCommission: _asInt(summary['total_commission']),
      commissionRatePercent: (summary['commission_rate_percent'] is num)
          ? (summary['commission_rate_percent'] as num).toDouble()
          : (double.tryParse(summary['commission_rate_percent']?.toString() ?? '') ?? 10.0),
      todayEarnings: _asInt(summary['today_earnings']),
      weekEarnings: _asInt(summary['week_earnings']),
      monthEarnings: _asInt(summary['month_earnings']),
      yearEarnings: _asInt(summary['year_earnings']),
      todayOrdersCount: _asInt(summary['today_orders_count']),
      completedOrdersCount: _asInt(summary['completed_orders_count']),
      earningOrdersCount: _asInt(summary['earning_orders_count']),
      periodNetEarnings: _asInt(summary['period_net_earnings']),
      periodGrossEarnings: _asInt(summary['period_gross_earnings']),
      periodCommission: _asInt(summary['period_commission']),
      periodCompletedOrdersCount: _asInt(summary['period_completed_orders_count']),
      periodEarningOrdersCount: _asInt(summary['period_earning_orders_count']),
      previousPeriodNetEarnings: summary['previous_period_net_earnings'] != null
          ? _asInt(summary['previous_period_net_earnings'])
          : null,
      previousPeriodOrdersCount: summary['previous_period_orders_count'] != null
          ? _asInt(summary['previous_period_orders_count'])
          : null,
      comparisonPercent: compPercent,
      comparisonLabel: _nonEmptyString(summary['comparison_label']),
      availableBalance: _asInt(wallet['available_balance']),
      pendingSettlementBalance: _asInt(wallet['pending_settlement_balance']),
      processingWithdrawalBalance: _asInt(wallet['processing_withdrawal_balance']),
      totalWithdrawn: _asInt(wallet['total_withdrawn']),
      hasChartData: json['has_chart_data'] == true,
      chart: (json['chart'] as List? ?? [])
          .whereType<Map>()
          .map((e) => CourierEarningsChartPoint.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      calendarDays: calendarMap,
      monthlyBreakdown: monthlyList,
      earningsHistory: (json['earnings_history'] as List? ?? [])
          .whereType<Map>()
          .map((e) => CourierEarningReportItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      withdrawalsHistory: (json['withdrawals_history'] as List? ?? [])
          .whereType<Map>()
          .map((e) => CourierWithdrawalReportItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

String? _nonEmptyString(dynamic value) {
  if (value == null) return null;
  final s = value.toString().trim();
  return s.isEmpty ? null : s;
}

int _asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? double.tryParse(value)?.toInt() ?? fallback;
  return fallback;
}

DateTime? _parseDate(dynamic value) {
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value);
  }
  return null;
}
