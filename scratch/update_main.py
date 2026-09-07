import sys
path = r'd:\nattulinkapp\NaattuLink\lib\main.dart'
with open(path, 'r', encoding='utf-8') as f:
    content = f.read()

content = content.replace(
'''import 'package:naattulink/MVVM/model/services/notification_service.dart';''',
'''import 'package:naattulink/MVVM/model/services/notification_service.dart';
import 'package:naattulink/MVVM/View/Screen/User/services/service_details_page.dart';
import 'package:naattulink/MVVM/View/Screen/User/Booking_page/vehicles_auto_taxi_bookings/auto_taxi_page.dart';
import 'package:naattulink/MVVM/View/Screen/User/Booking_page/education_categories_page.dart';
import 'package:naattulink/MVVM/View/Screen/User/Booking_page/public_services_categories_page.dart';
import 'package:naattulink/MVVM/View/Screen/User/Booking_page/transportation_categories_page.dart';
import 'package:naattulink/MVVM/View/Screen/User/Booking_page/shops_categories_page.dart';
import 'package:naattulink/MVVM/View/Screen/User/Booking_page/healthcare_bookings/healthcare_categories_page.dart';
import 'package:naattulink/MVVM/View/Screen/User/Booking_page/helpline_page.dart';
import 'package:naattulink/MVVM/View/Screen/User/Booking_page/tuition_page.dart';
import 'package:naattulink/MVVM/View/Screen/User/Booking_page/generic_listing_page.dart';
import 'package:naattulink/MVVM/View/Screen/User/Booking_page/food_page.dart';
import 'package:naattulink/MVVM/View/Screen/User/Booking_page/internet_cafe_page.dart';
import 'package:naattulink/MVVM/View/Screen/User/Booking_page/pickup_page.dart';
import 'package:naattulink/MVVM/View/Screen/User/Booking_page/jcbs_page.dart';'''
)

content = content.replace(
'''        return GetMaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'NaattuLink',
          theme: ThemeData.light(),
          darkTheme: ThemeData.dark(),
          themeMode: state.themeMode,
          home: SplashScreen(),
          //  Bottomnvigationbar(),''',
'''        return GetMaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'NaattuLink',
          theme: ThemeData.light(),
          darkTheme: ThemeData.dark(),
          themeMode: state.themeMode,
          home: SplashScreen(),
          getPages: [
            GetPage(name: '/service/:id', page: () => ServiceDetailsPage(serviceId: Get.parameters['id']!)),
            GetPage(name: '/auto-taxi', page: () => const AutoTaxiPage()),
            GetPage(name: '/education', page: () => const EducationCategoriesPage()),
            GetPage(name: '/public-services', page: () => const PublicServicesCategoriesPage()),
            GetPage(name: '/transportation', page: () => const TransportationCategoriesPage()),
            GetPage(name: '/shops', page: () => const ShopsCategoriesPage()),
            GetPage(name: '/healthcare', page: () => const HealthcareCategoriesPage()),
            GetPage(name: '/helpline', page: () => const HelplinePage()),
            GetPage(name: '/tuition', page: () => const TuitionPage()),
            GetPage(name: '/generic-listing', page: () => const GenericListingPage(categoryName: "Listing")),
            GetPage(name: '/food', page: () => const FoodPage()),
            GetPage(name: '/internet-cafe', page: () => const InternetCafePage()),
            GetPage(name: '/pickup', page: () => const PickupPage()),
            GetPage(name: '/truck-jcb', page: () => const JcbsPage()),
          ],
          //  Bottomnvigationbar(),'''
)

with open(path, 'w', encoding='utf-8') as f:
    f.write(content)
