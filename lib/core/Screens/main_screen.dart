import 'package:flutter/material.dart';
import 'package:foam_mobile/core/Screens/basket/view/basket_screen.dart';
import 'package:foam_mobile/core/Screens/history/history_screen.dart';
import 'package:foam_mobile/core/Screens/home/home_screen.dart';
import 'package:foam_mobile/core/Screens/profile/profile_screen.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:provider/provider.dart';
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/core/provider/basket_provider.dart';
import 'package:foam_mobile/widgets/foam_back_scope.dart';
import 'package:foam_mobile/widgets/foam_bottom_nav.dart';

class MainScreen extends StatefulWidget {
  final int initialIndex;
  const MainScreen({
    super.key,
    this.initialIndex = 0,
  });

  static const String id = '/main_screen';

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int currentIndex = 0;
  final GlobalKey<ScaffoldMessengerState> scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();

  String? firstName;

  void logOutMessage(String message) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message,
                style: const TextStyle(
                  fontWeight: FontWeight.normal,
                  fontSize: 17,
                  color: Colors.black54,
                ),
              ),
              IconButton(
                onPressed: () {
                  //pop once to remove the dialog box
                  Navigator.pop(context);
                },
                icon: const Icon(
                  Icons.cancel,
                  color: Colors.red,
                  size: 40.0,
                ),
              )
            ],
          ),
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    currentIndex = widget.initialIndex;
    var authProvider = Provider.of<AuthProvider>(context, listen: false);
    var basketProvider = Provider.of<BasketProvider>(context, listen: false);

    setState(() {
      firstName = authProvider.firstName;
    });

    if (HiveClass.tokenExist()) {
      basketProvider.fetchBasket(scaffoldKey);
    }
  }

  void home() {
    setState(() {
      currentIndex = 0;
    });
  }

  void basket() {
    setState(() {
      currentIndex = 2;
    });
  }

  void profile() {
    setState(() {
      currentIndex = 3;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      HomePage(
        toProfile: profile,
      ),
      HistoryScreen(toHome: home),
      BasketScreen(toHome: home),
      ProfileScreen(toHome: home),
    ];
    return FoamBackScope(
      onBackToHome: () {
        if (currentIndex != 0) {
          setState(() => currentIndex = 0);
          return true;
        }
        return false;
      },
      child: ScaffoldMessenger(
        key: scaffoldKey,
        child: Scaffold(
          body: IndexedStack(
            index: currentIndex,
            children: screens,
          ),
          extendBody: true,
          bottomNavigationBar: Consumer<BasketProvider>(
            builder: (context, basketProvider, child) {
              final int basketCount = basketProvider.basketItems.fold<int>(
                0,
                (sum, item) => sum + item.quantity,
              );

              return FoamBottomNav(
                currentIndex: currentIndex,
                onTap: (index) => setState(() => currentIndex = index),
                items: [
                  const FoamNavItem(
                    icon: AppIcons.home,
                    activeIcon: AppIcons.homeActive,
                    label: 'Home',
                  ),
                  const FoamNavItem(
                    icon: AppIcons.history,
                    activeIcon: AppIcons.historyActive,
                    label: 'History',
                  ),
                  FoamNavItem(
                    icon: AppIcons.basket,
                    activeIcon: AppIcons.basketActive,
                    label: 'Basket',
                    badge: basketCount,
                  ),
                  const FoamNavItem(
                    icon: AppIcons.profile,
                    activeIcon: AppIcons.profileActive,
                    label: 'Profile',
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
