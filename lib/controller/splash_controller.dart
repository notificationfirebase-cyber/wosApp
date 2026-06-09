import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../routes/navigation_routes.dart';
import '../service/device_token_service.dart';

class SplashController extends GetxController {

  @override
  void onInit() {
    super.onInit();
    Timer(const Duration(seconds: 3), () {
      _onLoad();
    });
  }

  Future<void> _onLoad() async {
    // Check internet before navigating to login (which loads a WebView)
    final hasInternet = await _hasRealInternet();

    if (!hasInternet) {
      Get.offAllNamed(Pages.routeNoInternet);
    } else {
      await _saveDeviceToken(); // ← add this

      Get.offAllNamed(Pages.routeLogin);
    }
  }

  Future<bool> _hasRealInternet() async {
    try {
      // First check network adapter
      final results = await Connectivity().checkConnectivity();
      final hasNetwork = results.any((r) => r != ConnectivityResult.none);
      if (!hasNetwork) return false;

      // Then confirm real internet via DNS
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 5));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }



  Future<void> _saveDeviceToken() async {
    try {
      String? fcmToken;

      /// ✅ iOS Handling
      if (Platform.isIOS) {
        try {
          /// Wait little for APNS token
          await Future.delayed(
            const Duration(seconds: 2),
          );

          final apnsToken =
          await FirebaseMessaging.instance.getAPNSToken();

          debugPrint("✅ APNS Token: $apnsToken");

          /// If APNS token exists then get FCM token
          if (apnsToken != null) {
            fcmToken =
            await FirebaseMessaging.instance.getToken();
          }
        } catch (e) {
          debugPrint(
              "❌ iOS Token Error: $e");
        }
      } else {
        /// ✅ Android
        fcmToken =
        await FirebaseMessaging.instance.getToken();
      }

      debugPrint("=================================");
      debugPrint("FCM TOKEN: $fcmToken");
      debugPrint("=================================");

      /// ✅ Save token to server
      if (fcmToken != null &&
          fcmToken.isNotEmpty) {
        final service = DeviceTokenService();

        await service.saveDeviceToken(
          token: fcmToken,
          deviceType:
          Platform.isAndroid ? 'android' : 'ios',
        );

        debugPrint("✅ Device token saved");
      } else {
        debugPrint(
            "❌ FCM token or auth token missing");
      }
    } catch (e) {
      debugPrint("❌ Save Device Token Error: $e");
    }
  }
}