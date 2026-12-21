abstract interface class StagingPushTestCapability {
  bool get isStagingPushTestAvailable;

  Future<void> activateStagingPushInstallation();

  Future<void> sendStagingPushTest();
}