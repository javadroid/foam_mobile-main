import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/basket/view/basket_screen.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/controllers/remote_services.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/models/add_to_basket_model.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/models/services.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/core/provider/basket_provider.dart';
import 'package:foam_mobile/utils/shimmer_effect.dart';
import 'package:provider/provider.dart';

class AddToBasket extends StatefulWidget {
  const AddToBasket({super.key});

  static const String id = '/add_to_basket_screen';

  @override
  State<AddToBasket> createState() => _AddToBasketState();
}

class _AddToBasketState extends State<AddToBasket> {
  final GlobalKey<ScaffoldMessengerState> scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();
  bool isLoaded = false;
  String selectedFilter = "Tops";
  ServicesList? service;
  bool isDryCleaning = false;
  bool isLaundry = false;

  final List<Map<String, String>> filterOptions = [
    {"label": "Tops", "filter": "tops"},
    {"label": "Bottoms", "filter": "bottoms"},
    {"label": "Children", "filter": "children"},
    {"label": "Corporate", "filter": "corporate-wears"},
    {"label": "Bridal", "filter": "bridal-wears"},
    {"label": "Beddings", "filter": "beddings"},
    {"label": "Household", "filter": "household"},
    {"label": "Footwears", "filter": "footwears"},
    {"label": "Native", "filter": "native"},
    {"label": "Bathroom", "filter": "bathroom"},
    {"label": "Specialty", "filter": "specialty"},
    {"label": "Uniform", "filter": "uniform"},
    {"label": "Gym", "filter": "gym-wears"},
  ];

  List<CategoryItem> allCategories = [];
  List<CategoryItem> filteredCategories = [];
  final Set<String> _loadingItemIds = {};

  Future<void> _handleBasketAction(
      String itemId, Future<void> Function() action) async {
    setState(() => _loadingItemIds.add(itemId));
    try {
      await action();
    } finally {
      if (mounted) {
        setState(() => _loadingItemIds.remove(itemId));
      }
    }
  }

  Widget _buildStepperButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
    bool filled = true,
  }) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: !enabled
              ? AppColors.primary.withValues(alpha: 0.4)
              : filled
                  ? AppColors.primary
                  : AppColors.primaryTint,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: filled || !enabled ? AppColors.onPrimary : AppColors.primary,
          size: 18,
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
  }

  fetchCategories() async {
    final result = await ServicesClass.getCategories(scaffoldKey);
    if (result != null) {
      setState(() {
        allCategories = result;
        _applyFilter();
      });
    }
  }

  void _applyFilter() {
    setState(() {
      filteredCategories = allCategories
          .where((item) => item.description
              .toLowerCase()
              .contains(selectedFilter.toLowerCase()))
          .where((item) {
        if (isDryCleaning) {
          return item.description.toLowerCase().contains('dc_');
        } else if (isLaundry) {
          return !item.description.toLowerCase().contains('dc_');
        }
        return true;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments;
    if (args == null || args is! ServicesList) {
      return Scaffold(
        appBar: AppBar(title: const Text('Error')),
        body: const Center(child: Text('Service data not found.')),
      );
    }
    if (allCategories.isEmpty) {
      service = args;
      final serviceNameLower = service!.name.toLowerCase();
      isDryCleaning = serviceNameLower.contains('dry cleaning');
      isLaundry = serviceNameLower.contains('laundry');
      fetchCategories();
    }
    final String serviceId = service!.id;
    return ScaffoldMessenger(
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
              decoration: const BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                style: IconButton.styleFrom(
                  foregroundColor: AppColors.onSurfaceVariant,
                  shape: const CircleBorder(),
                ),
                icon: const Icon(Icons.arrow_back, size: 20),
              ),
            ),
          ),
          titleSpacing: 0,
          title: Text(
            'Add to Basket',
            overflow: TextOverflow.ellipsis,
            style: FoamText.headlineMd(color: AppColors.onSurface),
          ),
        ),
        body: SizedBox(
          child: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    for (var option in filterOptions)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              selectedFilter = option['filter']!;
                            });
                            _applyFilter();
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                              vertical: 8.0,
                              horizontal: 16.0,
                            ),
                            decoration: BoxDecoration(
                              color: option['filter'] == selectedFilter
                                  ? AppColors.primary
                                  : AppColors.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Text(
                              option['label']!,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: FoamText.labelMd(
                                color: option['filter'] == selectedFilter
                                    ? AppColors.onPrimary
                                    : AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      )
                  ],
                ),
              ),
              Expanded(
                child: Visibility(
                    visible: allCategories.isNotEmpty,
                    replacement: ShimmerEffect().addToBasketLoadingCard(),
                    child: Consumer<BasketProvider>(
                      builder: (context, basketProvider, child) {
                        return ListView.builder(
                          itemCount: filteredCategories.length,
                          itemBuilder: ((context, index) {
                            final item = filteredCategories[index];
                            final currentQuantity =
                                basketProvider.getQuantity(item.id);

                            return Container(
                              margin: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainerLowest,
                                borderRadius: FoamRadius.allXl,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: MediaQuery.sizeOf(context).width,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 64,
                                                height: 64,
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      FoamRadius.allLg,
                                                  color: AppColors.primaryTint,
                                                  image: item.imageUrl != null
                                                      ? DecorationImage(
                                                          image: NetworkImage(
                                                              item.imageUrl!),
                                                          fit: BoxFit.cover,
                                                        )
                                                      : null,
                                                ),
                                                child: item.imageUrl == null
                                                    ? const Icon(Icons
                                                        .image_not_supported)
                                                    : null,
                                              ),
                                              const SizedBox(width: 16),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      item.name,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: FoamText.titleMd(
                                                        color: AppColors
                                                            .onSurface,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          '₦${Constants().currencyFormat(item.price)}',
                                                          maxLines: 2,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: FoamText
                                                              .titleMd(
                                                            color: AppColors
                                                                .primary,
                                                          ).copyWith(
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            fontSize: 17,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            height: 2),
                                                        Text(
                                                          '₦${Constants().currencyFormat((item.price * 1.3).round())}',
                                                          style: FoamText
                                                              .labelMd(
                                                            color: AppColors
                                                                .onSurfaceVariant,
                                                          ).copyWith(
                                                            decoration:
                                                                TextDecoration
                                                                    .lineThrough,
                                                            fontSize: 13,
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
                                        SizedBox(
                                          child: currentQuantity == 0
                                              ? Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.end,
                                                  children: [
                                                    InkWell(
                                                      onTap: _loadingItemIds
                                                              .contains(item.id)
                                                          ? null
                                                          : () =>
                                                              _handleBasketAction(
                                                                item.id,
                                                                () => basketProvider.addToBasket(
                                                                    context,
                                                                    serviceId,
                                                                    item.id,
                                                                    1,
                                                                    scaffoldKey,
                                                                    itemName: item
                                                                        .name,
                                                                    itemPrice: item
                                                                        .price,
                                                                    itemImageUrl:
                                                                        item
                                                                            .imageUrl,
                                                                    refreshQuote:
                                                                        false),
                                                              ),
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 16,
                                                                vertical: 8),
                                                        decoration:
                                                            BoxDecoration(
                                                          gradient:
                                                              const LinearGradient(
                                                            colors: AppColors
                                                                .primaryGradient,
                                                          ),
                                                          borderRadius:
                                                              FoamRadius
                                                                  .allMd,
                                                        ),
                                                        child: _loadingItemIds
                                                                .contains(
                                                                    item.id)
                                                            ? const SizedBox(
                                                                width: 16,
                                                                height: 16,
                                                                child:
                                                                    CircularProgressIndicator(
                                                                  strokeWidth:
                                                                      2,
                                                                  color: Colors
                                                                      .white,
                                                                ),
                                                              )
                                                            : Text(
                                                                'Add',
                                                                style: FoamText
                                                                    .labelMd(
                                                                  color: AppColors
                                                                      .onPrimary,
                                                                ),
                                                              ),
                                                      ),
                                                    ),
                                                  ],
                                                )
                                              : currentQuantity >= 6
                                                  ? Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment.end,
                                                      children: [
                                                        Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  horizontal: 8,
                                                                  vertical: 2),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: AppColors
                                                                .fadeBlueAccentColor,
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        8),
                                                            border: Border.all(
                                                              color: AppColors
                                                                  .navyBlueAccent
                                                                  .withValues(
                                                                      alpha:
                                                                          0.5),
                                                              width: 1.5,
                                                            ),
                                                          ),
                                                          child: _loadingItemIds
                                                                  .contains(
                                                                      item.id)
                                                              ? Padding(
                                                                  padding:
                                                                      const EdgeInsets
                                                                          .all(
                                                                          6.0),
                                                                  child:
                                                                      SizedBox(
                                                                    width: 16,
                                                                    height: 16,
                                                                    child:
                                                                        CircularProgressIndicator(
                                                                      strokeWidth:
                                                                          2,
                                                                      color: AppColors
                                                                          .navyBlueAccent,
                                                                    ),
                                                                  ),
                                                                )
                                                              : DropdownButtonHideUnderline(
                                                                  child:
                                                                      DropdownButton<
                                                                          int>(
                                                                    value:
                                                                        currentQuantity,
                                                                    icon: Icon(
                                                                      Icons
                                                                          .arrow_drop_down,
                                                                      color: AppColors
                                                                          .navyBlueAccent,
                                                                    ),
                                                                    style:
                                                                        TextStyle(
                                                                      fontSize:
                                                                          16,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w700,
                                                                      color: AppColors
                                                                          .navyBlueAccent,
                                                                    ),
                                                                    onChanged:
                                                                        (newValue) {
                                                                      if (newValue !=
                                                                          null) {
                                                                        _handleBasketAction(
                                                                          item.id,
                                                                          () =>
                                                                              basketProvider.updateQuantity(
                                                                            item.id,
                                                                            newValue,
                                                                            scaffoldKey,
                                                                            refreshQuote:
                                                                                false,
                                                                          ),
                                                                        );
                                                                      }
                                                                    },
                                                                    items: List
                                                                        .generate(
                                                                      currentQuantity >
                                                                              20
                                                                          ? currentQuantity +
                                                                              10
                                                                          : 20,
                                                                      (index) =>
                                                                          index +
                                                                          1,
                                                                    ).map<
                                                                        DropdownMenuItem<
                                                                            int>>((int
                                                                        value) {
                                                                      return DropdownMenuItem<
                                                                          int>(
                                                                        value:
                                                                            value,
                                                                        child: Text(
                                                                            value.toString()),
                                                                      );
                                                                    }).toList(),
                                                                  ),
                                                                ),
                                                        ),
                                                      ],
                                                    )
                                                  : Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment.end,
                                                      children: [
                                                        _buildStepperButton(
                                                          icon: Icons.remove,
                                                          filled: false,
                                                          enabled:
                                                              !_loadingItemIds
                                                                  .contains(
                                                                      item.id),
                                                          onTap: () =>
                                                              _handleBasketAction(
                                                                item.id,
                                                                () async {
                                                                  if (currentQuantity ==
                                                                      1) {
                                                                    await basketProvider.removeFromBasket(
                                                                        item
                                                                            .id,
                                                                        scaffoldKey,
                                                                        refreshQuote:
                                                                            false);
                                                                  } else if (currentQuantity >
                                                                      1) {
                                                                    await basketProvider.updateQuantity(
                                                                        item
                                                                            .id,
                                                                        currentQuantity -
                                                                            1,
                                                                        scaffoldKey,
                                                                        refreshQuote:
                                                                            false);
                                                                  }
                                                                },
                                                              ),
                                                        ),
                                                        Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  horizontal:
                                                                      8.0),
                                                          child: SizedBox(
                                                            width: 24,
                                                            child: _loadingItemIds
                                                                    .contains(
                                                                        item.id)
                                                                ? const SizedBox(
                                                                    width: 16,
                                                                    height: 16,
                                                                    child:
                                                                        CircularProgressIndicator(
                                                                      strokeWidth:
                                                                          2,
                                                                      color: AppColors
                                                                          .primary,
                                                                    ),
                                                                  )
                                                                : Text(
                                                                    currentQuantity
                                                                        .toString(),
                                                                    textAlign:
                                                                        TextAlign
                                                                            .center,
                                                                    style: FoamText
                                                                        .titleMd(
                                                                      color: AppColors
                                                                          .onSurface,
                                                                    ),
                                                                  ),
                                                          ),
                                                        ),
                                                        _buildStepperButton(
                                                          icon: Icons.add,
                                                          enabled:
                                                              !_loadingItemIds
                                                                  .contains(
                                                                      item.id),
                                                          onTap: () =>
                                                              _handleBasketAction(
                                                                item.id,
                                                                () => basketProvider.updateQuantity(
                                                                    item.id,
                                                                    currentQuantity +
                                                                        1,
                                                                    scaffoldKey,
                                                                    refreshQuote:
                                                                        false),
                                                              ),
                                                        ),
                                                      ],
                                                    ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        );
                      },
                    )),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  border: Border(
                    top: BorderSide(color: AppColors.outlineVariant),
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: FoamRadius.allLg,
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: AppColors.primaryGradient,
                      ),
                      borderRadius: FoamRadius.allLg,
                    ),
                    child: InkWell(
                      onTap: () =>
                          Navigator.pushNamed(context, BasketScreen.id),
                      borderRadius: FoamRadius.allLg,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.shopping_bag_outlined,
                                color: AppColors.onPrimary, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Go to Basket',
                              textAlign: TextAlign.center,
                              style: FoamText.labelLg(
                                  color: AppColors.onPrimary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
