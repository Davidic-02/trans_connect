import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:mobile_app/components/reusableCard.dart';
import 'package:mobile_app/screens/login.dart';
import 'package:mobile_app/screens/pick_one.dart';

class Onboarding extends HookWidget {
  Onboarding({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> onboardingData = [
      {
        'title': 'Lagos Transport\nConnect',
        'subtitle': 'Every report you make helps us create a safer, smoother transport experience for all',
        'image': 'assets/illustration1.png',
        'color': Colors.blue,
        'lightColor': Colors.blue.shade50,
      },
      {
        'title': 'Submit Your\nComplaints',
        'subtitle': 'Report issues related to transport and traffic on the road',
        'image': 'assets/illustration2.png',
        'color': Colors.green,
        'lightColor': Colors.green.shade50,
      },
      {
        'title': 'Receive Timely\nResponses',
        'subtitle': 'Get responses to your complaints from Ministry of Transportation',
        'image': 'assets/illustration3.png',
        'color': Colors.orange,
        'lightColor': Colors.orange.shade50,
      },
    ];

    final pageController = usePageController();
    final currentPage = useState(0.0);

    useEffect(() {
      void listener() {
        currentPage.value = pageController.page ?? 0.0;
      }

      pageController.addListener(listener);
      return () => pageController.removeListener(listener);
    }, [pageController]);

    return Scaffold(
        body: AnimatedContainer(
        duration: Duration(milliseconds: 500),
    decoration: BoxDecoration(
    gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
    onboardingData[currentPage.value.round()]['lightColor'],
    Colors.white,
    ],
    ),
    ),
    child: SafeArea(
    child:

    Column(
    children: [
   Spacer(flex:1),
    // Header
     Text(
    'Ministry of Transportation',
    style: TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: Colors.grey[700],
    ),
    ),


    // Page content
      SizedBox(
        height: 370,
    child: PageView.builder(
    controller: pageController,
    itemCount: onboardingData.length,
    itemBuilder: (context, index) {
    final page = onboardingData[index];
    return Padding(
    padding: EdgeInsets.symmetric(horizontal: 24),
    child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
    // Image
    Image.asset(
    page['image']!,
    height: 200,
    fit: BoxFit.contain,
    ),

    SizedBox(height: 40),

    // Title
    Text(
    page['title']!,
    textAlign: TextAlign.center,
    style: TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: Colors.grey[800],
    ),
    ),

    SizedBox(height: 16),

    // Subtitle
    Text(
    page['subtitle']!,
    textAlign: TextAlign.center,
    style: TextStyle(
    fontSize: 16,
    color: Colors.grey[600],
    height: 1.4,
    ),
    ),
    ],
    ),
    );
    },
    ),
    ),

    // Bottom section
    Padding(
    padding: EdgeInsets.all(24),
    child: Column(
    children: [
    // Page indicators
    Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: List.generate(onboardingData.length, (dotIndex) {
    bool isActive = currentPage.value.round() == dotIndex;
    return AnimatedContainer(
    duration: Duration(milliseconds: 300),
    margin: EdgeInsets.symmetric(horizontal: 4),
    height: 8,
    width: isActive ? 24 : 8,
    decoration: BoxDecoration(
    color: isActive
    ? onboardingData[dotIndex]['color']
        : Colors.grey[300],
    borderRadius: BorderRadius.circular(4),
    ),
    );
    }),
    ),

    SizedBox(height: 40),

    // Buttons
    Reusablecard(
    color: onboardingData[currentPage.value.round()]['color'],
    text: 'Get Started',
    onPressed: () {
    Navigator.push(
    context,
    MaterialPageRoute(builder: (context) => Pickone()),
    );
    },
    ),

    //SizedBox(height: 12),

    Reusablecard(
    color: Colors.white,
    textColor: onboardingData[currentPage.value.round()]['color'],
    text: 'Sign In',
    onPressed: () {
    Navigator.push(
    context,
    MaterialPageRoute(builder: (context) => Login()),
    );
    },
    ),
      SizedBox(height: 40,)
    ],
    ),
    ),
    ],
    ),
    ),
    ));
  }
}