import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:mobile_app/screens/admin_page.dart';
import 'package:mobile_app/screens/fix_user.dart';
//import 'package:firebase_app_check/firebase_app_check.dart';

class Admin extends HookWidget{

  @override
  Widget build(BuildContext context) {

    final passwordController = useTextEditingController();
    final confirmController = useTextEditingController();
    final isFirstTime = useState<bool?>(null);
    final errorMessage = useState<String?>(null);
    final loading = useState(false);

    void setPassword() async {
      final newPassword = passwordController.text.trim();
      final confirmPassword = confirmController.text.trim();
if (newPassword.isEmpty || confirmPassword.isEmpty){
  errorMessage.value = "Please fill all fields";
  return;
}
      if (newPassword != confirmPassword) {
        errorMessage.value = "Passwords do not match";
        return;
      }
      loading.value = true;
final bytes = utf8.encode(newPassword);
final hashedPassword = sha256.convert(bytes).toString();
      await FirebaseFirestore.instance
          .collection('config')
          .doc('adminPassword')
          .set({'hash': hashedPassword});
      loading.value = false;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (builder){
        return AdminPage();
      }));


    }

    void login() async {
      final enteredPassword = passwordController.text.trim();
      if (enteredPassword.isEmpty) {
        errorMessage.value = "Please enter password";
        return;
      }
      loading.value = true;
      final doc = await FirebaseFirestore.instance
          .collection('config')
          .doc('adminPassword')
          .get();
      loading.value = false;
      if (!doc.exists || doc['hash'] == null) {
        errorMessage.value = "Admin password not set. Please restart app.";
        return;
      }
      final bytes = utf8.encode(enteredPassword);
      final hashedPassword = sha256.convert(bytes).toString();
      if (hashedPassword == doc['hash']) {
        Navigator.push(context, MaterialPageRoute(builder: (builder){
          return AdminPage();
        }));
      } else {
        errorMessage.value = "Incorrect password";
      }




    }


    useEffect((){
      FirebaseFirestore.instance.collection('config').doc('adminPassword')
          .get().then((doc){
        isFirstTime.value = !doc.exists;
      }); return null;
    }, []);

    if (isFirstTime.value == null) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }





    return Scaffold(
        body:SingleChildScrollView(
        child:
        Padding(padding: EdgeInsets.symmetric( vertical:100, horizontal:40
    ), child:
        Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          GestureDetector(
            child: Icon(Icons.arrow_back),
            onTap: (){
              Navigator.pop(context);
            },
           // child: IconButton(onPressed: onPressed, icon: icon),
          ),
SizedBox(
  height: 20,
),
          Image.asset(
            'assets/Lagoslogo.png',
            width: 150,
            height: 200,
            fit: BoxFit.cover,
          ),
          SizedBox(
            height: 20,
          ),
          const Text(
            'Admin',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 30),
          ),
          SizedBox(height: 100,),
          if(isFirstTime.value!)
            ...[
              TextField(
                controller: passwordController,
                decoration: InputDecoration(labelText: "New Password"),
                obscureText: true,
              ),
              TextField(
                controller: confirmController,
                decoration: InputDecoration(labelText: "Confirm Password"),
                obscureText: true,
              ),
              SizedBox(height: 16),
              ElevatedButton(
                onPressed: loading.value ? null : setPassword,
                child: loading.value
                    ? CircularProgressIndicator()
                    : Text("Set Password"),
              ),


            ]
        else
        ...[
        TextField(
        controller: passwordController,
        decoration: InputDecoration(labelText: "Password"),
    obscureText: true,
    ),
    SizedBox(height: 16),
    ElevatedButton(
    onPressed: loading.value ? null : login,
    child: loading.value
    ? CircularProgressIndicator()
        : Text("Login"),
    ),],
          if (errorMessage.value != null)
            Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: Text(
                errorMessage.value!,
                style: TextStyle(color: Colors.red),
              ),
            ),


    ]))));
  }



}