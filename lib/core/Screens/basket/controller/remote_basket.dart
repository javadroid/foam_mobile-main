import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/basket/model/basket.dart';
import 'package:foam_mobile/core/Screens/basket/model/basket_quote.dart';
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/core/intro_screens/onboarding_screen.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/authentication/model/log_out_model.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/widgets/message_handler.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

class BasketClass {
  static Future<BasketQuote?> getQuote(
    bool noFolding, {
    GlobalKey<ScaffoldMessengerState>? scaffoldKey,
    BuildContext? context,
  }) async {
    try {
      final res = await http.post(
        Uri.parse("${Constants.url}/api/user/basket/quote"),
        headers: {
          "Authorization": "Bearer ${HiveClass.getToken()}",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: jsonEncode({"noFolding": noFolding}),
      );

      if (res.statusCode == 401 && context != null) {
        LogoutClass.logOut2(context);
        return null;
      }

      if (res.statusCode == 200 || res.statusCode == 201) {
        debugPrint("Basket quote: ${res.body}");
        return basketQuoteFromJson(res.body);
      } else {
        debugPrint("Failed to get quote: ${res.statusCode} ${res.body}");
        if (scaffoldKey != null) {
          MyMessageHandler.showSnackBar(
              scaffoldKey, "Failed to calculate quote");
        }
        return null;
      }
    } catch (e) {
      debugPrint("Error fetching quote: $e");
      if (scaffoldKey != null) {
        MyMessageHandler.showSnackBar(scaffoldKey, "Failed to calculate quote");
      }
      return null;
    }
  }

  static Future<List<BasketList>?> getServices(
      GlobalKey<ScaffoldMessengerState> scaffoldKey,
      [BuildContext? context]) async {
    try {
      final res = await http.get(
        Uri.parse(
          "${Constants.url}/api/user/basket",
        ),
        headers: {
          // here you get authorize by adding the token like a key to the header to have answers
          "Authorization": "Bearer ${HiveClass.getToken()}",
          "Accept": "application/json",
          'Content-Type': 'application/json'
        },
      );

      if (res.statusCode == 401 && context != null) {
        LogoutClass.logOut2(context);
        return null;
      }

      var response = res.body;
      if (res.statusCode == 200 || res.statusCode == 201) {
        // MyMessageHandler.showSnackBar(scaffoldKey, "Basket loaded");
        debugPrint(response.toString());
        return basketListFromJson(response);
      } else {
        debugPrint(res.reasonPhrase.toString());
        debugPrint(res.statusCode.toString());
        debugPrint(res.headers.toString());
        debugPrint(res.body);
        MyMessageHandler.showSnackBar(scaffoldKey, "Failed to load Basket");
        return null;
      }
    } catch (e) {
      debugPrint(e.toString());
      MyMessageHandler.showSnackBar(scaffoldKey, "Failed to load Basket");
      return [];
    }
  }

  static Future<Map<String, dynamic>?> updateQuantity(
    String categoryId,
    int quantity,
    GlobalKey<ScaffoldMessengerState> scaffoldKey, {
    bool noFolding = false,
    BuildContext? context,
  }) async {
    try {
      final res = await http.put(
        Uri.parse("${Constants.url}/api/user/basket/category/$categoryId"),
        headers: {
          "Authorization": "Bearer ${HiveClass.getToken()}",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "quantity": quantity,
          "noFolding": noFolding,
        }),
      );

      if (res.statusCode == 401 && context != null) {
        LogoutClass.logOut2(context);
        return null;
      }

      if (res.statusCode == 200 || res.statusCode == 201) {
        debugPrint("Quantity updated: ${res.body}");
        final data = jsonDecode(res.body);
        return data is Map<String, dynamic> ? data : null;
      } else {
        debugPrint("Failed to update quantity: ${res.statusCode}");
        MyMessageHandler.showSnackBar(scaffoldKey, "Failed to update quantity");
        return null;
      }
    } catch (e) {
      debugPrint("Error updating quantity: $e");
      MyMessageHandler.showSnackBar(scaffoldKey, "Error updating quantity");
      return null;
    }
  }

  static Future<Map<String, dynamic>?> removeItemByCategory(
    String categoryId,
    GlobalKey<ScaffoldMessengerState> scaffoldKey, {
    bool noFolding = false,
    BuildContext? context,
  }) async {
    try {
      final res = await http.delete(
        Uri.parse("${Constants.url}/api/user/basket/category/$categoryId"),
        headers: {
          "Authorization": "Bearer ${HiveClass.getToken()}",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "noFolding": noFolding,
        }),
      );

      if (res.statusCode == 401 && context != null) {
        LogoutClass.logOut2(context);
        return null;
      }

      if (res.statusCode == 200 || res.statusCode == 201) {
        debugPrint("Item removed: ${res.body}");
        final data = jsonDecode(res.body);
        return data is Map<String, dynamic> ? data : null;
      } else {
        debugPrint("Failed to remove item: ${res.statusCode}");
        MyMessageHandler.showSnackBar(scaffoldKey, "Failed to remove item");
        return null;
      }
    } catch (e) {
      debugPrint("Error removing item: $e");
      MyMessageHandler.showSnackBar(scaffoldKey, "Error removing item");
      return null;
    }
  }

  static bool _syncEndpointUnsupported = false;

  static Future<Map<String, dynamic>?> _syncBasketViaLegacyDiff(
    List<BasketList> items,
    bool noFolding,
    GlobalKey<ScaffoldMessengerState> scaffoldKey, {
    Map<String, int>? previousQuantities,
    BuildContext? context,
  }) async {
    final positiveItems = items.where((i) => i.quantity > 0).toList();

    if (previousQuantities != null) {
      final currentMap = <String, int>{
        for (final i in positiveItems) i.categoryId: i.quantity,
      };

      final removedIds = previousQuantities.keys
          .where((id) => !currentMap.containsKey(id))
          .toList();
      final changedEntries = currentMap.entries
          .where((e) => previousQuantities[e.key] != e.value)
          .toList();

      if (removedIds.isEmpty && changedEntries.isEmpty) {
        return {};
      }

      final futures = <Future<Map<String, dynamic>?>>[
        ...removedIds.map(
          (id) => removeItemByCategory(
            id,
            scaffoldKey,
            noFolding: noFolding,
            context: context,
          ),
        ),
        ...changedEntries.map(
          (e) => updateQuantity(
            e.key,
            e.value,
            scaffoldKey,
            noFolding: noFolding,
            context: context,
          ),
        ),
      ];

      final results = await Future.wait(futures);
      if (results.any((r) => r == null)) {
        return null;
      }

      // Single diff call already returns the fresh { basket, quote } in 1 HTTP request.
      if (results.length == 1 && results.first?['quote'] != null) {
        return results.first;
      }

      Map<String, dynamic>? lastBasket;
      for (final r in results) {
        if (r?['basket'] != null) {
          lastBasket = r!['basket'] as Map<String, dynamic>;
        }
      }

      final quote = await getQuote(
        noFolding,
        scaffoldKey: scaffoldKey,
        context: context,
      );
      return {
        if (quote != null) "quote": quote.toJson(),
        if (lastBasket != null) "basket": lastBasket,
      };
    }

    // No prior snapshot known: clear once then insert positive items in parallel.
    await clearBasket(scaffoldKey, context, true);
    if (positiveItems.isEmpty) {
      return {
        "basket": {"items": []},
        "quote": BasketQuote.empty().toJson(),
      };
    }

    final results = await Future.wait(
      positiveItems.map(
        (i) => updateQuantity(
          i.categoryId,
          i.quantity,
          scaffoldKey,
          noFolding: noFolding,
          context: context,
        ),
      ),
    );
    if (results.any((r) => r == null)) {
      return null;
    }

    if (results.length == 1 && results.first?['quote'] != null) {
      return results.first;
    }

    final quote = await getQuote(
      noFolding,
      scaffoldKey: scaffoldKey,
      context: context,
    );
    return {
      if (quote != null) "quote": quote.toJson(),
    };
  }

  static Future<Map<String, dynamic>?> syncBasket(
    List<BasketList> items,
    bool noFolding,
    GlobalKey<ScaffoldMessengerState> scaffoldKey, {
    Map<String, int>? previousQuantities,
    BuildContext? context,
  }) async {
    try {
      if (_syncEndpointUnsupported) {
        return _syncBasketViaLegacyDiff(
          items,
          noFolding,
          scaffoldKey,
          previousQuantities: previousQuantities,
          context: context,
        );
      }

      final payload = {
        "items": items
            .where((i) => i.quantity > 0)
            .map((i) => {
                  "categoryId": i.categoryId,
                  "quantity": i.quantity,
                })
            .toList(),
        "noFolding": noFolding,
      };

      final res = await http.put(
        Uri.parse("${Constants.url}/api/user/basket/sync"),
        headers: {
          "Authorization": "Bearer ${HiveClass.getToken()}",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: jsonEncode(payload),
      );

      if (res.statusCode == 401 && context != null) {
        LogoutClass.logOut2(context);
        return null;
      }

      if (res.statusCode == 200 || res.statusCode == 201) {
        debugPrint("Basket synced: ${res.body}");
        final data = jsonDecode(res.body);
        return data is Map<String, dynamic> ? data : null;
      }

      // Graceful fallback if the backend has not yet been deployed with PUT /sync.
      // Cache this so subsequent syncs skip the wasted 404 round-trip.
      if (res.statusCode == 404) {
        _syncEndpointUnsupported = true;
        debugPrint("PUT /api/user/basket/sync returned 404; using legacy diff fallback");
        return _syncBasketViaLegacyDiff(
          items,
          noFolding,
          scaffoldKey,
          previousQuantities: previousQuantities,
          context: context,
        );
      }

      debugPrint("Failed to sync basket: ${res.statusCode} ${res.body}");
      MyMessageHandler.showSnackBar(scaffoldKey, "Failed to update basket");
      return null;
    } catch (e) {
      debugPrint("Error syncing basket: $e");
      MyMessageHandler.showSnackBar(scaffoldKey, "Failed to update basket");
      return null;
    }
  }

  static Future<void> clearBasket(
    GlobalKey<ScaffoldMessengerState> scaffoldKey, [
    BuildContext? context,
    bool silent = false,
  ]) async {
    try {
      final res = await http.delete(
        Uri.parse("${Constants.url}/api/user/basket/"),
        headers: {
          "Authorization": "Bearer ${HiveClass.getToken()}",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
      );

      if (res.statusCode == 401 && context != null) {
        LogoutClass.logOut2(context);
        return;
      }

      if (res.statusCode == 200 || res.statusCode == 201) {
        if (!silent) {
          MyMessageHandler.showSnackBar(scaffoldKey, "Basket cleared");
        }
      } else {
        debugPrint("Failed to clear basket: ${res.statusCode}");
        if (!silent) {
          MyMessageHandler.showSnackBar(scaffoldKey, "Failed to clear basket");
        }
      }
    } catch (e) {
      debugPrint("Error clearing basket: $e");
      if (!silent) {
        MyMessageHandler.showSnackBar(scaffoldKey, "Error clearing basket");
      }
    }
  }
}
