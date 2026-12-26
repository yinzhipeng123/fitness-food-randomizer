import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

import '../../core/constants/entitlement_constants.dart';
import '../../domain/entities/entitlement.dart';
import '../../domain/repositories/purchase_service.dart';

/// Production StoreKit / platform [PurchaseService] backed by Flutter's
/// official `in_app_purchase` plugin (StoreKit 2 by default on iOS 15+).
///
/// Honest behavior:
/// - Never hardcodes product prices (always reads `ProductDetails.price`).
/// - Never fakes Pro ownership when App Store Connect products are missing or
///   when running on unsupported desktop platforms.
/// - Queries StoreKit 2 `Transaction.currentEntitlements` on iOS/macOS to
///   verify live ownership and detect Apple refunds/revocations.
class StoreKitPurchaseService implements PurchaseService {
  StoreKitPurchaseService({InAppPurchase? inAppPurchase})
    : _inAppPurchaseOverride = inAppPurchase {
    if (_isStorePlatformSupported) {
      _subscribeToPurchaseStream();
    }
  }

  final InAppPurchase? _inAppPurchaseOverride;
  final StreamController<PurchaseEvent> _eventController =
      StreamController<PurchaseEvent>.broadcast();

  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  ProductDetails? _cachedProProductDetails;
  bool _isDisposed = false;

  @override
  bool get isMockService => false;

  @override
  Stream<PurchaseEvent> get purchaseEvents => _eventController.stream;

  bool get _isStorePlatformSupported {
    if (_inAppPurchaseOverride != null) return true;
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.android;
  }

  bool get _isApplePlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  InAppPurchase get _iap => _inAppPurchaseOverride ?? InAppPurchase.instance;

  void _subscribeToPurchaseStream() {
    try {
      _purchaseSubscription = _iap.purchaseStream.listen(
        _handlePurchaseUpdates,
        onError: (Object error) {
          _emitEvent(
            PurchaseEvent(
              type: PurchaseEventType.failed,
              message: '应用商店交易监听异常，请稍后重试。',
              errorCode: error.toString(),
            ),
          );
        },
      );
    } catch (_) {
      // Unsupported host environment (e.g. unit test VM without platform channel).
    }
  }

  @override
  Future<bool> isStoreAvailable() async {
    if (!_isStorePlatformSupported) {
      return false;
    }
    try {
      return await _iap.isAvailable().timeout(
        EntitlementConstants.storeQueryTimeout,
        onTimeout: () => false,
      );
    } catch (_) {
      return false;
    }
  }

  @override
  Future<ProductQueryResult> queryProProduct() async {
    if (!_isStorePlatformSupported) {
      return const ProductQueryResult(
        status: ProductQueryStatus.storeUnavailable,
        message: '当前平台不支持 App Store 内购，请在 iOS 真机或配置 StoreKit 后查看真实价格。',
      );
    }

    final bool available = await isStoreAvailable();
    if (!available) {
      return const ProductQueryResult(
        status: ProductQueryStatus.storeUnavailable,
        message: '当前无法连接 App Store，请检查网络或设备内购权限后重试。',
      );
    }

    try {
      final ProductDetailsResponse response = await _iap
          .queryProductDetails(<String>{EntitlementConstants.proProductId})
          .timeout(EntitlementConstants.storeQueryTimeout);

      if (response.error != null) {
        return ProductQueryResult(
          status: ProductQueryStatus.error,
          message: '获取 App Store 商品信息失败（${response.error!.code}），请稍后重试。',
        );
      }

      ProductDetails? matched;
      for (final ProductDetails details in response.productDetails) {
        if (details.id == EntitlementConstants.proProductId) {
          matched = details;
          break;
        }
      }

      if (matched == null) {
        _cachedProProductDetails = null;
        return const ProductQueryResult(
          status: ProductQueryStatus.notFound,
          message:
              '暂未从 App Store 获取到商品（${EntitlementConstants.proProductId}），'
              '请确认 App Store Connect 内购商品已创建并生效后重试。',
        );
      }

      _cachedProProductDetails = matched;
      return ProductQueryResult(
        status: ProductQueryStatus.loaded,
        product: StoreProductInfo(
          id: matched.id,
          title: matched.title,
          description: matched.description,
          formattedPrice: matched.price,
          rawPrice: matched.rawPrice,
          currencyCode: matched.currencyCode,
          isStoreLive: true,
        ),
      );
    } on TimeoutException {
      return const ProductQueryResult(
        status: ProductQueryStatus.storeUnavailable,
        message: '连接 App Store 获取商品价格超时，请检查网络后重试。',
      );
    } catch (_) {
      return const ProductQueryResult(
        status: ProductQueryStatus.error,
        message: '查询 App Store 商品信息时发生异常，请稍后重试。',
      );
    }
  }

  @override
  Future<PurchaseActionResult> purchasePro() async {
    if (!_isStorePlatformSupported) {
      return const PurchaseActionResult(
        status: PurchaseActionStatus.storeUnavailable,
        message: '当前平台不支持 App Store 购买。',
      );
    }

    if (_cachedProProductDetails == null) {
      final ProductQueryResult query = await queryProProduct();
      if (query.status != ProductQueryStatus.loaded ||
          _cachedProProductDetails == null) {
        return PurchaseActionResult(
          status: query.status == ProductQueryStatus.notFound
              ? PurchaseActionStatus.productNotFound
              : PurchaseActionStatus.storeUnavailable,
          message: query.message ?? '无法发起购买，请先确认 App Store 商品信息已加载。',
        );
      }
    }

    try {
      final PurchaseParam param = PurchaseParam(
        productDetails: _cachedProProductDetails!,
      );
      final bool initiated = await _iap.buyNonConsumable(purchaseParam: param);
      if (!initiated) {
        return const PurchaseActionResult(
          status: PurchaseActionStatus.failed,
          message: '未能发起 App Store 购买请求，请稍后重试。',
        );
      }
      return const PurchaseActionResult(
        status: PurchaseActionStatus.initiated,
        message: '已调起 App Store 购买确认。',
      );
    } catch (_) {
      return const PurchaseActionResult(
        status: PurchaseActionStatus.failed,
        message: '发起 App Store 购买时发生异常，请检查网络与 Apple 账户后重试。',
      );
    }
  }

  @override
  Future<PurchaseActionResult> restorePurchases() async {
    if (!_isStorePlatformSupported) {
      return const PurchaseActionResult(
        status: PurchaseActionStatus.storeUnavailable,
        message: '当前平台不支持恢复 App Store 购买记录。',
      );
    }

    final bool available = await isStoreAvailable();
    if (!available) {
      return const PurchaseActionResult(
        status: PurchaseActionStatus.storeUnavailable,
        message: '当前无法连接 App Store，请检查网络后再试。',
      );
    }

    try {
      await _iap.restorePurchases().timeout(
        EntitlementConstants.storeQueryTimeout,
      );
      return const PurchaseActionResult(
        status: PurchaseActionStatus.initiated,
        message: '已向 App Store 请求恢复购买记录。',
      );
    } on TimeoutException {
      return const PurchaseActionResult(
        status: PurchaseActionStatus.storeUnavailable,
        message: '恢复购买请求超时，请检查网络后重试。',
      );
    } catch (_) {
      return const PurchaseActionResult(
        status: PurchaseActionStatus.failed,
        message: '恢复购买失败，请确认已登录原购买 Apple 账户并稍后重试。',
      );
    }
  }

  @override
  Future<EntitlementCheckResult> verifyCurrentEntitlements({
    VerifiedProEntitlement? cachedEntitlement,
  }) async {
    if (!_isStorePlatformSupported) {
      return const EntitlementCheckResult(
        status: EntitlementCheckStatus.storeUnavailable,
        message: '当前平台不可访问 StoreKit。',
      );
    }

    if (!_isApplePlatform) {
      return const EntitlementCheckResult(
        status: EntitlementCheckStatus.storeUnavailable,
        message: '非 Apple 平台暂未启用 StoreKit 2 权益查询。',
      );
    }

    try {
      // Ensure StoreKit platform is registered before reading SK2Transaction.
      final bool available = await isStoreAvailable();
      if (!available) {
        return const EntitlementCheckResult(
          status: EntitlementCheckStatus.storeUnavailable,
          message: '当前无法连接 App Store 验证权益。',
        );
      }

      final List<SK2Transaction> currentEntitlements = await SK2Transaction
          .currentEntitlements()
          .timeout(EntitlementConstants.storeQueryTimeout);

      final DateTime nowUtc = DateTime.now().toUtc();
      for (final SK2Transaction tx in currentEntitlements) {
        if (tx.productId != EntitlementConstants.proProductId) {
          continue;
        }
        final DateTime? revokedAt = _extractRevocationDate(
          tx.jsonRepresentation,
        );
        if (revokedAt != null) {
          return EntitlementCheckResult(
            status: EntitlementCheckStatus.revoked,
            entitlement: VerifiedProEntitlement(
              productId: tx.productId,
              transactionId: tx.id,
              originalTransactionId: tx.originalId,
              purchasedAtUtc: _parseEpochMillis(tx.purchaseDate) ?? nowUtc,
              verifiedAtUtc: nowUtc,
              revokedAtUtc: revokedAt,
              isRevoked: true,
              source: EntitlementSource.storeKitVerified,
              hasStoreVerificationPayload: _hasSk2Payload(tx),
            ),
            message: '检测到永久 Pro 购买权益已被退款或撤销。',
          );
        }

        if (_hasSk2Payload(tx)) {
          return EntitlementCheckResult(
            status: EntitlementCheckStatus.entitled,
            entitlement: VerifiedProEntitlement(
              productId: tx.productId,
              transactionId: tx.id,
              originalTransactionId: tx.originalId,
              purchasedAtUtc: _parseEpochMillis(tx.purchaseDate) ?? nowUtc,
              verifiedAtUtc: nowUtc,
              source: EntitlementSource.storeKitVerified,
              hasStoreVerificationPayload: true,
            ),
          );
        }
      }

      // Not present in StoreKit 2 currentEntitlements: check full history for
      // explicit revocation or handle previously cached Pro being revoked.
      try {
        final List<SK2Transaction> allTransactions = await SK2Transaction
            .transactions()
            .timeout(EntitlementConstants.storeQueryTimeout);
        for (final SK2Transaction tx in allTransactions) {
          if (tx.productId != EntitlementConstants.proProductId) continue;
          final DateTime? revokedAt = _extractRevocationDate(
            tx.jsonRepresentation,
          );
          if (revokedAt != null) {
            return EntitlementCheckResult(
              status: EntitlementCheckStatus.revoked,
              entitlement: VerifiedProEntitlement(
                productId: tx.productId,
                transactionId: tx.id,
                originalTransactionId: tx.originalId,
                purchasedAtUtc: _parseEpochMillis(tx.purchaseDate) ?? nowUtc,
                verifiedAtUtc: nowUtc,
                revokedAtUtc: revokedAt,
                isRevoked: true,
                source: EntitlementSource.storeKitVerified,
                hasStoreVerificationPayload: _hasSk2Payload(tx),
              ),
              message: '检测到永久 Pro 购买已退款或权益被撤销，请重新购买后继续使用。',
            );
          }
        }
      } catch (_) {
        // Ignore secondary history inspection failures.
      }

      if (cachedEntitlement != null &&
          cachedEntitlement.source == EntitlementSource.storeKitVerified &&
          !cachedEntitlement.isRevoked) {
        return EntitlementCheckResult(
          status: EntitlementCheckStatus.revoked,
          entitlement: cachedEntitlement.copyWith(
            isRevoked: true,
            revokedAtUtc: nowUtc,
            verifiedAtUtc: nowUtc,
          ),
          message: '当前 Apple 账户下未检测到有效的永久 Pro 权益（可能已退款或切换账户）。',
        );
      }

      return const EntitlementCheckResult(
        status: EntitlementCheckStatus.notEntitled,
      );
    } on TimeoutException {
      return const EntitlementCheckResult(
        status: EntitlementCheckStatus.queryFailed,
        message: '确认 App Store 购买权益超时，请稍后重试。',
      );
    } catch (_) {
      return const EntitlementCheckResult(
        status: EntitlementCheckStatus.queryFailed,
        message: '确认 App Store 购买权益时发生异常，请检查网络或账户状态。',
      );
    }
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final PurchaseDetails purchase in purchases) {
      if (purchase.productID != EntitlementConstants.proProductId) {
        if (purchase.pendingCompletePurchase) {
          await _safeCompletePurchase(purchase);
        }
        continue;
      }

      switch (purchase.status) {
        case PurchaseStatus.pending:
          _emitEvent(
            const PurchaseEvent(
              type: PurchaseEventType.pending,
              message: '购买正在处理中，请完成 App Store 确认…',
            ),
          );
        case PurchaseStatus.canceled:
          if (purchase.pendingCompletePurchase) {
            await _safeCompletePurchase(purchase);
          }
          _emitEvent(
            const PurchaseEvent(
              type: PurchaseEventType.canceled,
              message: '已取消购买，未产生扣费。',
            ),
          );
        case PurchaseStatus.error:
          if (purchase.pendingCompletePurchase) {
            await _safeCompletePurchase(purchase);
          }
          _emitEvent(
            PurchaseEvent(
              type: PurchaseEventType.failed,
              message:
                  '购买未能完成（${purchase.error?.message ?? '请检查网络或付款方式'}）。',
              errorCode: purchase.error?.code,
            ),
          );
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final bool hasVerificationPayload =
              purchase.verificationData.localVerificationData.isNotEmpty ||
              purchase.verificationData.serverVerificationData.isNotEmpty;
          final DateTime nowUtc = DateTime.now().toUtc();
          final DateTime? revokedAt = _extractRevocationDate(
            purchase.verificationData.localVerificationData,
          );

          if (purchase.pendingCompletePurchase) {
            await _safeCompletePurchase(purchase);
          }

          if (!hasVerificationPayload) {
            _emitEvent(
              const PurchaseEvent(
                type: PurchaseEventType.failed,
                message: '未收到有效的 Apple 交易验证凭据，无法解锁。',
                errorCode: 'missing_verification_payload',
              ),
            );
            continue;
          }

          if (revokedAt != null) {
            _emitEvent(
              PurchaseEvent(
                type: PurchaseEventType.revoked,
                entitlement: VerifiedProEntitlement(
                  productId: purchase.productID,
                  transactionId: purchase.purchaseID,
                  purchasedAtUtc:
                      _parseEpochMillis(purchase.transactionDate) ?? nowUtc,
                  verifiedAtUtc: nowUtc,
                  revokedAtUtc: revokedAt,
                  isRevoked: true,
                  source: EntitlementSource.storeKitVerified,
                  hasStoreVerificationPayload: true,
                ),
                message: '该笔永久 Pro 购买已退款或被撤销，无法解锁。',
              ),
            );
            continue;
          }

          final VerifiedProEntitlement verified = VerifiedProEntitlement(
            productId: purchase.productID,
            transactionId: purchase.purchaseID,
            purchasedAtUtc:
                _parseEpochMillis(purchase.transactionDate) ?? nowUtc,
            verifiedAtUtc: nowUtc,
            source: EntitlementSource.storeKitVerified,
            hasStoreVerificationPayload: true,
          );
          _emitEvent(
            PurchaseEvent(
              type: purchase.status == PurchaseStatus.restored
                  ? PurchaseEventType.restored
                  : PurchaseEventType.purchased,
              entitlement: verified,
              message: purchase.status == PurchaseStatus.restored
                  ? '已恢复永久 Pro 权益！'
                  : '购买成功，已永久解锁全部功能！',
            ),
          );
      }
    }
  }

  Future<void> _safeCompletePurchase(PurchaseDetails purchase) async {
    try {
      await _iap.completePurchase(purchase);
    } catch (_) {
      // StoreKit will redeliver unfinished transactions on next launch.
    }
  }

  bool _hasSk2Payload(SK2Transaction tx) {
    return (tx.receiptData != null && tx.receiptData!.isNotEmpty) ||
        (tx.jsonRepresentation != null && tx.jsonRepresentation!.isNotEmpty) ||
        tx.id.isNotEmpty;
  }

  DateTime? _parseEpochMillis(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final int? ms = int.tryParse(raw);
    if (ms == null || ms <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  DateTime? _extractRevocationDate(String? rawJson) {
    if (rawJson == null || rawJson.isEmpty) return null;
    try {
      final Object? decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return null;
      final Object? rev = decoded['revocationDate'];
      if (rev == null) return null;
      if (rev is num && rev > 0) {
        final int ms = rev > 100000000000 ? rev.round() : (rev * 1000).round();
        return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
      }
      if (rev is String && rev.isNotEmpty) {
        return DateTime.tryParse(rev)?.toUtc();
      }
    } catch (_) {
      // Non-JSON verification payload (e.g. StoreKit 1 base64 receipt).
    }
    return null;
  }

  void _emitEvent(PurchaseEvent event) {
    if (!_isDisposed && !_eventController.isClosed) {
      _eventController.add(event);
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _purchaseSubscription?.cancel();
    _eventController.close();
  }
}
