import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class BottomNavBar extends HookWidget {
  final int currentIndex;
  final PageController? pageController;

  const BottomNavBar({
    super.key,
    required this.currentIndex,
    this.pageController,
  });

  void onItemTapped(int index) {
    if (index == currentIndex) return;

    // Use pageController to animate to the page
    if (pageController != null) {
      pageController!.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: onItemTapped,
      selectedItemColor: Colors.blue, // Color when selected
      unselectedItemColor: Colors.grey,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.message_outlined),
          label: 'Chats',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_2_outlined),
          label: 'Staffs',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_2),
          label: 'Profile',
        ),
      ],
    );
  }
}