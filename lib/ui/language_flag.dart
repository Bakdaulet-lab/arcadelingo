import 'package:flutter/material.dart';

/// A decorative country flag beside a localized language name.
class LanguageFlag extends StatelessWidget {
  const LanguageFlag(this.tag, {super.key});

  final String tag;

  @override
  Widget build(BuildContext context) {
    final country = switch (tag) {
      'en' => 'gb',
      'kk' => 'kz',
      'zh' => 'cn',
      'ar' => 'sa',
      'ko' => 'kr',
      'ja' => 'jp',
      'ru' || 'es' || 'de' || 'fr' || 'tr' => tag,
      _ => null,
    };
    return ExcludeSemantics(
      child: SizedBox(
        width: 24,
        height: 18,
        child:
            country == null
                ? const Icon(Icons.language, size: 18)
                : Image.asset(
                  'assets/images/flags/$country.png',
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
      ),
    );
  }
}
