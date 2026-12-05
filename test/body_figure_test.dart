import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainforge/features/body/domain/measures.dart';
import 'package:trainforge/features/body/presentation/body_figure.dart';
import 'package:trainforge/features/body/presentation/measures_views.dart';
import 'package:trainforge/features/onboarding/onboarding_profile.dart';

void main() {
  Future<OnboardingController> pump(WidgetTester t, Widget child) async {
    final c = OnboardingController(store: MemoryOnboardingStore());
    await c.load('a');
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: MediaQuery(
          // Still: the sway would keep pumpAndSettle waiting.
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: OnboardingScope(
              controller: c,
              accountId: 'a',
              child: SingleChildScrollView(child: child),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    return c;
  }

  Iterable<String> layers(WidgetTester t) => t
      .widgetList<SvgPicture>(find.byType(SvgPicture))
      .map((s) => s.bytesLoader)
      .whereType<SvgAssetLoader>()
      .map((l) => l.assetName.split('/').last);

  test('every layer the figure can use is in the assets folder', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final asset in FigureLook.allAssets) {
      final data = await rootBundle.loadString(asset);
      expect(data, startsWith('<svg'), reason: asset);
    }
  });

  test('hair, age and body are independent; grey hair keeps the length', () {
    for (final body in OnboardingProfile.figureBodies) {
      for (final hair in OnboardingProfile.figureHairs) {
        for (final age in OnboardingProfile.figureAges) {
          final look = FigureLook(body: body, hair: hair, age: age);
          expect(look.bodyLayer, body == 'bust' ? 'pose2' : 'pose');
          expect(look.headLayer, isNotEmpty);
        }
      }
    }
    expect(const FigureLook(hair: 'longo', age: 'idosa').headLayer, 'graybun');
    expect(const FigureLook(hair: 'sem', age: 'idosa').headLayer, 'nohair');
    expect(
      const FigureLook(body: 'bust', hair: 'curto').headLayer,
      const FigureLook(body: 'flat', hair: 'curto').headLayer,
    );
  });

  testWidgets('the picker saves each choice on its own', (t) async {
    final c = await pump(t, const FigurePicker());
    expect(find.text('Quem aparece nos exemplos'), findsOneWidget);
    expect(layers(t), contains('pose.svg'));
    await t.tap(find.text('Com seios'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cacheado'));
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel('Tom 9 de 10'));
    await t.pumpAndSettle();
    final p = c.profile('a')!;
    expect(p.figureBody, 'bust');
    expect(p.figureHair, 'cacheado');
    expect(p.figureAge, 'adulta');
    expect(p.figureTone, 8);
    expect(layers(t), containsAll(['pose2.svg', 'longcurly.svg']));
    await t.ensureVisible(find.text('Idosa'));
    await t.pumpAndSettle();
    await t.tap(find.text('Idosa'));
    await t.pumpAndSettle();
    expect(c.profile('a')!.figureHair, 'cacheado');
    expect(layers(t), contains('grayshort.svg'));
  });

  test('the prosthesis has its own drawing and moves the calf line', () {
    const two = FigureLook(body: 'bust');
    const prost = FigureLook(body: 'bust', leg: 'protese');
    expect(prost.bodyLayer, 'pose2-prost');
    expect(const FigureLook(leg: 'protese').bodyLayer, 'pose-prost');
    expect(prost.lines[MeasureSite.calf], isNot(two.lines[MeasureSite.calf]));
    expect(prost.lines[MeasureSite.waist], two.lines[MeasureSite.waist]);
    // On the flat body the calf line is already on the other leg.
    expect(
      const FigureLook(leg: 'protese').lines[MeasureSite.calf],
      const FigureLook().lines[MeasureSite.calf],
    );
  });

  testWidgets('the picker saves the prosthetic leg on its own', (t) async {
    final c = await pump(t, const FigurePicker());
    await t.ensureVisible(find.text('Perna protética'));
    await t.pumpAndSettle();
    await t.tap(find.text('Perna protética'));
    await t.pumpAndSettle();
    expect(c.profile('a')!.figureLeg, 'protese');
    expect(layers(t), contains('pose-prost.svg'));
  });

  testWidgets('measures draw the chosen person; the reference picker '
      'keeps the plain silhouette', (t) async {
    await pump(
      t,
      const BodySilhouette(
        reference: 'female',
        sites: MeasureSite.basic,
        figure: true,
      ),
    );
    expect(layers(t), contains('pose2.svg'));
    await pump(
      t,
      const BodySilhouette(reference: 'female', sites: MeasureSite.basic),
    );
    expect(layers(t), isEmpty);
  });
}
