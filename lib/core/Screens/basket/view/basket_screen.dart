import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/basket/view/pickup_address_screen.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/views/services_screen.dart';
import 'package:foam_mobile/core/Screens/main_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/utils/shimmer_effect.dart';
import 'package:foam_mobile/core/provider/basket_provider.dart';
import 'package:foam_mobile/widgets/slider_quantity_selector.dart';
import 'package:provider/provider.dart';

class BasketScreen extends StatefulWidget {
  final VoidCallback? toHome;

  const BasketScreen({super.key, this.toHome});

  static const String id = '/basket_screen';

  @override
  State<BasketScreen> createState() => _BasketScreenState();
}

class _BasketScreenState extends State<BasketScreen> {
  final GlobalKey<ScaffoldMessengerState> scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();
  bool isLoaded = false;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final basketProvider =
          Provider.of<BasketProvider>(context, listen: false);
      if (basketProvider.hasUnsyncedChanges) {
        await basketProvider.syncBasketAndQuote(scaffoldKey);
      } else if (!basketProvider.hasFreshBasket) {
        await basketProvider.fetchBasket(scaffoldKey);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final basketProvider = Provider.of<BasketProvider>(context);
    final basket = basketProvider.basketItems;
    final totalAmount = basketProvider.totalAmount;
    final deliveryCharge = basketProvider.deliveryFee;
    final noFoldingSurcharge = basketProvider.foldingSurchargeTotal;
    final totalPrice = basketProvider.totalPrice;
    final isNoFolding = basketProvider.isNoFolding;
    final isQuoteLoading = basketProvider.isQuoteLoading;
    final isInitialQuotePending = basketProvider.currentQuote == null &&
        !basketProvider.hasUnsyncedChanges &&
        isQuoteLoading;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        } else if (widget.toHome != null) {
          widget.toHome!();
        } else {
          Navigator.pushReplacementNamed(context, MainScreen.id);
        }
      },
      child: ScaffoldMessenger(
        key: scaffoldKey,
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            elevation: 0,
            scrolledUnderElevation: 0,
            backgroundColor: AppColors.background,
            surfaceTintColor: Colors.transparent,
            leadingWidth: 64,
            leading: Center(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: Icon(
                    Icons.arrow_back,
                    color: AppColors.onSurface,
                    size: 20,
                  ),
                  onPressed: () {
                    if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    } else if (widget.toHome != null) {
                      widget.toHome!();
                    } else {
                      Navigator.pushReplacementNamed(context, MainScreen.id);
                    }
                  },
                ),
              ),
            ),
            titleSpacing: 0,
            title: Text(
              'Basket',
              overflow: TextOverflow.ellipsis,
              style: FoamText.headlineMd(color: AppColors.onSurface),
            ),
            actions: [
              if (basket.isNotEmpty)
                TextButton(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: FoamRadius.allLg,
                        ),
                        title: Text(
                          'Clear Cart',
                          style: FoamText.titleLg(color: AppColors.onSurface),
                        ),
                        content: Text(
                          'Are you sure you want to remove all items from your basket?',
                          style: FoamText.bodyMd(
                              color: AppColors.onSurfaceVariant),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text(
                              'Cancel',
                              style: FoamText.labelLg(
                                  color: AppColors.onSurfaceVariant),
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.error,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: FoamRadius.allSm,
                              ),
                            ),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(
                              'Clear',
                              style: FoamText.labelLg(
                                  color: AppColors.onError),
                            ),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      await basketProvider.clearBasket(scaffoldKey);
                    }
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: AppColors.error,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Clear Cart',
                        style: FoamText.labelMd(color: AppColors.error),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          body: basketProvider.isLoading
              ? ShimmerEffect().basketLoadingCard()
              : basket.isEmpty
                  ? Center(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 24),
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: FoamRadius.allXl,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.primaryTint,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.shopping_basket_outlined,
                                size: 24,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Your basket is empty',
                              textAlign: TextAlign.center,
                              style: FoamText.titleLg(
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Add laundry items from the catalog to schedule a pickup.',
                              textAlign: TextAlign.center,
                              style: FoamText.bodyMd(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 12),
                            InkWell(
                              onTap: () {
                                Navigator.pushNamed(context, ServicesScreen.id);
                              },
                              borderRadius: FoamRadius.all,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryTint,
                                  borderRadius: FoamRadius.all,
                                ),
                                child: Text(
                                  'Browse Services',
                                  style: FoamText.labelLg(
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      child: Column(
                        children: [
                          ListView.builder(
                            shrinkWrap: true,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: basket.length + 1,
                            itemBuilder: ((context, index) {
                              if (index == 0) {
                                return Container(
                                  margin:
                                      const EdgeInsets.fromLTRB(24, 8, 24, 8),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceContainerLowest,
                                    borderRadius: FoamRadius.allXl,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryTint,
                                          borderRadius: FoamRadius.allLg,
                                        ),
                                        child: Icon(
                                          Icons.checkroom_outlined,
                                          size: 20,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Skip folding?',
                                              style: FoamText.titleMd(
                                                color: AppColors.onSurface,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              isNoFolding
                                                  ? 'Returned un-folded on hangers'
                                                  : 'Neatly folded & wrapped packaging',
                                              style: FoamText.bodyMd(
                                                color:
                                                    AppColors.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(
                                        height: 24,
                                        width: 40,
                                        child: FittedBox(
                                          fit: BoxFit.contain,
                                          child: Switch.adaptive(
                                            value: isNoFolding,
                                            onChanged: isQuoteLoading
                                                ? null
                                                : (value) async {
                                                    await basketProvider
                                                        .setNoFolding(
                                                      value,
                                                      scaffoldKey: scaffoldKey,
                                                    );
                                                  },
                                            activeThumbColor:
                                                AppColors.onPrimary,
                                            activeTrackColor:
                                                AppColors.primary,
                                            inactiveThumbColor: AppColors
                                                .surfaceContainerLowest,
                                            inactiveTrackColor: AppColors
                                                .surfaceContainerHighest,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }
                              final item = basket[index - 1];
                              return Container(
                                margin: const EdgeInsets.symmetric(
                                    horizontal: 24, vertical: 6),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerLowest,
                                  borderRadius: FoamRadius.allXl,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 40,
                                                height: 40,
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      FoamRadius.allLg,
                                                  color:
                                                      AppColors.primaryTint,
                                                  image: (item.imageUrl !=
                                                          null)
                                                      ? DecorationImage(
                                                          image: NetworkImage(
                                                            item.imageUrl!,
                                                          ),
                                                          fit: BoxFit.cover,
                                                        )
                                                      : null,
                                                ),
                                                child: (item.imageUrl == null)
                                                    ? Icon(
                                                        Icons.image_not_supported,
                                                        color: AppColors
                                                            .primary,
                                                      )
                                                    : null,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      item.name.trimRight(),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: FoamText.titleMd(
                                                        color: AppColors
                                                            .onSurface,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Row(
                                                      children: [
                                                        Text(
                                                          '₦${Constants().currencyFormat(item.price)}',
                                                          style: FoamText
                                                              .labelLg(
                                                            color: AppColors
                                                                .primary,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 8),
                                                        Text(
                                                          '₦${Constants().currencyFormat((item.price * 1.3).round())}',
                                                          style: FoamText
                                                              .bodyMd(
                                                            color: AppColors
                                                                .onSurfaceVariant,
                                                          ).copyWith(
                                                            decoration:
                                                                TextDecoration
                                                                    .lineThrough,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        SliderQuantitySelector(
                                          quantity: item.quantity,
                                          unitPrice: item.price,
                                          itemName: item.name.trimRight(),
                                          showInlineSlider: false,
                                          onChanged: (nextQty) {
                                            basketProvider.setLocalQuantity(
                                              categoryId: item.categoryId,
                                              quantity: nextQty,
                                              itemName: item.name,
                                              itemPrice: item.price,
                                              itemImageUrl: item.imageUrl,
                                            );
                                            basketProvider
                                                .scheduleDebouncedSync(
                                              scaffoldKey,
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                    QuantitySliderBar(
                                      quantity: item.quantity,
                                      unitPrice: item.price,
                                      onChanged: (nextQty) {
                                        basketProvider.setLocalQuantity(
                                          categoryId: item.categoryId,
                                          quantity: nextQty,
                                          itemName: item.name,
                                          itemPrice: item.price,
                                          itemImageUrl: item.imageUrl,
                                        );
                                        basketProvider.scheduleDebouncedSync(
                                          scaffoldKey,
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ),
                          // AppSpaces.verticalSpace20,
                          Container(
                            margin: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLowest,
                              borderRadius: FoamRadius.allXl,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Order Summary',
                                      style: FoamText.titleMd(
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryTint,
                                        borderRadius:
                                            BorderRadius.circular(100),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (basketProvider.isSyncing) ...[
                                            SizedBox(
                                              width: 11,
                                              height: 11,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 1.8,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                          ],
                                          Text(
                                            '${basket.fold<int>(0, (sum, i) => sum + i.quantity)} Items',
                                            style: FoamText.labelSm(
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                if (isInitialQuotePending)
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryTint,
                                      borderRadius: FoamRadius.all,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          'Calculating new price...',
                                          style: FoamText.labelLg(
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                const SizedBox(height: 4),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8.0),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Subtotal',
                                        style: FoamText.bodyMd(
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                      Text(
                                        '₦${Constants().currencyFormat(totalAmount)}',
                                        style: FoamText.labelLg(
                                          color: AppColors.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isNoFolding && noFoldingSurcharge > 0)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 8.0),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Folding Surcharge',
                                          style: FoamText.bodyMd(
                                            color: AppColors.onSurfaceVariant,
                                          ),
                                        ),
                                        Text(
                                          '₦${Constants().currencyFormat(noFoldingSurcharge)}',
                                          style: FoamText.labelLg(
                                            color: AppColors.onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8.0),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Delivery Charge',
                                        style: FoamText.bodyMd(
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                      Text(
                                        '₦${Constants().currencyFormat(deliveryCharge)}',
                                        style: FoamText.labelLg(
                                          color: AppColors.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  height: 1,
                                  margin: const EdgeInsets.only(top: 4),
                                  color: AppColors.outlineVariant,
                                ),
                                const SizedBox(height: 4),

                                // Total Payable Section
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8.0),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Total Payable',
                                        style: FoamText.titleMd(
                                          color: AppColors.onSurface,
                                        ),
                                      ),
                                      if (isInitialQuotePending)
                                        Row(
                                          children: [
                                            SizedBox(
                                              width: 14,
                                              height: 14,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Calculating...',
                                              style: FoamText.bodyMd(
                                                color: AppColors
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        )
                                      else
                                        Text(
                                          '₦${Constants().currencyFormat(totalPrice)}',
                                          style: FoamText.headlineMd(
                                            color: AppColors.primary,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 24),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
          bottomNavigationBar: basket.isNotEmpty
              ? Container(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    border:
                        Border(top: BorderSide(color: AppColors.outlineVariant)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: FoamRadius.allMd,
                      child: Ink(
                        decoration: BoxDecoration(
                          gradient: isLoading
                              ? LinearGradient(
                                  colors: [
                                    AppColors.aquaCyan.withValues(alpha: 0.4),
                                    AppColors.primary.withValues(alpha: 0.4),
                                  ],
                                )
                              : LinearGradient(
                                  colors: AppColors.primaryGradient,
                                ),
                          borderRadius: FoamRadius.allMd,
                        ),
                        child: InkWell(
                          borderRadius: FoamRadius.allMd,
                          onTap: isLoading
                              ? null
                              : () async {
                                  if (basketProvider.hasUnsyncedChanges ||
                                      basketProvider.isSyncing) {
                                    final ok =
                                        await basketProvider.flushPendingSync(
                                      scaffoldKey,
                                      context: context,
                                    );
                                    if (!ok || !context.mounted) return;
                                  }
                                  if (!context.mounted) return;
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PickupAddressScreen(
                                        totalAmount: basketProvider.totalPrice,
                                        noFolding: basketProvider.isNoFolding,
                                      ),
                                    ),
                                  );
                                },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 16),
                            child: isInitialQuotePending
                                ? Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.onPrimary,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        'Calculating new price...',
                                        style: FoamText.labelLg(
                                          color: AppColors.onPrimary,
                                        ),
                                      ),
                                    ],
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Proceed to Checkout',
                                        style: FoamText.labelLg(
                                          color: AppColors.onPrimary,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Icon(
                                        Icons.arrow_forward,
                                        size: 18,
                                        color: AppColors.onPrimary,
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
