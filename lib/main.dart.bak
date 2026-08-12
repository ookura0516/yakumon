import 'dart:async';
import 'ookura/boot.dart';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:ookura_applock/ookura_applock.dart';
import 'package:ookura_compat/ookura_compat.dart';

import 'monetize/ad_service.dart';
import 'monetize/iap_service.dart';
import 'providers/study_provider.dart';
import 'rewards/badge_sync.dart';
import 'screens/root_scaffold.dart';
import 'theme.dart';

/// ストア用スクリーンショット・動作確認モード。
/// `--dart-define=SCREENSHOT_MODE=true` で広告などのダイアログをスキップ。
const bool kScreenshotMode = bool.fromEnvironment('SCREENSHOT_MODE');

void main() {
  // Always paint the UI first, even if optional service init fails. Awaiting
  // ads/IAP before runApp without a guard can leave a blank screen on launch
  // (App Store 2.1(a), reproduced on iPad). Init runs after the first frame.
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    await bootOokura();
    // ①④称号: 同梱の称号定義を BadgeModule へ登録する。
    registerYakumonBadges();
    runApp(const YakumonApp());
    WidgetsBinding.instance.addPostFrameCallback((_) => _initServices());
  }, (error, stack) {
    debugPrint('Uncaught zone error: $error');
  });
}

/// Best-effort init of optional services; never blocks first paint.
Future<void> _initServices() async {
  try {
    await OokuraCore.instance.init(appId: 'yakumon');
  } catch (_) {}
  try {
    await IapService.instance.initialize();
  } catch (e) {
    debugPrint('IAP init failed: $e');
  }
  if (!kScreenshotMode) {
    try {
      await AdService.instance.initialize();
    } catch (e) {
      debugPrint('Ad init failed: $e');
    }
  }
}

class YakumonApp extends StatelessWidget {
  const YakumonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => StudyProvider()..init(),
      child: MaterialApp(
        title: 'ヤクモン',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('ja'),
        supportedLocales: const [Locale('ja'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        // ⑧アプリロック: 最上位を AppLockGate でラップ（起動・復帰時に保護）。
        builder: (context, child) {
          final controller = AppLockModule.instance?.controller;
          final content = child ?? const SizedBox.shrink();
          if (controller == null) return content;
          return AppLockGate(controller: controller, child: content);
        },
        home: const RootScaffold(),
      ),
    );
  }
}
