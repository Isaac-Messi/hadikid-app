import 'dart:async';
import 'package:carpooling/core/app_settings.dart';
import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/routes/app_routes.dart';
import 'package:carpooling/services/deep_link_service.dart';
import 'package:carpooling/services/one_signle_notificaiton_service.dart';
import 'package:carpooling/services/revenue_cat_service.dart';
import 'package:carpooling/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Play Photo/Video policy: use Android system Photo Picker (no READ_MEDIA_*).
  final imagePickerImplementation = ImagePickerPlatform.instance;
  if (imagePickerImplementation is ImagePickerAndroid) {
    imagePickerImplementation.useAndroidPhotoPicker = true;
  }

  await AppSettings.instance.load();

  await DeepLinkService.prepareInitialLink();

  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));
  runApp(const HadiKidApp());

  unawaited(OneSignalHelper.initialize());
  unawaited(RevenueCatService.initialize());
}

class HadiKidApp extends StatefulWidget {
  const HadiKidApp({super.key});

  @override
  State<HadiKidApp> createState() => _HadiKidAppState();
}

class _HadiKidAppState extends State<HadiKidApp> {
  @override
  void initState() {
    super.initState();
    AppSettings.instance.addListener(_onSettingsChanged);
    DeepLinkService.instance.init(appRouter);
  }

  @override
  void dispose() {
    AppSettings.instance.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;

    return ScreenUtilInit(
      designSize: const Size(428, 926),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp.router(
          title: 'HadiKid',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          locale: settings.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: appRouter,
        );
      },
    );
  }
}