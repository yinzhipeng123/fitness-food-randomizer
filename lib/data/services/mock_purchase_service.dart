import 'dart:async';

import '../../core/constants/entitlement_constants.dart';
import '../../domain/entities/entitlement.dart';
import '../../domain/repositories/purchase_service.dart';

enum MockPurchaseOutcome {
  succeed,
  fail,
  cancel,
  pending,
  storeUnavailable,
  productNotFound,
}

/// Deterministic, fully isolated mock [PurchaseService] for unit/widget tests
/// and Debug-only developer testing (never wired in Release builds).
class MockPurchaseService implements PurchaseService {
  MockPurchaseService({
    this.storeAvailable = true,
    this.productAvailable = true,
    this.mockProduct = defaultMockProduct,
    this.nextPurchaseOutcome = MockPurchaseOutcome.succeed,
    this.hasOwnedEntitlement = false,
    this.isEntitlementRevoked = false,
    this.simulateVerifyFailure = false,
    this.entitlementSource = EntitlementSource.debugSimulated,
    DateTime Function()? clock,
  }) : _clock = clock ?? (() => DateTime.now().toUtc());

  static const StoreProductInfo defaultMockProduct = StoreProductInfo(
    id: EntitlementConstants.proProductId,
    title: '今天吃点啥 · 永久解锁 Pro',
    description: '一次性购买，永久解锁全部健康食材推荐与个性化份量功能（仅测试模拟数据）',
    formattedPrice: '¥18.00（模拟价格）',
    rawPrice: 18.0,
    currencyCode: 'CNY',
    isStoreLive: false,
  );

  bool storeAvailable;
  bool productAvailable;
  StoreProductInfo mockProduct;
  MockPurchaseOutcome nextPurchaseOutcome;
  bool hasOwnedEntitlement;
  bool isEntitlementRevoked;
  bool simulateVerifyFailure;
  EntitlementSource entitlementSource;

  final DateTime Function() _clock;
  final StreamController<PurchaseEvent> _eventController =
      StreamController<PurchaseEvent>.broadcast();

  bool _isDisposed = false;

  @override
  bool get isMockService => true;

  @override
  Stream<PurchaseEvent> get purchaseEvents => _eventController.stream;

  @override
  Future<bool> isStoreAvailable() async => storeAvailable;

  @override
  Future<ProductQueryResult> queryProProduct() async {
    if (!storeAvailable) {
      return const ProductQueryResult(
        status: ProductQueryStatus.storeUnavailable,
        message: '模拟环境：当前网络断开或无法连接 App Store。',
      );
    }
    if (!productAvailable) {
      return const ProductQueryResult(
        status: ProductQueryStatus.notFound,
        message:
            '模拟环境：App Store 暂未返回商品（${EntitlementConstants.proProductId}）。',
      );
    }
    return ProductQueryResult(
      status: ProductQueryStatus.loaded,
      product: mockProduct,
    );
  }

  @override
  Future<PurchaseActionResult> purchasePro() async {
    if (!storeAvailable ||
        nextPurchaseOutcome == MockPurchaseOutcome.storeUnavailable) {
      _emit(
        const PurchaseEvent(
          type: PurchaseEventType.failed,
          message: '当前无法连接 App Store，请检查网络后重试。',
          errorCode: 'store_unavailable',
        ),
      );
      return const PurchaseActionResult(
        status: PurchaseActionStatus.storeUnavailable,
        message: '当前无法连接 App Store，请检查网络后重试。',
      );
    }

    if (!productAvailable ||
        nextPurchaseOutcome == MockPurchaseOutcome.productNotFound) {
      return const PurchaseActionResult(
        status: PurchaseActionStatus.productNotFound,
        message: '未找到对应的 App Store 商品信息。',
      );
    }

    switch (nextPurchaseOutcome) {
      case MockPurchaseOutcome.succeed:
        final DateTime nowUtc = _clock().toUtc();
        hasOwnedEntitlement = true;
        isEntitlementRevoked = false;
        final VerifiedProEntitlement entitlement = VerifiedProEntitlement(
          productId: EntitlementConstants.proProductId,
          transactionId: 'mock_tx_${nowUtc.millisecondsSinceEpoch}',
          originalTransactionId: 'mock_orig_tx',
          purchasedAtUtc: nowUtc,
          verifiedAtUtc: nowUtc,
          source: entitlementSource,
          hasStoreVerificationPayload: true,
        );
        _emit(
          PurchaseEvent(
            type: PurchaseEventType.purchased,
            entitlement: entitlement,
            message: entitlementSource == EntitlementSource.debugSimulated
                ? 'Debug 模拟购买成功（仅开发测试有效，与真实 StoreKit 隔离）'
                : '购买成功，已永久解锁全部功能！',
          ),
        );
        return const PurchaseActionResult(
          status: PurchaseActionStatus.completed,
          message: '购买完成。',
        );

      case MockPurchaseOutcome.cancel:
        _emit(
          const PurchaseEvent(
            type: PurchaseEventType.canceled,
            message: '已取消购买，当前仍保持锁定状态。',
          ),
        );
        return const PurchaseActionResult(
          status: PurchaseActionStatus.canceled,
          message: '已取消购买。',
        );

      case MockPurchaseOutcome.fail:
        _emit(
          const PurchaseEvent(
            type: PurchaseEventType.failed,
            message: '模拟购买失败：App Store 未能完成扣款，当前仍保持锁定状态。',
            errorCode: 'mock_purchase_failed',
          ),
        );
        return const PurchaseActionResult(
          status: PurchaseActionStatus.failed,
          message: '购买失败。',
        );

      case MockPurchaseOutcome.pending:
        _emit(
          const PurchaseEvent(
            type: PurchaseEventType.pending,
            message: '购买正在等待 App Store 确认…',
          ),
        );
        return const PurchaseActionResult(
          status: PurchaseActionStatus.initiated,
          message: '购买处理中。',
        );

      case MockPurchaseOutcome.storeUnavailable:
      case MockPurchaseOutcome.productNotFound:
        return const PurchaseActionResult(
          status: PurchaseActionStatus.failed,
          message: '商品不可用。',
        );
    }
  }

  @override
  Future<PurchaseActionResult> restorePurchases() async {
    if (!storeAvailable) {
      return const PurchaseActionResult(
        status: PurchaseActionStatus.storeUnavailable,
        message: '当前网络不可用，无法恢复购买。',
      );
    }
    if (isEntitlementRevoked) {
      final DateTime nowUtc = _clock().toUtc();
      _emit(
        PurchaseEvent(
          type: PurchaseEventType.revoked,
          entitlement: VerifiedProEntitlement(
            productId: EntitlementConstants.proProductId,
            transactionId: 'mock_revoked_tx',
            purchasedAtUtc: nowUtc.subtract(const Duration(days: 2)),
            verifiedAtUtc: nowUtc,
            revokedAtUtc: nowUtc,
            isRevoked: true,
            source: entitlementSource,
            hasStoreVerificationPayload: true,
          ),
          message: '该购买记录已退款或被撤销，无法恢复 Pro 权益。',
        ),
      );
      return const PurchaseActionResult(
        status: PurchaseActionStatus.completed,
        message: '购买权益已被撤销。',
      );
    }
    if (hasOwnedEntitlement) {
      final DateTime nowUtc = _clock().toUtc();
      final VerifiedProEntitlement entitlement = VerifiedProEntitlement(
        productId: EntitlementConstants.proProductId,
        transactionId: 'mock_restore_${nowUtc.millisecondsSinceEpoch}',
        originalTransactionId: 'mock_orig_tx',
        purchasedAtUtc: nowUtc.subtract(const Duration(days: 3)),
        verifiedAtUtc: nowUtc,
        source: entitlementSource,
        hasStoreVerificationPayload: true,
      );
      _emit(
        PurchaseEvent(
          type: PurchaseEventType.restored,
          entitlement: entitlement,
          message: entitlementSource == EntitlementSource.debugSimulated
              ? 'Debug 模拟恢复购买成功（仅开发测试有效）'
              : '已成功恢复永久 Pro 权益！',
        ),
      );
      return const PurchaseActionResult(
        status: PurchaseActionStatus.completed,
        message: '恢复购买完成。',
      );
    }
    return const PurchaseActionResult(
      status: PurchaseActionStatus.completed,
      message: '未找到可恢复的永久 Pro 购买记录。',
    );
  }

  @override
  Future<EntitlementCheckResult> verifyCurrentEntitlements({
    VerifiedProEntitlement? cachedEntitlement,
  }) async {
    if (simulateVerifyFailure) {
      return const EntitlementCheckResult(
        status: EntitlementCheckStatus.queryFailed,
        message: '查询购买权益失败，请稍后重试。',
      );
    }
    if (!storeAvailable) {
      return const EntitlementCheckResult(
        status: EntitlementCheckStatus.storeUnavailable,
        message: '当前离线或无法连接 App Store。',
      );
    }
    if (isEntitlementRevoked) {
      final DateTime nowUtc = _clock().toUtc();
      return EntitlementCheckResult(
        status: EntitlementCheckStatus.revoked,
        entitlement: VerifiedProEntitlement(
          productId: EntitlementConstants.proProductId,
          transactionId: cachedEntitlement?.transactionId ?? 'mock_revoked_tx',
          purchasedAtUtc:
              cachedEntitlement?.purchasedAtUtc ??
              nowUtc.subtract(const Duration(days: 2)),
          verifiedAtUtc: nowUtc,
          revokedAtUtc: nowUtc,
          isRevoked: true,
          source: entitlementSource,
          hasStoreVerificationPayload: true,
        ),
        message: '检测到永久 Pro 权益已退款或被撤销。',
      );
    }
    if (hasOwnedEntitlement) {
      final DateTime nowUtc = _clock().toUtc();
      return EntitlementCheckResult(
        status: EntitlementCheckStatus.entitled,
        entitlement: VerifiedProEntitlement(
          productId: EntitlementConstants.proProductId,
          transactionId:
              cachedEntitlement?.transactionId ??
              'mock_verified_${nowUtc.millisecondsSinceEpoch}',
          originalTransactionId: 'mock_orig_tx',
          purchasedAtUtc: cachedEntitlement?.purchasedAtUtc ?? nowUtc,
          verifiedAtUtc: nowUtc,
          source: entitlementSource,
          hasStoreVerificationPayload: true,
        ),
      );
    }
    if (cachedEntitlement != null &&
        !cachedEntitlement.isRevoked &&
        cachedEntitlement.source == entitlementSource) {
      final DateTime nowUtc = _clock().toUtc();
      return EntitlementCheckResult(
        status: EntitlementCheckStatus.revoked,
        entitlement: cachedEntitlement.copyWith(
          isRevoked: true,
          revokedAtUtc: nowUtc,
          verifiedAtUtc: nowUtc,
        ),
        message: '未检测到有效的永久 Pro 权益（可能已退款或撤销）。',
      );
    }
    return const EntitlementCheckResult(
      status: EntitlementCheckStatus.notEntitled,
    );
  }

  /// Pushes a live refund/revocation event (useful in automated tests).
  void simulateLiveRevocation() {
    hasOwnedEntitlement = false;
    isEntitlementRevoked = true;
    final DateTime nowUtc = _clock().toUtc();
    _emit(
      PurchaseEvent(
        type: PurchaseEventType.revoked,
        entitlement: VerifiedProEntitlement(
          productId: EntitlementConstants.proProductId,
          transactionId: 'mock_live_revoked',
          purchasedAtUtc: nowUtc.subtract(const Duration(days: 1)),
          verifiedAtUtc: nowUtc,
          revokedAtUtc: nowUtc,
          isRevoked: true,
          source: entitlementSource,
          hasStoreVerificationPayload: true,
        ),
        message: '永久 Pro 权益已退款或被撤销，已重新锁定。',
      ),
    );
  }

  void _emit(PurchaseEvent event) {
    if (!_isDisposed && !_eventController.isClosed) {
      _eventController.add(event);
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _eventController.close();
  }
}
