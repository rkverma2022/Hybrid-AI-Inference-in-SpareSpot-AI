enum DataSensitivityLevel {
  publicNonSensitive,
  internalInventory,
  customerPrivatePii,
}

/// Enforces on-device data sovereignty and cloud transmission governance.
class DeepTaiDataGovernancePolicy {
  final bool allowCloudEscalation;
  final Duration dataRetentionPeriod;
  final bool requireExplicitConsentForCloud;

  DeepTaiDataGovernancePolicy({
    this.allowCloudEscalation = true,
    this.dataRetentionPeriod = const Duration(days: 30),
    this.requireExplicitConsentForCloud = false,
  });

  bool canTransmitToCloud(DataSensitivityLevel level, {bool userConsentGiven = true}) {
    if (!allowCloudEscalation) return false;
    if (level == DataSensitivityLevel.customerPrivatePii) return false; // Never upload raw PII!
    if (requireExplicitConsentForCloud && !userConsentGiven) return false;
    return true;
  }
}
