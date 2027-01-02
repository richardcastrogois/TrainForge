import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:trainforge/core/theme/trainforge_theme.dart';
import 'package:trainforge/features/food_reference/data/catalog_installer.dart';
import 'package:trainforge/features/food_reference/presentation/catalog_tools_page.dart';
import 'package:trainforge/l10n/generated/app_localizations.dart';

class _Db extends Fake implements Database {}

class _Installer extends CatalogInstaller {
  bool brazil;
  bool refuses = false;
  final added = <String>{};
  _Installer({this.brazil = true});
  @override
  Future<Map<String, dynamic>> manifest() async =>
      brazil ? {} : throw const FormatException('not installed');
  @override
  Future<List<FoodCollectionDatabase>> collections() async => [
    for (final id in added) FoodCollectionDatabase(id, _Db()),
  ];
  @override
  Future<void> installCollection(String path, String id) async {
    if (refuses) throw const FormatException('signature');
    added.add(id);
  }

  @override
  Future<void> removeCollection(String id) async => added.remove(id);
}

/// Sends the first half and waits for [rest].
class _Server implements HttpClientAdapter {
  final rest = Completer<void>();
  final asked = <Uri>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    asked.add(options.uri);
    Stream<Uint8List> send() async* {
      yield Uint8List(50);
      await rest.future;
      yield Uint8List(50);
    }

    return ResponseBody(
      send(),
      200,
      headers: {
        'content-length': ['100'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Widget _app(
  _Installer installer,
  Directory folder, {
  _Server? server,
  ThemeData? theme,
  double scale = 1,
}) => MaterialApp(
  locale: const Locale('pt', 'BR'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: theme ?? TrainForgeTheme.light,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: CatalogToolsPage(
    installer: installer,
    downloader: Dio()..httpClientAdapter = server ?? _Server(),
    temporary: () async => folder,
  ),
);

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('kitchens'));
  tearDown(() => folder.deleteSync(recursive: true));

  Future<void> wait(WidgetTester t) async {
    for (var i = 0; i < 12; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('downloads, shows the progress, installs and removes', (t) async {
    t.view.physicalSize = const Size(390, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final installer = _Installer(), server = _Server();
    await t.pumpWidget(_app(installer, folder, server: server));
    await wait(t);
    expect(find.text('Pronto'), findsOneWidget, reason: 'Brazil');
    expect(find.text('Baixar 5 MB'), findsOneWidget);

    await t.tap(find.text('Baixar 5 MB'));
    await wait(t);
    expect(find.text('50%'), findsOneWidget);
    expect(
      server.asked.single.path,
      endsWith('/trainforge-collection-italian.zip'),
    );
    // One at a time.
    await t.tap(find.text('Baixar 7 MB'));
    await wait(t);
    expect(server.asked.length, 1);

    server.rest.complete();
    await wait(t);
    expect(installer.added, {'italian'});
    expect(find.text('Pronto'), findsNWidgets(2));
    expect(find.textContaining('já aparecem na busca'), findsOneWidget);
    expect(folder.listSync(), isEmpty, reason: 'the ZIP is not kept');

    await t.tap(find.byTooltip('Tirar esta cozinha do celular'));
    await wait(t);
    expect(installer.added, isEmpty);
    expect(find.textContaining('refeições não mudaram'), findsOneWidget);
  });

  testWidgets('a tap on the progress cancels', (t) async {
    t.view.physicalSize = const Size(390, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final installer = _Installer();
    await t.pumpWidget(_app(installer, folder));
    await wait(t);
    await t.tap(find.text('Baixar 5 MB'));
    await wait(t);
    await t.tap(find.text('50%'));
    await wait(t);
    expect(find.textContaining('Download cancelado'), findsOneWidget);
    expect(find.text('Baixar 5 MB'), findsOneWidget);
    expect(installer.added, isEmpty);
  });

  testWidgets('a refused package says so and can be tried again', (t) async {
    t.view.physicalSize = const Size(390, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final installer = _Installer()..refuses = true;
    final server = _Server()..rest.complete();
    await t.pumpWidget(_app(installer, folder, server: server));
    await wait(t);
    await t.tap(find.text('Baixar 5 MB'));
    await wait(t);
    expect(
      find.textContaining('Não foi possível verificar ou instalar'),
      findsOneWidget,
    );
    expect(find.text('Baixar 5 MB'), findsOneWidget);
  });

  testWidgets('the catalog of the app can be prepared again', (t) async {
    final installer = _Installer(brazil: false);
    await t.pumpWidget(_app(installer, folder));
    await wait(t);
    await t.tap(find.text('Preparar'));
    await wait(t);
    expect(
      find.textContaining('Não foi possível verificar ou instalar'),
      findsOneWidget,
    );
    installer.brazil = true;
    await t.tap(find.text('Preparar'));
    await wait(t);
    expect(find.text('Pronto'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text, light and dark', (t) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final (size, scale) in [
      (const Size(320, 640), 2.0),
      (const Size(360, 760), 1.3),
      (const Size(800, 1200), 1.0),
    ]) {
      t.view.physicalSize = size;
      for (final theme in [TrainForgeTheme.light, TrainForgeTheme.dark]) {
        await t.pumpWidget(
          _app(_Installer(), folder, theme: theme, scale: scale),
        );
        await wait(t);
        expect(t.takeException(), isNull, reason: '$size $scale');
      }
    }
  });
}
