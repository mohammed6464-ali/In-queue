import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as prov;
import 'package:firebase_core/firebase_core.dart';
import 'language_provider.dart';
import 'translation_service.dart';
import 'welcome_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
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