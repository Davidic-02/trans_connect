import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:mobile_app/screens/onboarding.dart';
import 'onboarding.dart'; // Replace with your onboarding screen path

class LandingScreen extends HookWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    useEffect(() {
      // Delay 4 seconds then navigate
      Future.delayed(const Duration(seconds: 4), () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => Onboarding()),
        );
      });
      return null; // Required by useEffect
    }, []); // Empty dependency array: runs once

    return Scaffold(
      body:
      Padding(padding: EdgeInsets.symmetric(vertical:100,horizontal:50) , child:

      Column(mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Center(child:
        Image.asset(
          'assets/Lagoslogo.png', // Ensure this path is correct and in pubspec.yaml
          width: 150,
          height: 150,
        ),),
          SizedBox(height: 2,),
          Text('Your Voice, Safer Roads', style: TextStyle(color: Colors.white))
     ] ),
     ));
  }
}
