import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/controllers/remote_services.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/models/services.dart';
import 'package:foam_mobile/core/Screens/home/services_screen/views/service_details.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:foam_mobile/utils/shimmer_effect.dart';

class ServicesScreen extends StatefulWidget {
  static const String id = '/services_screen';

  const ServicesScreen({super.key});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  final GlobalKey<ScaffoldMessengerState> scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();
  List<ServicesList>? services;
  bool isLoaded = false;
  String? serviceType;

  @override
  void initState() {
    super.initState();
    //fetch data from API
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    serviceType = ModalRoute.of(context)?.settings.arguments as String?;
    getData();
  }

  getData() async {
    var allServices = await ServicesClass.getServices(scaffoldKey);
    if (allServices != null) {
      setState(() {
        services = allServices
            .where((service) => !service.description.contains('Coming Soon...'))
            .where((service) {
          if (serviceType == null) {
            return true;
          }
          return service.name
              .toLowerCase()
              .contains(serviceType!.toLowerCase());
        }).toList();
        isLoaded = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      key: scaffoldKey,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          automaticallyImplyLeading: false,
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
                color: AppColors.surfaceContainerLow,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.arrow_back,
                  size: 20,
                  color: AppColors.onSurface,
                ),
              ),
            ),
          ),
          titleSpacing: 0,
          title: Text(
            'All Services',
            overflow: TextOverflow.ellipsis,
            style: FoamText.headlineMd(color: AppColors.onSurface),
          ),
        ),
        body: Visibility(
          visible: isLoaded,
          replacement: ShimmerEffect().servicesLoadingCard(),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
            itemCount: services?.length ?? 0,
            separatorBuilder: (_, __) => const SizedBox(height: 20),
            itemBuilder: ((context, index) {
              final service = services![index];
              return Material(
                color: AppColors.surfaceContainerLowest,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: FoamRadius.allXl,
                ),
                child: InkWell(
                  onTap: () => Navigator.pushNamed(
                    context,
                    ServiceDetails.id,
                    arguments: service,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 160,
                        width: double.infinity,
                        child: Image.network(
                          service.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: AppColors.surfaceContainerHigh,
                            child: const Icon(
                              Icons.image_outlined,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              service.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: FoamText.headlineMd(
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              service.description,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: FoamText.bodyMd(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 12),
                              decoration: BoxDecoration(
                                color: AppColors.primaryTint,
                                borderRadius: FoamRadius.all,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Explore ${service.name}',
                                      overflow: TextOverflow.ellipsis,
                                      style: FoamText.labelLg(
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.arrow_forward,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
