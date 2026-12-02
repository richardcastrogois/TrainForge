import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:url_launcher/url_launcher.dart';

import 'figma_components.dart';
import 'shell_labels.dart';

/// One food photo: who made it, under which license and where it lives.
class FoodPhotoCredit {
  final String food, file, author, license, licenseUrl, page;
  FoodPhotoCredit.fromJson(Map<String, dynamic> j)
    : food = j['food'] as String,
      file = j['file'] as String,
      author = j['author'] as String? ?? '',
      license = j['license'] as String,
      licenseUrl = j['licenseUrl'] as String? ?? '',
      page = j['page'] as String;

  static const asset = 'assets/food_photos/credits.json';

  static Future<List<FoodPhotoCredit>> load() async {
    final text = await rootBundle.loadString(asset);
    return [
      for (final e in jsonDecode(text) as List)
        FoodPhotoCredit.fromJson(Map<String, dynamic>.from(e as Map)),
    ];
  }
}

/// "Fotos dos alimentos": every photo with its author and license, as the
/// licenses ask (Wikimedia Commons; public domain, CC0 or CC BY).
class FoodPhotoCreditsPage extends StatelessWidget {
  const FoodPhotoCreditsPage({super.key});

  @override
  Widget build(BuildContext context) {
    String l(String k) => shellLabel(context, k);
    return FigmaRouteFrame(
      floating: true,
      body: FutureBuilder<List<FoodPhotoCredit>>(
        future: FoodPhotoCredit.load(),
        builder: (context, snap) {
          final all = snap.data;
          return ListView.builder(
            padding: EdgeInsets.fromLTRB(
              20,
              FigmaRouteFrame.floatingTop,
              20,
              28 + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: 1 + (all?.length ?? 0),
            itemBuilder: (context, i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FigmaPageHeading(
                    title: l('photoCreditsTitle'),
                    subtitle: l('photoCreditsHint'),
                  ),
                );
              }
              final c = all![i - 1];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: context.tf.surface,
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/food_photos/${c.file}',
                        width: 44,
                        height: 44,
                        cacheWidth:
                            (44 * MediaQuery.devicePixelRatioOf(context))
                                .round(),
                        excludeFromSemantics: true,
                      ),
                    ),
                    title: Text(
                      c.food,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      [
                        if (c.author.isNotEmpty) c.author,
                        c.license,
                        'Wikimedia Commons',
                      ].join(' · '),
                    ),
                    trailing: Icon(
                      Icons.open_in_new,
                      size: 18,
                      color: context.tf.primary,
                    ),
                    onTap: () => launchUrl(
                      Uri.parse(c.page),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
