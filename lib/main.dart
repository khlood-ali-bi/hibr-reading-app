import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'home.dart';
import 'look.dart';
import 'shelf.dart';

const appName = 'حبر ورواية';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ReaderApp(Shelf()..load()));
}

class ReaderApp extends StatelessWidget {
  const ReaderApp(this.shelf, {super.key});
  final Shelf shelf;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: shelf,
        builder: (context, _) => MaterialApp(
          title: appName, debugShowCheckedModeBanner: false,
          scrollBehavior: const MaterialScrollBehavior().copyWith(dragDevices: PointerDeviceKind.values.toSet()), // السحب بالماوس أيضًا
          locale: const Locale('ar'), supportedLocales: const [Locale('ar')], localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: theme(Brightness.light), darkTheme: theme(Brightness.dark), themeMode: shelf.mode,
          home: shelf.ready ? Tabs(shelf) : const _Splash(),
        ),
      );
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) => const Scaffold(backgroundColor: pink, body: Center(child: Text(appName, style: TextStyle(fontFamily: 'ArefRuqaa', fontSize: 56, color: Colors.white))));
}
