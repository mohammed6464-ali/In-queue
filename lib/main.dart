import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as prov;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_application_in_queue_mac/app_navigation.dart';
import 'package:flutter_application_in_queue_mac/firebase_options.dart';
import 'package:flutter_application_in_queue_mac/services/notification_service.dart';
import 'language_provider.dart';
import 'translation_service.dart';
import 'welcome_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Wait until persisted auth session is restored before building UI.
  await FirebaseAuth.instance.authStateChanges().first;
  await NotificationService.instance.init();
  runApp(
    ProviderScope(
      child: prov.ChangeNotifierProvider(
        create: (_) => LanguageProvider(),
        child: const InQueue(),
      ),
    ),
  );
}

class InQueue extends StatelessWidget {
  const InQueue({super.key});

  @override
  Widget build(BuildContext context) {
    final langProvider = prov.Provider.of<LanguageProvider>(context);

    return MaterialApp(
      navigatorKey: appNavigatorKey,
      locale: langProvider.locale,
      supportedLocales: TranslationService.supportedLocales,
      localizationsDelegates: TranslationService.localizationsDelegates,
      title: 'In Queue',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Tajawal'),
      home: const WelcomePage(),
    );
  }
}
