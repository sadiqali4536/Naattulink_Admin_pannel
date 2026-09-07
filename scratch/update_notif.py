import sys
path = r'd:\nattulinkapp\NaattuLink\lib\MVVM\model\services\notification_service.dart'
with open(path, 'r', encoding='utf-8') as f:
    content = f.read()

content = content.replace(
'''    // 6. Handling notification open app from background
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint("Message clicked!");
      // Handle the data
    });

    // 7. Handling notification when app was terminated
    RemoteMessage? initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      debugPrint("App opened from terminated state via notification");
      // Handle the data
    }''',
'''    // 6. Handling notification open app from background
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint("Message clicked!");
      _handleDeepLink(message.data['deepLink']);
    });

    // 7. Handling notification when app was terminated
    RemoteMessage? initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      debugPrint("App opened from terminated state via notification");
      Future.delayed(const Duration(milliseconds: 500), () {
        _handleDeepLink(initialMessage.data['deepLink']);
      });
    }'''
)

content = content.replace(
'''        ),
        payload: message.data.toString(), // Simplified payload
      );
    }
  }

  void _handleNotificationTap(String? payload) {
    if (payload != null) {
      debugPrint("Notification tapped with payload: $payload");
      // Navigate to required screen or process data
    }
  }''',
'''        ),
        payload: message.data['deepLink'] as String?,
      );
    }
  }

  void _handleNotificationTap(String? payload) {
    if (payload != null && payload.isNotEmpty) {
      debugPrint("Notification tapped with payload deepLink: $payload");
      _handleDeepLink(payload);
    }
  }

  void _handleDeepLink(dynamic deepLink) {
    if (deepLink != null && deepLink is String && deepLink.isNotEmpty) {
      debugPrint("Navigating to deep link: $deepLink");
      try {
        Get.toNamed(deepLink);
      } catch (e) {
        debugPrint("Error navigating to deep link: $e");
      }
    }
  }'''
)

with open(path, 'w', encoding='utf-8') as f:
    f.write(content)
