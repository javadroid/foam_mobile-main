import 'dart:async';
import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/basket/controller/remote_basket.dart';
import 'package:foam_mobile/core/Screens/basket/model/basket.dart';
import 'package:foam_mobile/core/Screens/basket/model/basket_quote.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/controllers/remote_services.dart';

class BasketProvider extends ChangeNotifier {
  List<BasketList> _basketItems = [];
  bool _isLoading = false;
  bool _isQuoteLoading = false;
  bool _isNoFolding = false;
  bool _hasUnsyncedChanges = false;
  bool _isSyncing = false;
  int _mutationVersion = 0;
  Timer? _syncDebounceTimer;
  BasketQuote? _currentQuote;
  BasketQuote? _lastKnownQuote;
  Map<String, int> _lastSyncedQuantities = {};
  DateTime? _lastSyncedAt;
  Future<bool>? _inFlightSync;

  List<BasketList> get basketItems => _basketItems;
  bool get isLoading => _isLoading;
  bool get isQuoteLoading => _isQuoteLoading;
  bool get isNoFolding => _isNoFolding;
  bool get hasUnsyncedChanges => _hasUnsyncedChanges;
  bool get isSyncing => _isSyncing;
  BasketQuote? get currentQuote => _currentQuote;

  bool get hasFreshBasket =>
      !_hasUnsyncedChanges &&
      _currentQuote != null &&
      _lastSyncedAt != null &&
      DateTime.now().difference(_lastSyncedAt!) < const Duration(seconds: 10);

  int get totalItems =>
      _basketItems.fold(0, (sum, item) => sum + item.quantity);

  int get localSubtotal =>
      _basketItems.fold(0, (sum, item) => sum + (item.price * item.quantity));

  int get totalAmount => (!_hasUnsyncedChanges && _currentQuote != null)
      ? _currentQuote!.subtotal
      : localSubtotal;

  int get foldingSurchargeTotal {
    if (!_isNoFolding || _basketItems.isEmpty) return 0;
    if (!_hasUnsyncedChanges && _currentQuote != null) {
      return _currentQuote!.foldingSurchargeTotal;
    }
    if (_lastKnownQuote != null &&
        _lastKnownQuote!.subtotal > 0 &&
        _lastKnownQuote!.foldingSurchargeTotal > 0) {
      final ratio =
          _lastKnownQuote!.foldingSurchargeTotal / _lastKnownQuote!.subtotal;
      return (localSubtotal * ratio).round();
    }
    return (localSubtotal * 0.15).round();
  }

  // Fallback = 2 legs × base leg fee (₦1,500); the live quote is authoritative.
  int get deliveryFee {
    if (_basketItems.isEmpty) return 0;
    return _currentQuote?.deliveryFee ?? _lastKnownQuote?.deliveryFee ?? 3000;
  }

  int get serviceFee {
    if (_basketItems.isEmpty) return 0;
    if (!_hasUnsyncedChanges && _currentQuote != null) {
      return _currentQuote!.serviceFee;
    }
    final sub = localSubtotal;
    return sub >= 2000 ? 300 : (sub * 0.05).round().clamp(100, 300);
  }

  int get totalPrice {
    if (_basketItems.isEmpty) return 0;
    if (!_hasUnsyncedChanges && _currentQuote != null) {
      return _currentQuote!.totalPrice;
    }
    return totalAmount +
        deliveryFee +
        serviceFee +
        (_isNoFolding ? foldingSurchargeTotal : 0);
  }

  void _recordSyncedState(List<BasketList> items, BasketQuote? quote) {
    _lastSyncedQuantities = {
      for (final i in items)
        if (i.quantity > 0) i.categoryId: i.quantity,
    };
    if (quote != null) {
      _lastKnownQuote = quote;
    }
    _lastSyncedAt = DateTime.now();
  }

  int getQuantity(String categoryId) {
    final item = _basketItems.firstWhere(
      (element) => element.categoryId == categoryId,
      orElse: () => BasketList(
          categoryId: categoryId,
          quantity: 0,
          name: '',
          price: 0,
          imageUrl: null),
    );
    return item.quantity;
  }

  /// Updates an item's quantity purely in local memory (zero network requests).
  /// Call [syncBasketAndQuote] when navigating to the Basket screen or via
  /// [scheduleDebouncedSync] from the Basket screen.
  void setLocalQuantity({
    required String categoryId,
    required int quantity,
    String? itemName,
    int? itemPrice,
    String? itemImageUrl,
  }) {
    final clamped = quantity.clamp(0, 500);
    final index =
        _basketItems.indexWhere((item) => item.categoryId == categoryId);

    if (clamped <= 0) {
      if (index != -1) {
        _basketItems.removeAt(index);
      } else {
        return;
      }
    } else if (index != -1) {
      final current = _basketItems[index];
      _basketItems[index] = BasketList(
        categoryId: current.categoryId,
        quantity: clamped,
        name: (itemName != null && itemName.isNotEmpty)
            ? itemName
            : current.name,
        price: itemPrice ?? current.price,
        imageUrl: itemImageUrl ?? current.imageUrl,
      );
    } else {
      _basketItems.add(BasketList(
        categoryId: categoryId,
        quantity: clamped,
        name: itemName ?? '',
        price: itemPrice ?? 0,
        imageUrl: itemImageUrl,
      ));
    }

    _mutationVersion++;
    _hasUnsyncedChanges = true;
    _currentQuote = null;
    notifyListeners();
  }

  /// Schedules a debounced bulk sync to the backend (used on BasketScreen so
  /// rapid taps/drags coalesce into a single API request + quote calculation).
  void scheduleDebouncedSync(
    GlobalKey<ScaffoldMessengerState> scaffoldKey, {
    BuildContext? context,
    Duration delay = const Duration(milliseconds: 250),
  }) {
    _syncDebounceTimer?.cancel();
    _syncDebounceTimer = Timer(delay, () {
      syncBasketAndQuote(scaffoldKey, context: context);
    });
  }

  /// Ensures any active or pending local basket edits are synced before checkout.
  Future<bool> flushPendingSync(
    GlobalKey<ScaffoldMessengerState> scaffoldKey, {
    BuildContext? context,
  }) async {
    _syncDebounceTimer?.cancel();
    if (_inFlightSync != null) {
      final ok = await _inFlightSync!;
      if (!ok) return false;
    }
    if (_hasUnsyncedChanges) {
      return syncBasketAndQuote(scaffoldKey, context: context);
    }
    return true;
  }

  /// Persists all local basket quantities in a single request and updates the
  /// authoritative quote from the server.
  Future<bool> syncBasketAndQuote(
    GlobalKey<ScaffoldMessengerState> scaffoldKey, {
    BuildContext? context,
  }) async {
    _syncDebounceTimer?.cancel();
    final syncVersion = _mutationVersion;
    final snapshot = List<BasketList>.from(_basketItems);
    final previousSnapshot = Map<String, int>.from(_lastSyncedQuantities);

    final future = () async {
      _isSyncing = true;
      _isQuoteLoading = true;
      notifyListeners();

      bool needsFollowUp = false;
      try {
        final res = await BasketClass.syncBasket(
          snapshot,
          _isNoFolding,
          scaffoldKey,
          previousQuantities: previousSnapshot,
          context: context,
        );

        if (res != null) {
          if (_mutationVersion == syncVersion) {
            if (res['basket'] != null && res['basket']['items'] != null) {
              final existingOrder = {
                for (var i = 0; i < _basketItems.length; i++)
                  _basketItems[i].categoryId: i
              };
              final updatedItems = List<BasketList>.from(
                (res['basket']['items'] as List)
                    .map((x) => BasketList.fromJson(x)),
              );
              updatedItems.sort((a, b) {
                final orderA = existingOrder[a.categoryId] ?? 999999;
                final orderB = existingOrder[b.categoryId] ?? 999999;
                return orderA.compareTo(orderB);
              });
              _basketItems = updatedItems;
            }

            if (_basketItems.isEmpty) {
              _currentQuote = BasketQuote.empty();
            } else if (res['quote'] != null) {
              _currentQuote = BasketQuote.fromJson(res['quote']);
            }

            _hasUnsyncedChanges = false;
            _recordSyncedState(_basketItems, _currentQuote);
          } else {
            // Record the server snapshot we actually applied so the next diff is accurate
            _lastSyncedQuantities = {
              for (final i in snapshot)
                if (i.quantity > 0) i.categoryId: i.quantity,
            };
            needsFollowUp = true;
          }
          return true;
        }
        return false;
      } finally {
        _isSyncing = false;
        _isQuoteLoading = false;
        _inFlightSync = null;
        notifyListeners();
        if (needsFollowUp) {
          scheduleDebouncedSync(
            scaffoldKey,
            context: context,
            delay: const Duration(milliseconds: 150),
          );
        }
      }
    }();

    _inFlightSync = future;
    return future;
  }

  Future<void> fetchQuote(
      {bool? noFolding, GlobalKey<ScaffoldMessengerState>? scaffoldKey}) async {
    // Never fetch a server quote while local edits are unsynced — the server
    // still holds old quantities and its response would revert the displayed price.
    if (_hasUnsyncedChanges) {
      return;
    }

    final requestVersion = _mutationVersion;
    final flag = noFolding ?? _isNoFolding;
    _isQuoteLoading = true;
    notifyListeners();

    final quote = await BasketClass.getQuote(flag, scaffoldKey: scaffoldKey);
    if (quote != null &&
        _mutationVersion == requestVersion &&
        !_hasUnsyncedChanges) {
      _currentQuote = quote;
      _lastKnownQuote = quote;
      _lastSyncedAt = DateTime.now();
    }
    _isQuoteLoading = false;
    notifyListeners();
  }

  Future<void> setNoFolding(bool value,
      {GlobalKey<ScaffoldMessengerState>? scaffoldKey}) async {
    _isNoFolding = value;
    notifyListeners();
    if (_hasUnsyncedChanges && scaffoldKey != null) {
      await syncBasketAndQuote(scaffoldKey);
    } else {
      await fetchQuote(noFolding: value, scaffoldKey: scaffoldKey);
    }
  }

  Future<void> fetchBasket(GlobalKey<ScaffoldMessengerState> scaffoldKey,
      {bool showLoading = true, bool refreshQuote = true}) async {
    // Never overwrite unsynced local selections with stale server state
    if (_hasUnsyncedChanges) {
      await syncBasketAndQuote(scaffoldKey);
      return;
    }

    if (showLoading) {
      _isLoading = true;
      notifyListeners();
    }

    final result = await BasketClass.getServices(scaffoldKey);
    if (result != null) {
      if (_basketItems.isNotEmpty) {
        final existingOrder = {
          for (var i = 0; i < _basketItems.length; i++)
            _basketItems[i].categoryId: i
        };
        result.sort((a, b) {
          final orderA = existingOrder[a.categoryId] ?? 999999;
          final orderB = existingOrder[b.categoryId] ?? 999999;
          return orderA.compareTo(orderB);
        });
      }
      _basketItems = result;
      if (refreshQuote) {
        if (_basketItems.isNotEmpty) {
          await fetchQuote(noFolding: _isNoFolding, scaffoldKey: scaffoldKey);
          _recordSyncedState(_basketItems, _currentQuote);
        } else {
          _currentQuote = BasketQuote.empty();
          _recordSyncedState(_basketItems, _currentQuote);
        }
      } else {
        _currentQuote = null;
        _recordSyncedState(_basketItems, null);
      }
    }

    if (showLoading) {
      _isLoading = false;
    }
    notifyListeners();
  }

  Future<void> addToBasket(
    BuildContext context,
    String serviceId,
    String categoryId,
    int quantity,
    GlobalKey<ScaffoldMessengerState> scaffoldKey, {
    String? itemName,
    int? itemPrice,
    String? itemImageUrl,
    bool refreshQuote = false,
  }) async {
    // Optimistic local update for instant UI responsiveness
    final index =
        _basketItems.indexWhere((item) => item.categoryId == categoryId);
    if (index != -1) {
      final current = _basketItems[index];
      _basketItems[index] = BasketList(
        categoryId: current.categoryId,
        quantity: current.quantity + quantity,
        name: current.name,
        price: current.price,
        imageUrl: current.imageUrl,
      );
      notifyListeners();
    } else if (itemName != null) {
      _basketItems.add(BasketList(
        categoryId: categoryId,
        quantity: quantity,
        name: itemName,
        price: itemPrice ?? 0,
        imageUrl: itemImageUrl,
      ));
      notifyListeners();
    }

    await ServicesClass.addToBasket(
        context, serviceId, categoryId, quantity, scaffoldKey);
    await fetchBasket(scaffoldKey,
        showLoading: false, refreshQuote: refreshQuote);
  }

  Future<void> updateQuantity(
    String categoryId,
    int quantity,
    GlobalKey<ScaffoldMessengerState> scaffoldKey, {
    bool refreshQuote = true,
  }) async {
    // Optimistic local update for instant UI responsiveness
    final index =
        _basketItems.indexWhere((item) => item.categoryId == categoryId);
    if (index != -1) {
      if (quantity <= 0) {
        _basketItems.removeAt(index);
      } else {
        final current = _basketItems[index];
        _basketItems[index] = BasketList(
          categoryId: current.categoryId,
          quantity: quantity,
          name: current.name,
          price: current.price,
          imageUrl: current.imageUrl,
        );
      }
      if (refreshQuote) {
        _isQuoteLoading = true;
      }
      notifyListeners();
    }

    final res = await BasketClass.updateQuantity(
      categoryId,
      quantity,
      scaffoldKey,
      noFolding: _isNoFolding,
    );

    if (res != null) {
      if (refreshQuote && res['quote'] != null) {
        _currentQuote = BasketQuote.fromJson(res['quote']);
      }
      if (res['basket'] != null && res['basket']['items'] != null) {
        final existingOrder = {
          for (var i = 0; i < _basketItems.length; i++)
            _basketItems[i].categoryId: i
        };
        final updatedItems = List<BasketList>.from(
          (res['basket']['items'] as List).map((x) => BasketList.fromJson(x)),
        );
        updatedItems.sort((a, b) {
          final orderA = existingOrder[a.categoryId] ?? 999999;
          final orderB = existingOrder[b.categoryId] ?? 999999;
          return orderA.compareTo(orderB);
        });
        _basketItems = updatedItems;
      }
      if (_basketItems.isEmpty) {
        _currentQuote = BasketQuote.empty();
      }
      _hasUnsyncedChanges = false;
      _recordSyncedState(_basketItems, _currentQuote);
      _isQuoteLoading = false;
      notifyListeners();
    } else {
      _isQuoteLoading = false;
      await fetchBasket(scaffoldKey,
          showLoading: false, refreshQuote: refreshQuote);
    }
  }

  Future<void> removeFromBasket(
    String categoryId,
    GlobalKey<ScaffoldMessengerState> scaffoldKey, {
    bool refreshQuote = true,
  }) async {
    // Optimistic local removal
    _basketItems.removeWhere((item) => item.categoryId == categoryId);
    if (refreshQuote) {
      _isQuoteLoading = true;
    }
    notifyListeners();

    final res = await BasketClass.removeItemByCategory(
      categoryId,
      scaffoldKey,
      noFolding: _isNoFolding,
    );

    if (res != null) {
      if (refreshQuote && res['quote'] != null) {
        _currentQuote = BasketQuote.fromJson(res['quote']);
      }
      if (res['basket'] != null && res['basket']['items'] != null) {
        final existingOrder = {
          for (var i = 0; i < _basketItems.length; i++)
            _basketItems[i].categoryId: i
        };
        final updatedItems = List<BasketList>.from(
          (res['basket']['items'] as List).map((x) => BasketList.fromJson(x)),
        );
        updatedItems.sort((a, b) {
          final orderA = existingOrder[a.categoryId] ?? 999999;
          final orderB = existingOrder[b.categoryId] ?? 999999;
          return orderA.compareTo(orderB);
        });
        _basketItems = updatedItems;
      }
      if (_basketItems.isEmpty) {
        _currentQuote = BasketQuote.empty();
      }
      _hasUnsyncedChanges = false;
      _recordSyncedState(_basketItems, _currentQuote);
      _isQuoteLoading = false;
      notifyListeners();
    } else {
      _isQuoteLoading = false;
      await fetchBasket(scaffoldKey,
          showLoading: false, refreshQuote: refreshQuote);
    }
  }

  Future<void> clearBasket(
      GlobalKey<ScaffoldMessengerState> scaffoldKey) async {
    _syncDebounceTimer?.cancel();
    _mutationVersion++;
    _hasUnsyncedChanges = false;
    await BasketClass.clearBasket(scaffoldKey);
    _basketItems = [];
    _currentQuote = BasketQuote.empty();
    _lastKnownQuote = BasketQuote.empty();
    _lastSyncedQuantities = {};
    _lastSyncedAt = DateTime.now();
    notifyListeners();
  }

  @override
  void dispose() {
    _syncDebounceTimer?.cancel();
    super.dispose();
  }
}
