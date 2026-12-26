import 'package:flutter/material.dart';

import '../../controllers/app_controller.dart';
import '../../controllers/entitlement_controller.dart';
import '../favorites/favorites_page.dart';
import '../library/food_library_page.dart';
import '../profile/profile_page.dart';
import '../random/random_home_page.dart';

class MainShellPage extends StatelessWidget {
  const MainShellPage({
    super.key,
    required this.controller,
    required this.entitlementController,
  });

  final AppController controller;
  final EntitlementController entitlementController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final ColorScheme scheme = Theme.of(context).colorScheme;
        return Scaffold(
          body: IndexedStack(
            index: controller.currentTabIndex,
            children: <Widget>[
              RandomHomePage(
                controller: controller,
                entitlementController: entitlementController,
              ),
              FoodLibraryPage(controller: controller),
              FavoritesPage(controller: controller),
              ProfilePage(
                controller: controller,
                entitlementController: entitlementController,
              ),
            ],
          ),
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: scheme.outlineVariant, width: 1),
              ),
            ),
            child: NavigationBar(
              selectedIndex: controller.currentTabIndex,
              onDestinationSelected: controller.setTabIndex,
              destinations: const <NavigationDestination>[
                NavigationDestination(
                  icon: Icon(Icons.shuffle_rounded),
                  selectedIcon: Icon(Icons.shuffle_rounded),
                  label: '随机',
                ),
                NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  selectedIcon: Icon(Icons.menu_book_rounded),
                  label: '食材库',
                ),
                NavigationDestination(
                  icon: Icon(Icons.favorite_outline_rounded),
                  selectedIcon: Icon(Icons.favorite_rounded),
                  label: '收藏',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: '我的',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
