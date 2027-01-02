// Pictures of the mission, to look at, not to compare. See shop_look_test.dart for how to make them.
import 'dart:io';

import 'package:child_treatment/home/look.dart';
import 'package:child_treatment/main.dart';
import 'package:child_treatment/mission/bridge_screen.dart';
import 'package:child_treatment/widgets/scene.dart';
import 'package:child_treatment/widgets/sfx.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(File(file).readAsBytes().then((b) => ByteData.view(b.buffer)));
  }
  await loader.load();
}

void main() {
  final skip = Platform.environment['LOOK'] == null;

  setUpAll(() async {
    if (skip) {
      return;
    }
    Sfx.muted = true;
    await _font('Look', ['C:/Windows/Fonts/arial.ttf', 'C:/Windows/Fonts/arialbd.ttf']);
    await _font('LookEmoji', ['C:/Windows/Fonts/seguiemj.ttf']);
    await _font('Fredoka', ['assets/fonts/play/Fredoka.ttf']);
    await _font('MaterialIcons', ['${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  });

  Future<void> open(WidgetTester tester, Widget home, Size size) async {
    Scene.animate = false;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    final theme = appTheme(Look.of(LookKind.meadow));
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      debugShowCheckedModeBanner: false,
      locale: const Locale('he'),
      supportedLocales: const [Locale('he')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: theme.copyWith(textTheme: theme.textTheme.apply(fontFamily: 'Look', fontFamilyFallback: ['LookEmoji'])),
      builder: (context, child) => DefaultTextStyle.merge(style: const TextStyle(fontFamilyFallback: ['LookEmoji']), child: child!),
      home: home,
    ));
    await tester.pump();
  }

  for (final (name, size) in const [('wide', Size(1280, 800)), ('window', Size(932, 733)), ('phone', Size(412, 860)), ('small', Size(360, 640))]) {
    testWidgets('the bridge, $name', skip: skip, (tester) async {
      await open(tester, const BridgeScreen(), size);
      var n = 0;
      Future<void> shot() => expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/mission_${name}_${n++}.png'));
      Future<void> tap(List<String> keys) async {
        for (final k in keys) {
          await tester.tap(find.byKey(ValueKey(k)));
          await tester.pump(const Duration(milliseconds: 500));
        }
      }

      await shot();
      await tap(['plank-8', 'spot-4']);
      await shot();
      await tap(['spot-8', 'plank-2', 'spot-2', 'plank-4', 'spot-4', 'bridge-cross']);
      await shot();
      await tap(['guess-2', 'cut-4', 'cut-2', 'part-4-0', 'part-2-0', 'side-4', 'bridge-next', 'laid-2', 'saw-8', 'bench-0', 'bench-0']);
      await shot();
      await tap(['bridge-give']);
      await shot();
      await tap(['tile-put', 'tile-new', 'tile-on', 'tile-red', 'bridge-tell', 'bridge-help']);
      await shot();
      await tap(['tile-on', 'tile-red', 'tile-under', 'tile-blue', 'bridge-tell']);
      await shot();
      await tap(['tile-under', 'tile-blue', 'tile-next', 'tile-blue', 'bridge-tell', 'run', 'run']);
      await shot();
      await tap(['run', 'run']);
      await shot();
    });
  }

  testWidgets('the door to the bridge', skip: skip, (tester) async {
    await open(tester, const Scaffold(body: SingleChildScrollView(child: BridgeDoorCard())), const Size(860, 360));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/mission_door.png'));
  });
}
