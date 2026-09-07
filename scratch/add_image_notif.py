import sys
path = r'd:\nattulinkapp\NaattuLink\lib\MVVM\model\services\notification_service.dart'
with open(path, 'r', encoding='utf-8') as f:
    content = f.read()

content = content.replace(
'''import 'package:get/get.dart';''',
'''import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:typed_data';'''
)

content = content.replace(
'''  void _showLocalNotification(
      RemoteMessage message, AndroidNotificationChannel channel) {
    RemoteNotification? notification = message.notification;
    AndroidNotification? android = message.notification?.android;

    if (notification != null && android != null) {
      _localNotificationsPlugin.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: message.data['deepLink'] as String?,
      );
    }
  }''',
'''  Future<void> _showLocalNotification(
      RemoteMessage message, AndroidNotificationChannel channel) async {
    RemoteNotification? notification = message.notification;
    AndroidNotification? android = message.notification?.android;

    if (notification != null && android != null) {
      BigPictureStyleInformation? bigPictureStyleInformation;
      
      if (android.imageUrl != null && android.imageUrl!.isNotEmpty) {
        try {
          final response = await http.get(Uri.parse(android.imageUrl!));
          if (response.statusCode == 200) {
            final Uint8List bytes = response.bodyBytes;
            bigPictureStyleInformation = BigPictureStyleInformation(
              ByteArrayAndroidBitmap(bytes),
              hideExpandedLargeIcon: true,
            );
          }
        } catch (e) {
          debugPrint("Failed to load image for local notification: $e");
        }
      }

      _localNotificationsPlugin.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            icon: '@mipmap/ic_launcher',
            styleInformation: bigPictureStyleInformation,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: message.data['deepLink'] as String?,
      );
    }
  }'''
)

with open(path, 'w', encoding='utf-8') as f:
    f.write(content)
