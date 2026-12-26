import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/basket/view/basket_screen.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/controllers/remote_services.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/models/add_to_basket_model.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/models/services.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/core/provider/basket_provider.dart';
import 'package:foam_mobile/utils/shimmer_effect.dart';
import 'package:foam_mobile/widgets/slider_quantity_selector.dart';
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
              decoration: BoxDecoration(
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
                                        SliderQuantitySelector(
                                          quantity: currentQuantity,
                                          unitPrice: item.price,
                                          itemName: item.name,
                                          showInlineSlider: false,
                                          onChanged: (nextQty) {
                                            basketProvider.setLocalQuantity(
                                              categoryId: item.id,
                                              quantity: nextQty,
                                              itemName: item.name,
                                              itemPrice: item.price,
                                              itemImageUrl: item.imageUrl,
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                  QuantitySliderBar(
                                    quantity: currentQuantity,
                                    unitPrice: item.price,
                                    onChanged: (nextQty) {
                                      basketProvider.setLocalQuantity(
                                        categoryId: item.id,
                                        quantity: nextQty,
                                        itemName: item.name,
                                        itemPrice: item.price,
                                        itemImageUrl: item.imageUrl,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            );
                          }),
                        );
                      },
                    )),
              ),
              Consumer<BasketProvider>(
                builder: (context, basketProvider, child) {
                  final totalItems = basketProvider.totalItems;
                  final totalAmount = basketProvider.totalAmount;
                  final isSyncing = basketProvider.isSyncing;

                  return Container(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                    decoration: BoxDecoration(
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
                          gradient: LinearGradient(
                            colors: AppColors.primaryGradient,
                          ),
                          borderRadius: FoamRadius.allLg,
                        ),
                        child: InkWell(
                          onTap: isSyncing
                              ? null
                              : () async {
                                  if (basketProvider.hasUnsyncedChanges) {
                                    final ok =
                                        await basketProvider.syncBasketAndQuote(
                                      scaffoldKey,
                                      context: context,
                                    );
                                    if (!ok || !context.mounted) return;
                                  }
                                  if (context.mounted) {
                                    Navigator.pushNamed(
                                        context, BasketScreen.id);
                                  }
                                },
                          borderRadius: FoamRadius.allLg,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: 16, horizontal: 20),
                            child: isSyncing
                                ? Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        'Calculating basket...',
                                        style: FoamText.labelLg(
                                            color: AppColors.onPrimary),
                                      ),
                                    ],
                                  )
                                : totalItems > 0
                                    ? Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.shopping_bag_outlined,
                                                color: AppColors.onPrimary,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Go to Basket · $totalItems',
                                                style: FoamText.labelLg(
                                                    color: AppColors.onPrimary),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            '₦${Constants().currencyFormat(totalAmount)}',
                                            style: FoamText.titleMd(
                                                color: AppColors.onPrimary),
                                          ),
                                        ],
                                      )
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.shopping_bag_outlined,
                                            color: AppColors.onPrimary,
                                            size: 20,
                                          ),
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
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
