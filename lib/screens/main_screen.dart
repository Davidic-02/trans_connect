import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:mobile_app/components/bottom_navbar.dart';
import 'package:mobile_app/screens/home.dart';
import 'package:mobile_app/screens/search_staff.dart';
import 'package:mobile_app/screens/Profile.dart';

class MainScreen extends HookWidget {
  final int initialIndex;

  const MainScreen({super.key, this.initialIndex = 0});

  @override
  Widget build(BuildContext context) {
    final pageController = usePageController(initialPage: initialIndex);
    final currentIndex = useState(initialIndex);

    // Your 3 screens
    final screens = [
      const Home(),        // Index 0
      const SearchStaff(), // Index 1
      const ProfileScreen(), // Index 2
    ];

    return Scaffold(
      body: PageView(
        controller: pageController,
        onPageChanged: (index) {
          currentIndex.value = index;
        },
        children: screens,
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: currentIndex.value,
        pageController: pageController,
      ),
    );
  }
}