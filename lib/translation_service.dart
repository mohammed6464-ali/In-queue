import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;

class TranslationService {
  static const _apiKey = 'AIzaSyC8Pbdn6IpyyROT4RVC3py5KlLEx4v0xgk';

  // Delegates اللي Flutter بيستخدمها عشان يترجم الواجهات الجاهزة (زي التاريخ والأزرار)
  static const localizationsDelegates = [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  // اللغات اللي التطبيق بيدعمها
  static const supportedLocales = [Locale('en'), Locale('ar')];

  // Google Translation API function
  static Future<String> translate(String text, String targetLanguage) async {
    final url = Uri.parse(
      'https://translation.googleapis.com/language/translate/v2?key=$_apiKey',
    );

    final response = await http.post(
      url,
      body: {'q': text, 'target': targetLanguage},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['data']['translations'][0]['translatedText'];
    } else {
      throw Exception('Translation failed: ${response.body}');
    }
  }
}
