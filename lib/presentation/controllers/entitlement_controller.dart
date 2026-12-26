import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../data/services/mock_purchase_service.dart';
import '../../domain/entities/entitlement.dart';
import '../../domain/repositories/entitlement_storage_repository.dart';
import '../../domain/repositories/purchase_service.dart';
import '../../domain/services/trial_entitlement_engine.dart';

/// Coordinates trial timing, StoreKit entitlement verification, purchase/restore
/// flows, and strictly isolated Debug-only testing (T3.6-IAP-01).
class EntitlementController extends ChangeNotifier {
  EntitlementController({
    required this._storageRepository,
    required PurchaseService purchaseService,
    this._engine = const TrialEntitlementEngine(),
    DateTime Function()? clock,
    this._debugToolsEnabled = kDebugMode,
  }) : _prodPurchaseService = purchaseService,
       _clock = clock ?? (() => DateTime.now().toUtc()),
       _snapshot = EntitlementSnapshot(
         accessState: AccessState.entitlementChecking,
         trialRecord: const TrialRecord.notStarted(),
         remainingTrialDuration: Duration.zero,
         evaluatedAtUtc: (clock ?? (() => DateTime.now().toUtc()))().toUtc(),
       ) {
    _sessionStopwatch.start();
    _prodSubscription = _prodPurchaseService.purchaseEvents.listen(
      _handleProdPurchaseEvent,
    );
  }

  final EntitlementStorageRepository _storageRepository;
  final PurchaseService _prodPurchaseService;
  final TrialEntitlementEngine _engine;
  final DateTime Function() _clock;
  final bool _debugToolsEnabled;

  final Stopwatch _sessionStopwatch = Stopwatch();
  int _lastObservedStopwatchMs = 0;

  StreamSubscription<PurchaseEvent>? _prodSubscription;
  StreamSubscription<PurchaseEvent>? _debugSubscription;

  // Production state (persisted, StoreKit-authoritative)
  TrialRecord _prodTrialRecord = const TrialRecord.notStarted();
  VerifiedProEntitlement? _prodProEntitlement;
  StoreProductInfo? _prodProduct;
  ProductQueryStatus _prodProductStatus = ProductQueryStatus.idle;
  bool _prodStoreAvailable = false;

  // Isolated Debug-only simulation state (never written to production storage,
  // completely disabled in Release builds via compile-time kDebugMode check)
  bool _isDebugSimulationActive = false;
  TrialRecord _debugTrialRecord = const TrialRecord.notStarted();
  VerifiedProEntitlement? _debugProEntitlement;
  StoreProductInfo? _debugProduct;
  ProductQueryStatus _debugProductStatus = ProductQueryStatus.idle;
  MockPurchaseService? _debugMockService;

  bool _isCheckingEntitlement = true;
  bool _isPurchaseInProgress = false;
  bool _isRestoring = false;
  String? _lastErrorMessage;
  String? _lastStatusMessage;
  bool _isDisposed = false;

  EntitlementSnapshot _snapshot;

  EntitlementSnapshot get snapshot => _snapshot;
  AccessState get accessState => _snapshot.accessState;
  bool get canAccessMainApp => _snapshot.canAccessMainApp;

  /// Debug simulation tools are compile-time disabled in Release builds.
  bool get isDebugToolsAllowed => kDebugMode && _debugToolsEnabled;

  bool get isDebugSimulationActive =>
      isDebugToolsAllowed && _isDebugSimulationActive;

  DateTime _nowUtc() => _clock().toUtc();

  Duration _consumeMonotonicDelta() {
    final int currentMs = _sessionStopwatch.elapsedMilliseconds;
    final int delta = currentMs - _lastObservedStopwatchMs;
    _lastObservedStopwatchMs = currentMs;
    return delta > 0 ? Duration(milliseconds: delta) : Duration.zero;
  }

  /// Loads persisted trial/entitlement records, queries App Store product price
  /// and verifies current StoreKit entitlements without blocking offline boot.
  Future<void> initialize() async {
    _isCheckingEntitlement = true;
    _lastErrorMessage = null;
    _lastStatusMessage = null;
    _rebuildSnapshot();

    final DateTime nowUtc = _nowUtc();
    _prodTrialRecord = await _storageRepository.loadTrialRecord();
    if (_prodTrialRecord.isStarted) {
      _prodTrialRecord = _engine.observeTime(
        _prodTrialRecord,
        nowUtc,
        monotonicDelta: _consumeMonotonicDelta(),
      );
      await _storageRepository.saveTrialRecord(_prodTrialRecord);
    }
    _prodProEntitlement = await _storageRepository.loadVerifiedProEntitlement();

    await _verifyProductionEntitlements(
      emitUnavailableError: false,
      queryProduct: true,
    );

    _isCheckingEntitlement = false;
    _rebuildSnapshot();
  }

  /// Starts the 168-hour trial strictly when the user clicks
  /// "开始 7 天免费体验".
  Future<void> startSevenDayTrial() async {
    if (_snapshot.accessState != AccessState.notStarted) {
      return;
    }
    final DateTime nowUtc = _nowUtc();
    _lastErrorMessage = null;
    _lastStatusMessage = '已开启 7 天（168 小时）免费体验';

    if (isDebugSimulationActive) {
      _debugTrialRecord = _engine.startTrial(_debugTrialRecord, nowUtc);
      _rebuildSnapshot();
      return;
    }

    _prodTrialRecord = _engine.startTrial(_prodTrialRecord, nowUtc);
    _lastObservedStopwatchMs = _sessionStopwatch.elapsedMilliseconds;
    await _storageRepository.saveTrialRecord(_prodTrialRecord);
    _rebuildSnapshot();
  }

  /// Handles foreground/background transitions: persists elapsed clock progress
  /// when backgrounded and re-checks trial expiry & StoreKit entitlements on
  /// resume.
  Future<void> onAppLifecycleChanged(AppLifecycleState state) async {
    if (_isDisposed) return;

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      await _recordCurrentClockProgress();
      return;
    }

    if (state == AppLifecycleState.resumed) {
      await refreshAccessState(reverifyStore: true);
    }
  }

  /// Evaluates current wall + monotonic time, enforces expiry immediately, and
  /// optionally refreshes App Store product & entitlement verification.
  Future<void> refreshAccessState({bool reverifyStore = false}) async {
    if (_isDisposed) return;

    await _recordCurrentClockProgress();

    if (reverifyStore && !isDebugSimulationActive) {
      await _verifyProductionEntitlements(
        emitUnavailableError: false,
        queryProduct: _prodProduct == null,
      );
    }
    _rebuildSnapshot();
  }

  /// Retries loading real App Store product metadata & localized price.
  Future<void> retryLoadProduct() async {
    _lastErrorMessage = null;
    if (isDebugSimulationActive) {
      final MockPurchaseService service = _ensureDebugMockService();
      _debugProductStatus = ProductQueryStatus.loading;
      _rebuildSnapshot();
      final ProductQueryResult result = await service.queryProProduct();
      _debugProductStatus = result.status;
      _debugProduct = result.product;
      if (result.status != ProductQueryStatus.loaded) {
        _lastErrorMessage = result.message;
      }
      _rebuildSnapshot();
      return;
    }

    await _loadProductionProduct();
    _rebuildSnapshot();
  }

  /// Starts lifetime Pro non-consumable purchase flow.
  Future<void> purchasePro() async {
    if (_isPurchaseInProgress || _isRestoring) return;

    _isPurchaseInProgress = true;
    _lastErrorMessage = null;
    _lastStatusMessage = null;
    _rebuildSnapshot();

    final PurchaseService service = isDebugSimulationActive
        ? _ensureDebugMockService()
        : _prodPurchaseService;

    final PurchaseActionResult result = await service.purchasePro();
    if (_isDisposed) return;

    switch (result.status) {
      case PurchaseActionStatus.initiated:
        // Wait for stream event (purchased / restored / canceled / failed).
        _lastStatusMessage = result.message;
      case PurchaseActionStatus.completed:
        _isPurchaseInProgress = false;
      case PurchaseActionStatus.canceled:
        _isPurchaseInProgress = false;
        _lastStatusMessage = result.message ?? '已取消购买，当前仍保持锁定状态。';
      case PurchaseActionStatus.failed:
      case PurchaseActionStatus.storeUnavailable:
      case PurchaseActionStatus.productNotFound:
        _isPurchaseInProgress = false;
        _lastErrorMessage = result.message ?? '购买未能完成，请稍后重试。';
    }
    _rebuildSnapshot();
  }

  /// Restores previous non-consumable lifetime Pro purchase from Apple ID.
  Future<void> restorePurchases() async {
    if (_isPurchaseInProgress || _isRestoring) return;

    _isRestoring = true;
    _lastErrorMessage = null;
    _lastStatusMessage = '正在向 App Store 确认已购记录…';
    _rebuildSnapshot();

    if (isDebugSimulationActive) {
      final MockPurchaseService service = _ensureDebugMockService();
      final PurchaseActionResult result = await service.restorePurchases();
      if (_isDisposed) return;
      _isRestoring = false;
      if (result.status == PurchaseActionStatus.storeUnavailable ||
          result.status == PurchaseActionStatus.failed) {
        _lastErrorMessage = result.message;
        _lastStatusMessage = null;
      } else if (_debugProEntitlement == null ||
          !_debugProEntitlement!.isValidFor(allowDebugSimulation: true)) {
        _lastStatusMessage = result.message ?? '未找到可恢复的永久 Pro 购买记录。';
      }
      _rebuildSnapshot();
      return;
    }

    final PurchaseActionResult actionResult = await _prodPurchaseService
        .restorePurchases();
    if (_isDisposed) return;

    if (actionResult.status == PurchaseActionStatus.storeUnavailable ||
        actionResult.status == PurchaseActionStatus.failed) {
      _isRestoring = false;
      _lastErrorMessage = actionResult.message;
      _lastStatusMessage = null;
      _rebuildSnapshot();
      return;
    }

    // Re-check StoreKit 2 currentEntitlements directly so users with zero prior
    // purchases receive clear feedback instead of waiting indefinitely.
    await _verifyProductionEntitlements(
      emitUnavailableError: true,
      queryProduct: false,
    );
    if (_isDisposed) return;

    _isRestoring = false;
    if (_prodProEntitlement != null &&
        _prodProEntitlement!.isValidFor(allowDebugSimulation: false)) {
      _lastStatusMessage = '已恢复永久 Pro 权益！';
      _lastErrorMessage = null;
    } else if (_lastErrorMessage == null) {
      _lastStatusMessage = '未在当前 Apple 账户下找到「永久解锁 Pro」购买记录。';
    }
    _rebuildSnapshot();
  }

  void clearBannerMessages() {
    _lastErrorMessage = null;
    _lastStatusMessage = null;
    _rebuildSnapshot();
  }

  // ===========================================================================
  // Debug-Only Isolated Testing API (strictly disabled in Release builds)
  // ===========================================================================

  void debugSimulateFirstInstall() {
    if (!isDebugToolsAllowed) return;
    _enterDebugSimulation();
    _debugTrialRecord = const TrialRecord.notStarted();
    _debugProEntitlement = null;
    _isPurchaseInProgress = false;
    _isRestoring = false;
    _lastErrorMessage = null;
    _lastStatusMessage = 'Debug 模拟：首次安装（NOT_STARTED）';
    _rebuildSnapshot();
  }

  void debugSimulateTrialDay1() {
    if (!isDebugToolsAllowed) return;
    _enterDebugSimulation();
    final DateTime nowUtc = _nowUtc();
    _debugProEntitlement = null;
    _debugTrialRecord = TrialRecord(
      trialStartedAtUtc: nowUtc.subtract(const Duration(hours: 1)),
      lastObservedUtc: nowUtc,
      cumulativeElapsedMs: const Duration(hours: 1).inMilliseconds,
    );
    _isPurchaseInProgress = false;
    _isRestoring = false;
    _lastErrorMessage = null;
    _lastStatusMessage = 'Debug 模拟：试用第 1 天（TRIAL_ACTIVE）';
    _rebuildSnapshot();
  }

  void debugSimulateTrialDay6() {
    if (!isDebugToolsAllowed) return;
    _enterDebugSimulation();
    final DateTime nowUtc = _nowUtc();
    // Day 6 of 7: 5 days + 6 hours elapsed -> 42 hours (~2 days) remaining.
    const Duration elapsed = Duration(days: 5, hours: 6);
    _debugProEntitlement = null;
    _debugTrialRecord = TrialRecord(
      trialStartedAtUtc: nowUtc.subtract(elapsed),
      lastObservedUtc: nowUtc,
      cumulativeElapsedMs: elapsed.inMilliseconds,
    );
    _isPurchaseInProgress = false;
    _isRestoring = false;
    _lastErrorMessage = null;
    _lastStatusMessage = 'Debug 模拟：试用第 6 天（TRIAL_ACTIVE，剩余约 2 天）';
    _rebuildSnapshot();
  }

  void debugSimulateTrialExpired() {
    if (!isDebugToolsAllowed) return;
    _enterDebugSimulation();
    final DateTime nowUtc = _nowUtc();
    const Duration elapsed = Duration(hours: 169);
    _debugProEntitlement = null;
    _debugTrialRecord = TrialRecord(
      trialStartedAtUtc: nowUtc.subtract(elapsed),
      lastObservedUtc: nowUtc,
      cumulativeElapsedMs: elapsed.inMilliseconds,
    );
    _isPurchaseInProgress = false;
    _isRestoring = false;
    _lastErrorMessage = null;
    _lastStatusMessage = 'Debug 模拟：试用到期（TRIAL_EXPIRED）';
    _rebuildSnapshot();
  }

  Future<void> debugSimulatePurchaseSuccess() async {
    if (!isDebugToolsAllowed) return;
    _enterDebugSimulation();
    final MockPurchaseService mock = _ensureDebugMockService();
    mock.storeAvailable = true;
    mock.productAvailable = true;
    mock.isEntitlementRevoked = false;
    mock.nextPurchaseOutcome = MockPurchaseOutcome.succeed;
    _isPurchaseInProgress = false;
    _isRestoring = false;
    await purchasePro();
  }

  Future<void> debugSimulatePurchaseFailure() async {
    if (!isDebugToolsAllowed) return;
    _enterDebugSimulation();
    final DateTime nowUtc = _nowUtc();
    if (_debugProEntitlement != null || !_debugTrialRecord.isStarted) {
      // Ensure lock screen is shown when testing failed purchase on paywall.
      const Duration elapsed = Duration(hours: 169);
      _debugProEntitlement = null;
      _debugTrialRecord = TrialRecord(
        trialStartedAtUtc: nowUtc.subtract(elapsed),
        lastObservedUtc: nowUtc,
        cumulativeElapsedMs: elapsed.inMilliseconds,
      );
    }
    final MockPurchaseService mock = _ensureDebugMockService();
    mock.storeAvailable = true;
    mock.productAvailable = true;
    mock.nextPurchaseOutcome = MockPurchaseOutcome.fail;
    _isPurchaseInProgress = false;
    _isRestoring = false;
    await purchasePro();
  }

  Future<void> debugSimulateRestorePurchase() async {
    if (!isDebugToolsAllowed) return;
    _enterDebugSimulation();
    final MockPurchaseService mock = _ensureDebugMockService();
    mock.storeAvailable = true;
    mock.productAvailable = true;
    mock.hasOwnedEntitlement = true;
    mock.isEntitlementRevoked = false;
    _isPurchaseInProgress = false;
    _isRestoring = false;
    await restorePurchases();
  }

  Future<void> debugExitSimulation() async {
    if (!isDebugToolsAllowed || !_isDebugSimulationActive) return;
    _isDebugSimulationActive = false;
    _debugProEntitlement = null;
    _debugTrialRecord = const TrialRecord.notStarted();
    _debugProduct = null;
    _debugProductStatus = ProductQueryStatus.idle;
    _isPurchaseInProgress = false;
    _isRestoring = false;
    _lastErrorMessage = null;
    _lastStatusMessage = '已退出 Debug 模拟，恢复真实 StoreKit 与本地状态';
    await refreshAccessState(reverifyStore: false);
  }

  // ===========================================================================
  // Internal helpers
  // ===========================================================================

  void _enterDebugSimulation() {
    _isDebugSimulationActive = true;
    _isCheckingEntitlement = false;
    final MockPurchaseService mock = _ensureDebugMockService();
    _debugProduct = mock.mockProduct;
    _debugProductStatus = ProductQueryStatus.loaded;
  }

  MockPurchaseService _ensureDebugMockService() {
    if (_debugMockService != null) return _debugMockService!;
    final MockPurchaseService created = MockPurchaseService(
      entitlementSource: EntitlementSource.debugSimulated,
      clock: _clock,
    );
    _debugMockService = created;
    _debugSubscription = created.purchaseEvents.listen(
      _handleDebugPurchaseEvent,
    );
    return created;
  }

  Future<void> _recordCurrentClockProgress() async {
    final DateTime nowUtc = _nowUtc();
    final Duration delta = _consumeMonotonicDelta();

    if (isDebugSimulationActive) {
      if (_debugTrialRecord.isStarted) {
        _debugTrialRecord = _engine.observeTime(
          _debugTrialRecord,
          nowUtc,
          monotonicDelta: delta,
        );
      }
      return;
    }

    if (_prodTrialRecord.isStarted) {
      _prodTrialRecord = _engine.observeTime(
        _prodTrialRecord,
        nowUtc,
        monotonicDelta: delta,
      );
      await _storageRepository.saveTrialRecord(_prodTrialRecord);
    }
  }

  Future<void> _loadProductionProduct() async {
    _prodProductStatus = ProductQueryStatus.loading;
    _prodStoreAvailable = await _prodPurchaseService.isStoreAvailable();
    final ProductQueryResult query = await _prodPurchaseService
        .queryProProduct();
    if (_isDisposed) return;

    _prodProductStatus = query.status;
    _prodProduct = query.product;
    if (query.status == ProductQueryStatus.loaded) {
      _prodStoreAvailable = true;
    } else if (query.status == ProductQueryStatus.storeUnavailable) {
      _prodStoreAvailable = false;
    }
  }

  Future<void> _verifyProductionEntitlements({
    required bool emitUnavailableError,
    required bool queryProduct,
  }) async {
    if (queryProduct) {
      await _loadProductionProduct();
    } else {
      _prodStoreAvailable = await _prodPurchaseService.isStoreAvailable();
    }
    if (_isDisposed) return;

    final EntitlementCheckResult check = await _prodPurchaseService
        .verifyCurrentEntitlements(cachedEntitlement: _prodProEntitlement);
    if (_isDisposed) return;

    switch (check.status) {
      case EntitlementCheckStatus.entitled:
        final VerifiedProEntitlement? verified = check.entitlement;
        if (verified != null &&
            verified.isValidFor(allowDebugSimulation: false)) {
          _prodProEntitlement = verified;
          await _storageRepository.saveVerifiedProEntitlement(verified);
          _lastErrorMessage = null;
        }
      case EntitlementCheckStatus.revoked:
        // Authoritative refund/revocation immediately strips Pro access.
        _prodProEntitlement = check.entitlement?.copyWith(isRevoked: true);
        await _storageRepository.saveVerifiedProEntitlement(null);
        _lastErrorMessage = check.message ?? '永久 Pro 购买权益已退款或被撤销。';
      case EntitlementCheckStatus.notEntitled:
        // No active StoreKit entitlement on this Apple ID.
        if (_prodProEntitlement != null &&
            !_prodProEntitlement!.isValidFor(allowDebugSimulation: false)) {
          _prodProEntitlement = null;
          await _storageRepository.saveVerifiedProEntitlement(null);
        }
      case EntitlementCheckStatus.storeUnavailable:
      case EntitlementCheckStatus.queryFailed:
        // Offline / query failure: preserve already StoreKit-verified cache so
        // paying users are not falsely locked out offline.
        if (emitUnavailableError && check.message != null) {
          _lastErrorMessage = check.message;
        }
    }
  }

  Future<void> _handleProdPurchaseEvent(PurchaseEvent event) async {
    if (_isDisposed) return;

    switch (event.type) {
      case PurchaseEventType.pending:
        _isPurchaseInProgress = true;
        _lastStatusMessage = event.message ?? '购买正在等待 App Store 确认…';
        _lastErrorMessage = null;
      case PurchaseEventType.canceled:
        _isPurchaseInProgress = false;
        _isRestoring = false;
        _lastStatusMessage = event.message ?? '已取消购买，当前仍保持锁定状态。';
        _lastErrorMessage = null;
      case PurchaseEventType.failed:
        _isPurchaseInProgress = false;
        _isRestoring = false;
        _lastErrorMessage = event.message ?? '购买失败，请稍后重试。';
        _lastStatusMessage = null;
      case PurchaseEventType.revoked:
        _isPurchaseInProgress = false;
        _isRestoring = false;
        _prodProEntitlement = event.entitlement?.copyWith(isRevoked: true);
        await _storageRepository.saveVerifiedProEntitlement(null);
        _lastErrorMessage = event.message ?? '永久 Pro 购买已退款或权益被撤销。';
        _lastStatusMessage = null;
      case PurchaseEventType.purchased:
      case PurchaseEventType.restored:
        _isPurchaseInProgress = false;
        _isRestoring = false;
        final VerifiedProEntitlement? ent = event.entitlement;
        // Production stream strictly refuses Debug-simulated sources.
        if (ent != null && ent.isValidFor(allowDebugSimulation: false)) {
          _prodProEntitlement = ent;
          await _storageRepository.saveVerifiedProEntitlement(ent);
          _lastErrorMessage = null;
          _lastStatusMessage = event.message ?? '已永久解锁全部功能！';
        } else {
          _lastErrorMessage = '未通过 Apple 购买权益验证，无法解锁。';
          _lastStatusMessage = null;
        }
    }
    _rebuildSnapshot();
  }

  void _handleDebugPurchaseEvent(PurchaseEvent event) {
    if (_isDisposed || !isDebugSimulationActive) return;

    switch (event.type) {
      case PurchaseEventType.pending:
        _isPurchaseInProgress = true;
        _lastStatusMessage = event.message;
        _lastErrorMessage = null;
      case PurchaseEventType.canceled:
        _isPurchaseInProgress = false;
        _isRestoring = false;
        _lastStatusMessage = event.message;
        _lastErrorMessage = null;
      case PurchaseEventType.failed:
        _isPurchaseInProgress = false;
        _isRestoring = false;
        _lastErrorMessage = event.message;
        _lastStatusMessage = null;
      case PurchaseEventType.revoked:
        _isPurchaseInProgress = false;
        _isRestoring = false;
        _debugProEntitlement = event.entitlement?.copyWith(isRevoked: true);
        _lastErrorMessage = event.message;
        _lastStatusMessage = null;
      case PurchaseEventType.purchased:
      case PurchaseEventType.restored:
        _isPurchaseInProgress = false;
        _isRestoring = false;
        _debugProEntitlement = event.entitlement;
        _lastErrorMessage = null;
        _lastStatusMessage = event.message;
    }
    _rebuildSnapshot();
  }

  void _rebuildSnapshot() {
    if (_isDisposed) return;

    final bool simActive = isDebugSimulationActive;
    final TrialRecord activeTrial = simActive
        ? _debugTrialRecord
        : _prodTrialRecord;
    final VerifiedProEntitlement? activePro = simActive
        ? _debugProEntitlement
        : _prodProEntitlement;

    _snapshot = _engine.evaluate(
      trialRecord: activeTrial,
      proEntitlement: activePro,
      nowUtc: _nowUtc(),
      isCheckingEntitlement: !simActive && _isCheckingEntitlement,
      // Production evaluation NEVER accepts debugSimulated entitlements.
      allowDebugSimulation: simActive,
      proProduct: simActive ? _debugProduct : _prodProduct,
      productQueryStatus: simActive ? _debugProductStatus : _prodProductStatus,
      isPurchaseInProgress: _isPurchaseInProgress,
      isRestoring: _isRestoring,
      isStoreAvailable: simActive ? true : _prodStoreAvailable,
      isDebugSimulationActive: simActive,
      lastErrorMessage: _lastErrorMessage,
      lastStatusMessage: _lastStatusMessage,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _sessionStopwatch.stop();
    _prodSubscription?.cancel();
    _debugSubscription?.cancel();
    _debugMockService?.dispose();
    super.dispose();
  }
}
