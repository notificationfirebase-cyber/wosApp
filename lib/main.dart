import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

import 'common/connectivity_wrapper.dart';
import 'controller/splash_controller.dart';
import 'routes/navigation_routes.dart';

/// ✅ Background notification handler
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(
    RemoteMessage message) async {
  await Firebase.initializeApp();

  debugPrint(
      '🔔 Background Message: ${message.notification?.title}');
}

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
FlutterLocalNotificationsPlugin();

/// ✅ Android Notification Channel
const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'high_importance_channel',
  'High Importance Notifications',
  description: 'This channel is used for important notifications.',
  importance: Importance.high,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  /// ✅ Portrait only
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  /// ✅ Firebase init
  await Firebase.initializeApp();

  /// ✅ Background handler
  FirebaseMessaging.onBackgroundMessage(
    _firebaseMessagingBackgroundHandler,
  );

  /// ✅ iOS Notification Permission
  NotificationSettings settings =
  await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
    provisional: false,
  );

  debugPrint(
      '🔔 Permission Status: ${settings.authorizationStatus}');

  /// ✅ iOS Foreground Notification Presentation
  await FirebaseMessaging.instance
      .setForegroundNotificationPresentationOptions(
    alert: true,
    badge: true,
    sound: true,
  );

  /// ✅ FCM Token
  if (Platform.isIOS) {
    try {
      await Future.delayed(const Duration(seconds: 2));

      String? apnsToken =
      await FirebaseMessaging.instance.getAPNSToken();

      debugPrint("✅ APNS Token: $apnsToken");
    } catch (e) {
      debugPrint("❌ APNS Token Error: $e");
    }
  }

  try {
    String? token =
    await FirebaseMessaging.instance.getToken();

    debugPrint("✅ FCM Token: $token");
  } catch (e) {
    debugPrint("❌ FCM Token Error: $e");
  }

  /// ✅ Android Initialization
  const AndroidInitializationSettings androidSettings =
  AndroidInitializationSettings('@mipmap/ic_launcher');

  /// ✅ iOS Initialization
  const DarwinInitializationSettings iosSettings =
  DarwinInitializationSettings(
    requestAlertPermission: true,
    requestBadgePermission: true,
    requestSoundPermission: true,
  );

  /// ✅ Combined Initialization
  const InitializationSettings initializationSettings =
  InitializationSettings(
    android: androidSettings,
    iOS: iosSettings,
  );

  /// ✅ Initialize Local Notifications
  await flutterLocalNotificationsPlugin.initialize(
    initializationSettings,
    onDidReceiveNotificationResponse:
        (NotificationResponse details) {
      debugPrint(
          '🔔 Notification tapped: ${details.payload}');

      /// Navigate if needed
      // Get.toNamed(...);
    },
  );

  /// ✅ Create Android Notification Channel
  if (Platform.isAndroid) {
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  /// ✅ Foreground Notifications
  FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
    debugPrint(
        '🔔 Foreground Message: ${message.notification?.title}');

    RemoteNotification? notification = message.notification;

    if (notification != null) {
      /// ✅ Android Notification
      if (Platform.isAndroid) {
        flutterLocalNotificationsPlugin.show(
          notification.hashCode,
          notification.title,
          notification.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              channel.id,
              channel.name,
              channelDescription: channel.description,
              importance: Importance.high,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
          ),
          payload: message.data.toString(),
        );
      }

      /// ✅ iOS Local Notification
      if (Platform.isIOS) {
        flutterLocalNotificationsPlugin.show(
          notification.hashCode,
          notification.title,
          notification.body,
          const NotificationDetails(
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
            ),
          ),
          payload: message.data.toString(),
        );
      }
    }
  });

  /// ✅ Notification Tap from Background
  FirebaseMessaging.onMessageOpenedApp
      .listen((RemoteMessage message) {
    debugPrint(
        '🔔 Notification Clicked: ${message.data}');

    /// Navigate if needed
    // Get.toNamed(...);
  });

  /// ✅ App Opened From Terminated State
  RemoteMessage? initialMessage =
  await FirebaseMessaging.instance.getInitialMessage();

  if (initialMessage != null) {
    debugPrint(
        '🔔 Opened from terminated state: ${initialMessage.data}');
  }

  /// ✅ Splash Controller
  Get.put(SplashController(), permanent: true);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'WOS Parent',
      initialRoute: Pages.initRoute,
      getPages: Pages.appRoutes,
      builder: (context, child) =>
          ConnectivityWrapper(child: child!),
    );
  }
}