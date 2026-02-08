import 'package:flutter/material.dart';
import 'cat_owner_login_page.dart';
import 'cat_sitter_login_page.dart';
import 'task_history.dart';
import 'notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static const customColor = Color.fromARGB(255, 169, 17, 157);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pawsome Care',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: customColor,
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: customColor,
            foregroundColor: Colors.white,
          ),
        ),
        colorScheme: ColorScheme.fromSeed(seedColor: customColor),
      ),
      routes: {
        "/task_history": (context) => const TaskHistory(),
      },
      home: const MyHomePage(),
    );
  }
}

class MyHomePage extends StatelessWidget {
  const MyHomePage({super.key});

  static const customColor = Color.fromARGB(255, 169, 17, 157);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/meowbg.jpg'),
            fit: BoxFit.cover,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: <Widget>[
              const SizedBox(height: 390),
              SizedBox(
  width: double.infinity, // ensures perfect left-right centering
  child: Center(
    child: Text(
      'Pawsome Care',
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontFamily: 'Pacifico',
        fontSize: 53,
        fontWeight: FontWeight.bold,
        color: Color.fromARGB(255, 44, 40, 40),
      ),
    ),
  ),
),

              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CatOwnerLoginPage(),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.all(20),
                      backgroundColor: Color.fromARGB(255, 122, 76, 143),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      minimumSize: Size(150, 150),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.pets, size: 50),
                        SizedBox(height: 10),
                        Text(
                          'Cat Owner',
                          style: TextStyle(
                            fontSize: 20,
                            fontFamily: 'VarelaRound',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CatSitterLoginPage(),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.all(20),
                      backgroundColor: Color.fromARGB(255, 122, 76, 143),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      minimumSize: Size(150, 150),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.cleaning_services, size: 50),
                        SizedBox(height: 10),
                        Text(
                          'Cat Sitter',
                          style: TextStyle(
                            fontSize: 20,
                            fontFamily: 'VarelaRound',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
