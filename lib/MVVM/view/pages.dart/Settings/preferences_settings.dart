import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:swiftclean_admin/MVVM/model/models/admin_model.dart';
import 'package:swiftclean_admin/MVVM/utils/rbac_session.dart';
import 'package:file_picker/file_picker.dart';
import 'package:swiftclean_admin/core/imagekit/image_storage_type.dart';
import 'package:swiftclean_admin/services/imagekit_service.dart';
import 'package:swiftclean_admin/MVVM/view/pages.dart/Settings/home_app_bar_settings_card.dart';

// The customer app and this panel historically used different Firestore
// field names for the same settings. Prefer the customer-app (canonical)
// name, fall back to the legacy panel name / old renamed field. A present
// but empty new field falls through to the legacy field.
String configStringValue(
  Map<String, dynamic> data,
  List<String> keys, {
  String fallback = '',
}) {
  for (final key in keys) {
    final value = data[key];
    if (value is String && value.isNotEmpty) return value;
    if (value is num) return value.toString();
  }
  return fallback;
}

bool configBoolValue(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    if (value is bool) return value;
  }
  return false;
}

/// Firestore payload for App Version Management (without `lastUpdated`).
/// New compatibility names are written first-class and the legacy review
/// names are dual-written with the same values so app builds predating the
/// rename keep reading them; legacy keys are never deleted here. Applied
/// with `SetOptions(merge: true)`, so unrelated fields are preserved.
Map<String, dynamic> buildAppVersionSettingsMap({
  required String androidVersion,
  required String iosVersion,
  required String minAndroidVersion,
  required String minIosVersion,
  required String androidCompatibilityVersion,
  required String iosCompatibilityVersion,
  required String androidStoreUrl,
  required String iosStoreUrl,
  required bool forceUpdateAndroid,
  required bool forceUpdateIos,
  required bool optionalUpdateAndroid,
  required bool optionalUpdateIos,
}) {
  return {
    'appVersion': androidVersion,
    'iosAppVersion': iosVersion,
    'latest_version_android': androidVersion,
    'latest_version_ios': iosVersion,
    'min_version_android': minAndroidVersion,
    'min_version_ios': minIosVersion,
    'min_supported_version_android': minAndroidVersion,
    'min_supported_version_ios': minIosVersion,
    'android_compatibility_version': androidCompatibilityVersion,
    'ios_compatibility_version': iosCompatibilityVersion,
    'android_review_version': androidCompatibilityVersion,
    'ios_review_version': iosCompatibilityVersion,
    'play_store_url': androidStoreUrl,
    'app_store_url': iosStoreUrl,
    'store_url_android': androidStoreUrl,
    'store_url_ios': iosStoreUrl,
    'force_update_android': forceUpdateAndroid,
    'force_update_ios': forceUpdateIos,
    'force_update_enabled_android': forceUpdateAndroid,
    'force_update_enabled_ios': forceUpdateIos,
    'optional_update_enabled_android': optionalUpdateAndroid,
    'optional_update_enabled_ios': optionalUpdateIos,
  };
}

class PreferencesSettingsPage extends StatefulWidget {
  const PreferencesSettingsPage({super.key});

  @override
  State<PreferencesSettingsPage> createState() =>
      _PreferencesSettingsPageState();
}

class _PreferencesSettingsPageState extends State<PreferencesSettingsPage> {
  final _session = RbacSession();

  bool _can(String action) {
    return _session.hasPermission(Modules.settings, action);
  }

  String selectedTab = "General Settings";
  bool isLoading = true;

  final TextEditingController _supportEmailController = TextEditingController();
  final TextEditingController _supportPhoneController = TextEditingController();
  final TextEditingController _appVersionController = TextEditingController();
  final TextEditingController _iosAppVersionController =
      TextEditingController();
  final TextEditingController _platformNameController = TextEditingController();
  final TextEditingController _platformTaglineController =
      TextEditingController();
  String _defaultLanguage = 'English';
  String _timezone = 'Asia/Kolkata (GMT +05:30)';
  String _lastUpdated = 'Never';

  String appVersion = 'Loading...';

  // Original states for tracking unsaved changes
  String _origSupportEmail = '';
  String _origSupportPhone = '';
  String _origLanguage = 'English';
  String _origTimezone = 'Asia/Kolkata (GMT +05:30)';
  String _origAppVersion = '';
  String _origIosAppVersion = '';

  bool maintenanceMode = false;
  final TextEditingController _maintenanceMessageController =
      TextEditingController();
  bool _origMaintenanceMode = false;
  String _origMaintenanceMessage = '';

  // Saving states
  bool _isSavingGeneral = false;
  bool _isSavingMaintenance = false;

  // Home Page App Bar Settings
  String _appBarBgType = 'color';
  String _appBarImageUrl = '';
  String _appBarImageFileId = '';
  bool _isUploadingAppBar = false;
  bool _isSavingAppBar = false;

  // App Version Management
  final TextEditingController _minAndroidVersionController =
      TextEditingController();
  final TextEditingController _minIosVersionController =
      TextEditingController();
  final TextEditingController _androidCompatibilityVersionController =
      TextEditingController();
  final TextEditingController _iosCompatibilityVersionController =
      TextEditingController();
  final TextEditingController _androidStoreUrlController =
      TextEditingController();
  final TextEditingController _iosStoreUrlController = TextEditingController();

  bool _forceUpdateAndroid = false;
  bool _forceUpdateIos = false;
  bool _optionalUpdateAndroid = false;
  bool _optionalUpdateIos = false;

  String _origMinAndroidVersion = '';
  String _origMinIosVersion = '';
  String _origAndroidCompatibilityVersion = '';
  String _origIosCompatibilityVersion = '';
  String _origAndroidStoreUrl = '';
  String _origIosStoreUrl = '';
  bool _origForceUpdateAndroid = false;
  bool _origForceUpdateIos = false;
  bool _origOptionalUpdateAndroid = false;
  bool _origOptionalUpdateIos = false;

  bool _isSavingAppVersion = false;

  // App visibility (per-platform, read by customer app AppConfigService)
  bool _freeModeAndroid = false;
  bool _freeModeIos = false;
  bool _showPricesAndroid = true;
  bool _showPricesIos = true;
  bool _showPaymentMethodsAndroid = true;
  bool _showPaymentMethodsIos = true;

  bool _origFreeModeAndroid = false;
  bool _origFreeModeIos = false;
  bool _origShowPricesAndroid = true;
  bool _origShowPricesIos = true;
  bool _origShowPaymentMethodsAndroid = true;
  bool _origShowPaymentMethodsIos = true;

  bool _isSavingVisibility = false;

  bool get hasVisibilityChanges =>
      _freeModeAndroid != _origFreeModeAndroid ||
      _freeModeIos != _origFreeModeIos ||
      _showPricesAndroid != _origShowPricesAndroid ||
      _showPricesIos != _origShowPricesIos ||
      _showPaymentMethodsAndroid != _origShowPaymentMethodsAndroid ||
      _showPaymentMethodsIos != _origShowPaymentMethodsIos;

  bool get hasAppVersionChanges =>
      _appVersionController.text != _origAppVersion ||
      _iosAppVersionController.text != _origIosAppVersion ||
      _minAndroidVersionController.text != _origMinAndroidVersion ||
      _minIosVersionController.text != _origMinIosVersion ||
      _androidCompatibilityVersionController.text !=
          _origAndroidCompatibilityVersion ||
      _iosCompatibilityVersionController.text !=
          _origIosCompatibilityVersion ||
      _androidStoreUrlController.text != _origAndroidStoreUrl ||
      _iosStoreUrlController.text != _origIosStoreUrl ||
      _forceUpdateAndroid != _origForceUpdateAndroid ||
      _forceUpdateIos != _origForceUpdateIos ||
      _optionalUpdateAndroid != _origOptionalUpdateAndroid ||
      _optionalUpdateIos != _origOptionalUpdateIos;

  // Payment Config

  bool get hasFeaturePaymentChanges => hasPaymentChanges;

  bool get hasGeneralChanges =>
      _supportEmailController.text != _origSupportEmail ||
      _supportPhoneController.text != _origSupportPhone ||
      _defaultLanguage != _origLanguage ||
      _timezone != _origTimezone ||
      false;

  // Payment settings state
  final TextEditingController _platformFeeController = TextEditingController();
  final TextEditingController _serviceGstFeeController =
      TextEditingController();
  final TextEditingController _servicePlatformFeeController =
      TextEditingController();
  final TextEditingController _storeGstFeeController = TextEditingController();

  String _origPlatformFee = '10';
  String _platformFeeStatus = 'Active';
  String _origPlatformFeeStatus = 'Active';

  String _origStoreGstFee = '1';
  bool _storeGstFeeStatus = true;
  bool _origStoreGstFeeStatus = true;

  String _origServiceGstFee = '1';
  bool _serviceGstFeeStatus = true;
  bool _origServiceGstFeeStatus = true;

  String _origServicePlatformFee = '1';
  String _servicePlatformFeeStatus = 'Active';
  String _origServicePlatformFeeStatus = 'Active';

  bool _isSavingPayment = false;

  bool get hasPaymentChanges =>
      _platformFeeController.text != _origPlatformFee ||
      _platformFeeStatus != _origPlatformFeeStatus ||
      _storeGstFeeController.text != _origStoreGstFee ||
      _storeGstFeeStatus != _origStoreGstFeeStatus ||
      _serviceGstFeeController.text != _origServiceGstFee ||
      _serviceGstFeeStatus != _origServiceGstFeeStatus ||
      _servicePlatformFeeController.text != _origServicePlatformFee ||
      _servicePlatformFeeStatus != _origServicePlatformFeeStatus;

  final List<String> tabs = [
    "General Settings",
    "App Version Management",
    "Maintenance Mode",
    "Feature & Payment Configuration",
  ];

  @override
  void initState() {
    super.initState();
    _appVersionController.addListener(() => setState(() {}));
    _iosAppVersionController.addListener(() => setState(() {}));
    _supportEmailController.addListener(() => setState(() {}));
    _supportPhoneController.addListener(() => setState(() {}));
    _platformFeeController.addListener(() => setState(() {}));
    _storeGstFeeController.addListener(() => setState(() {}));
    _serviceGstFeeController.addListener(() => setState(() {}));
    _servicePlatformFeeController.addListener(() => setState(() {}));
    _minAndroidVersionController.addListener(() => setState(() {}));
    _minIosVersionController.addListener(() => setState(() {}));
    _androidCompatibilityVersionController.addListener(
      () => setState(() {}),
    );
    _iosCompatibilityVersionController.addListener(() => setState(() {}));
    _androidStoreUrlController.addListener(() => setState(() {}));
    _iosStoreUrlController.addListener(() => setState(() {}));
    _maintenanceMessageController.addListener(() => setState(() {}));

    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() {
          appVersion = '${packageInfo.version}+${packageInfo.buildNumber}';
        });
      }

      final doc =
          await FirebaseFirestore.instance
              .collection('platform_settings')
              .doc('general')
              .get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        _origSupportEmail = data['supportEmail'] ?? 'support@naattulink.com';
        _origSupportPhone = data['supportPhone'] ?? '+91 98765 43210';
        _origAppVersion = configStringValue(
          data,
          ['latest_version_android', 'appVersion'],
          fallback: '1.0.0',
        );
        _origIosAppVersion = configStringValue(
          data,
          ['latest_version_ios', 'iosAppVersion'],
          fallback: '1.0.0',
        );
        _origLanguage = data['defaultLanguage'] ?? 'English';
        _origTimezone = data['timezone'] ?? 'Asia/Kolkata (GMT +05:30)';

        _platformNameController.text = data['platformName'] ?? 'NaattuLink';
        _platformTaglineController.text =
            data['platformTagline'] ?? 'Your City, One App';

        _origPlatformFee = data['PlatformFee']?.toString() ?? '10';
        _origPlatformFeeStatus =
            data['PlatformFeeStatus']?.toString() ?? 'Active';
        _origStoreGstFee = data['StoreGSTFee']?.toString() ?? '1';
        _origStoreGstFeeStatus = data['StoreGSTFeeStatus'] as bool? ?? true;
        _origServiceGstFee = data['ServiceGSTFee']?.toString() ?? '1';
        _origServiceGstFeeStatus = data['ServiceGSTFeeStatus'] as bool? ?? true;
        _origServicePlatformFee = data['ServicePlatformFee']?.toString() ?? '1';
        _origServicePlatformFeeStatus =
            data['ServicePlatformFeeStatus']?.toString() ?? 'Active';
        _origMinAndroidVersion = configStringValue(
          data,
          ['min_version_android', 'min_supported_version_android'],
          fallback: '1.0.0',
        );
        _origMinIosVersion = configStringValue(
          data,
          ['min_version_ios', 'min_supported_version_ios'],
          fallback: '1.0.0',
        );
        _origAndroidCompatibilityVersion = configStringValue(data, [
          'android_compatibility_version',
          'android_review_version',
        ]);
        _origIosCompatibilityVersion = configStringValue(data, [
          'ios_compatibility_version',
          'ios_review_version',
        ]);
        _origAndroidStoreUrl = configStringValue(data, [
          'play_store_url',
          'store_url_android',
        ]);
        _origIosStoreUrl = configStringValue(data, [
          'app_store_url',
          'store_url_ios',
        ]);
        _origForceUpdateAndroid = configBoolValue(data, [
          'force_update_android',
          'force_update_enabled_android',
        ]);
        _origForceUpdateIos = configBoolValue(data, [
          'force_update_ios',
          'force_update_enabled_ios',
        ]);
        _origOptionalUpdateAndroid =
            data['optional_update_enabled_android'] as bool? ?? false;
        _origOptionalUpdateIos =
            data['optional_update_enabled_ios'] as bool? ?? false;
        _origFreeModeAndroid =
            data['free_mode_enabled_android'] as bool? ?? false;
        _origFreeModeIos = data['free_mode_enabled_ios'] as bool? ?? false;
        _origShowPricesAndroid =
            data['show_prices_android'] as bool? ?? true;
        _origShowPricesIos = data['show_prices_ios'] as bool? ?? true;
        _origShowPaymentMethodsAndroid =
            data['show_payment_methods_android'] as bool? ?? true;
        _origShowPaymentMethodsIos =
            data['show_payment_methods_ios'] as bool? ?? true;

        _origMaintenanceMode = configBoolValue(data, [
          'maintenance_mode',
          'maintenanceMode',
        ]);
        _origMaintenanceMessage = configStringValue(data, [
          'maintenance_message',
          'maintenanceMessage',
        ]);
      } else {
        _origSupportEmail = 'support@naattulink.com';
        _origSupportPhone = '+91 98765 43210';
        _origAppVersion = '1.0.0';
        _origIosAppVersion = '1.0.0';
        _origLanguage = 'English';
        _origTimezone = 'Asia/Kolkata (GMT +05:30)';

        _platformNameController.text = 'NaattuLink';
        _platformTaglineController.text = 'Your City, One App';
        _lastUpdated = 'Never';

        _origPlatformFee = '10';
        _origPlatformFeeStatus = 'Active';
        _origStoreGstFee = '1';
        _origStoreGstFeeStatus = true;
        _origServiceGstFee = '1';
        _origServiceGstFeeStatus = true;
        _origServicePlatformFee = '1';
        _origServicePlatformFeeStatus = 'Active';
        _origMinAndroidVersion = '1.0.0';
        _origMinIosVersion = '1.0.0';
        _origAndroidCompatibilityVersion = '';
        _origIosCompatibilityVersion = '';
        _origAndroidStoreUrl = '';
        _origIosStoreUrl = '';
        _origForceUpdateAndroid = false;
        _origForceUpdateIos = false;
        _origOptionalUpdateAndroid = false;
        _origOptionalUpdateIos = false;
        _origFreeModeAndroid = false;
        _origFreeModeIos = false;
        _origShowPricesAndroid = true;
        _origShowPricesIos = true;
        _origShowPaymentMethodsAndroid = true;
        _origShowPaymentMethodsIos = true;

        _origMaintenanceMode = false;
        _origMaintenanceMessage = '';
      }

      _supportEmailController.text = _origSupportEmail;
      _supportPhoneController.text = _origSupportPhone;
      _appVersionController.text = _origAppVersion;
      _iosAppVersionController.text = _origIosAppVersion;
      _defaultLanguage = _origLanguage;
      _timezone = _origTimezone;

      _platformFeeController.text = _origPlatformFee;
      _platformFeeStatus = _origPlatformFeeStatus;
      _storeGstFeeController.text = _origStoreGstFee;
      _storeGstFeeStatus = _origStoreGstFeeStatus;
      _serviceGstFeeController.text = _origServiceGstFee;
      _serviceGstFeeStatus = _origServiceGstFeeStatus;
      _servicePlatformFeeController.text = _origServicePlatformFee;
      _servicePlatformFeeStatus = _origServicePlatformFeeStatus;
      _minAndroidVersionController.text = _origMinAndroidVersion;
      _minIosVersionController.text = _origMinIosVersion;
      _androidCompatibilityVersionController.text =
          _origAndroidCompatibilityVersion;
      _iosCompatibilityVersionController.text = _origIosCompatibilityVersion;
      _androidStoreUrlController.text = _origAndroidStoreUrl;
      _iosStoreUrlController.text = _origIosStoreUrl;
      _forceUpdateAndroid = _origForceUpdateAndroid;
      _forceUpdateIos = _origForceUpdateIos;
      _optionalUpdateAndroid = _origOptionalUpdateAndroid;
      _optionalUpdateIos = _origOptionalUpdateIos;
      _freeModeAndroid = _origFreeModeAndroid;
      _freeModeIos = _origFreeModeIos;
      _showPricesAndroid = _origShowPricesAndroid;
      _showPricesIos = _origShowPricesIos;
      _showPaymentMethodsAndroid = _origShowPaymentMethodsAndroid;
      _showPaymentMethodsIos = _origShowPaymentMethodsIos;

      maintenanceMode = _origMaintenanceMode;
      _maintenanceMessageController.text = _origMaintenanceMessage;
    } catch (e) {
      debugPrint('Error loading settings: $e');
    }
    if (mounted) setState(() => isLoading = false);
  }

  @override
  void dispose() {
    _platformNameController.dispose();
    _platformTaglineController.dispose();
    _supportEmailController.dispose();
    _supportPhoneController.dispose();
    _appVersionController.dispose();
    _iosAppVersionController.dispose();
    _maintenanceMessageController.dispose();
    _platformFeeController.dispose();
    _storeGstFeeController.dispose();
    _serviceGstFeeController.dispose();
    _servicePlatformFeeController.dispose();
    _minAndroidVersionController.dispose();
    _minIosVersionController.dispose();
    _androidCompatibilityVersionController.dispose();
    _iosCompatibilityVersionController.dispose();
    _androidStoreUrlController.dispose();
    _iosStoreUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF8F9FA),
        body: Center(
          child: CircularProgressIndicator(color: const Color(0xFFFFC107)),
        ),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: LayoutBuilder(
        builder: (context, constraints) {
          bool isDesktop = constraints.maxWidth > 1000;
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 24),
                      _buildTabs(),
                      const SizedBox(height: 24),
                      if (isDesktop)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 17, child: _buildLeftColumn()),
                            const SizedBox(width: 24),
                            Expanded(flex: 10, child: _buildRightColumn()),
                          ],
                        )
                      else
                        Column(
                          children: [
                            _buildLeftColumn(),
                            const SizedBox(height: 24),
                            _buildRightColumn(),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              _buildFooter(),
            ],
          );
        },
      ),
    );
  }

  Future<void> _saveGeneralSettings() async {
    setState(() => _isSavingGeneral = true);
    try {
      await FirebaseFirestore.instance
          .collection('platform_settings')
          .doc('general')
          .set({
            'supportEmail': _supportEmailController.text,
            'supportPhone': _supportPhoneController.text,
            'defaultLanguage': _defaultLanguage,
            'timezone': _timezone,
            'appVersion': _appVersionController.text,
            'iosAppVersion': _iosAppVersionController.text,
            'latest_version_android': _appVersionController.text,
            'latest_version_ios': _iosAppVersionController.text,
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
      if (mounted) {
        setState(() {
          _origSupportEmail = _supportEmailController.text;
          _origSupportPhone = _supportPhoneController.text;
          _origLanguage = _defaultLanguage;
          _origTimezone = _timezone;
          _origAppVersion = _appVersionController.text;
          _origIosAppVersion = _iosAppVersionController.text;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('General settings saved successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving general settings: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingGeneral = false);
    }
  }

  Future<void> _savePaymentSettings() async {
    setState(() => _isSavingPayment = true);
    try {
      await FirebaseFirestore.instance
          .collection('platform_settings')
          .doc('general')
          .set({
            'PlatformFee': _platformFeeController.text,
            'PlatformFeeStatus': _platformFeeStatus,
            'StoreGSTFee': _storeGstFeeController.text,
            'StoreGSTFeeStatus': _storeGstFeeStatus,
            'ServiceGSTFee': _serviceGstFeeController.text,
            'ServiceGSTFeeStatus': _serviceGstFeeStatus,
            'ServicePlatformFee': _servicePlatformFeeController.text,
            'ServicePlatformFeeStatus': _servicePlatformFeeStatus,
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
      if (mounted) {
        setState(() {
          _origPlatformFee = _platformFeeController.text;
          _origPlatformFeeStatus = _platformFeeStatus;
          _origStoreGstFee = _storeGstFeeController.text;
          _origStoreGstFeeStatus = _storeGstFeeStatus;
          _origServiceGstFee = _serviceGstFeeController.text;
          _origServiceGstFeeStatus = _serviceGstFeeStatus;
          _origServicePlatformFee = _servicePlatformFeeController.text;
          _origServicePlatformFeeStatus = _servicePlatformFeeStatus;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment settings saved successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving payment settings: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingPayment = false);
    }
  }

  Future<void> _saveAppVersionSettings() async {
    // Basic validation
    final verRegex = RegExp(r'^\d+\.\d+\.\d+$');
    final androidCompatibility = _androidCompatibilityVersionController.text
        .trim();
    final iosCompatibility = _iosCompatibilityVersionController.text.trim();
    if (!verRegex.hasMatch(_appVersionController.text) ||
        !verRegex.hasMatch(_iosAppVersionController.text) ||
        !verRegex.hasMatch(_minAndroidVersionController.text) ||
        !verRegex.hasMatch(_minIosVersionController.text) ||
        (androidCompatibility.isNotEmpty &&
            !verRegex.hasMatch(androidCompatibility)) ||
        (iosCompatibility.isNotEmpty && !verRegex.hasMatch(iosCompatibility))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid version format. Use x.y.z (e.g. 1.2.10)'),
        ),
      );
      return;
    }

    setState(() => _isSavingAppVersion = true);
    try {
      await FirebaseFirestore.instance
          .collection('platform_settings')
          .doc('general')
          .set({
            ...buildAppVersionSettingsMap(
              androidVersion: _appVersionController.text,
              iosVersion: _iosAppVersionController.text,
              minAndroidVersion: _minAndroidVersionController.text,
              minIosVersion: _minIosVersionController.text,
              androidCompatibilityVersion: androidCompatibility,
              iosCompatibilityVersion: iosCompatibility,
              androidStoreUrl: _androidStoreUrlController.text,
              iosStoreUrl: _iosStoreUrlController.text,
              forceUpdateAndroid: _forceUpdateAndroid,
              forceUpdateIos: _forceUpdateIos,
              optionalUpdateAndroid: _optionalUpdateAndroid,
              optionalUpdateIos: _optionalUpdateIos,
            ),
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
      if (mounted) {
        setState(() {
          _origAppVersion = _appVersionController.text;
          _origIosAppVersion = _iosAppVersionController.text;
          _origMinAndroidVersion = _minAndroidVersionController.text;
          _origMinIosVersion = _minIosVersionController.text;
          _origAndroidCompatibilityVersion = androidCompatibility;
          _origIosCompatibilityVersion = iosCompatibility;
          _origAndroidStoreUrl = _androidStoreUrlController.text;
          _origIosStoreUrl = _iosStoreUrlController.text;
          _origForceUpdateAndroid = _forceUpdateAndroid;
          _origForceUpdateIos = _forceUpdateIos;
          _origOptionalUpdateAndroid = _optionalUpdateAndroid;
          _origOptionalUpdateIos = _optionalUpdateIos;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('App versions saved successfully.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving app versions: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingAppVersion = false);
    }
  }

  Future<void> _saveVisibilitySettings() async {
    setState(() => _isSavingVisibility = true);
    try {
      await FirebaseFirestore.instance
          .collection('platform_settings')
          .doc('general')
          .set({
            'free_mode_enabled_android': _freeModeAndroid,
            'free_mode_enabled_ios': _freeModeIos,
            'show_prices_android': _showPricesAndroid,
            'show_prices_ios': _showPricesIos,
            'show_payment_methods_android': _showPaymentMethodsAndroid,
            'show_payment_methods_ios': _showPaymentMethodsIos,
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
      if (mounted) {
        setState(() {
          _origFreeModeAndroid = _freeModeAndroid;
          _origFreeModeIos = _freeModeIos;
          _origShowPricesAndroid = _showPricesAndroid;
          _origShowPricesIos = _showPricesIos;
          _origShowPaymentMethodsAndroid = _showPaymentMethodsAndroid;
          _origShowPaymentMethodsIos = _showPaymentMethodsIos;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Visibility settings saved successfully'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving visibility settings: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingVisibility = false);
    }
  }

  Future<void> _saveMaintenance() async {
    if (maintenanceMode != _origMaintenanceMode) {
      bool confirm =
          await showDialog(
            context: context,
            builder:
                (context) => AlertDialog(
                  title: Text(
                    maintenanceMode
                        ? 'Enable Maintenance Mode?'
                        : 'Disable Maintenance Mode?',
                  ),
                  content: Text(
                    maintenanceMode
                        ? 'Users will not be able to access the app while maintenance mode is active. Proceed?'
                        : 'The app will be available to all users again. Proceed?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFC107),
                      ),
                      child: const Text(
                        'Confirm',
                        style: TextStyle(color: Colors.black),
                      ),
                    ),
                  ],
                ),
          ) ??
          false;
      if (!confirm) return;
    }
    setState(() => _isSavingMaintenance = true);

    try {
      await FirebaseFirestore.instance
          .collection('platform_settings')
          .doc('general')
          .set({
            'maintenanceMode': maintenanceMode,
            'maintenance_mode': maintenanceMode,
            'maintenanceMessage': _maintenanceMessageController.text,
            'maintenance_message': _maintenanceMessageController.text,
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
      if (mounted) {
        setState(() {
          _origMaintenanceMode = maintenanceMode;
          _origMaintenanceMessage = _maintenanceMessageController.text;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Site maintenance saved successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving site maintenance: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingMaintenance = false);
    }
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Settings',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
                letterSpacing: -0.5,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Manage your platform preferences and configurations',
              style: TextStyle(fontSize: 15, color: Color(0xFF64748B)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTabs() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children:
              tabs.map((tab) {
                bool isSelected = selectedTab == tab;
                return GestureDetector(
                  onTap: () => setState(() => selectedTab = tab),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color:
                              isSelected
                                  ? const Color(0xFFFFC107)
                                  : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Text(
                      tab,
                      style: TextStyle(
                        color:
                            isSelected
                                ? const Color(0xFF0F172A)
                                : const Color(0xFF64748B),
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w500,
                        fontSize: 15,
                      ),
                    ),
                  ),
                );
              }).toList(),
        ),
      ),
    );
  }

  Widget _buildLeftColumn() {
    if (selectedTab == "Feature & Payment Configuration") {
      return Column(
        children: [
          _buildPaymentSettingsCard(),
          const SizedBox(height: 24),
          _buildAppVisibilityCard(),
        ],
      );
    } else if (selectedTab == "App Version Management") {
      return Column(children: [_buildAppVersionManagementCard()]);
    } else if (selectedTab == "Maintenance Mode") {
      return Column(children: [_buildMaintenanceModeCard()]);
    }
    return Column(
      children: [
        _buildGeneralInfoCard(),
        const SizedBox(height: 24),
        const HomeAppBarSettingsCard(),
      ],
    );
  }

  Widget _buildRightColumn() {
    if (selectedTab == "Feature & Payment Configuration") {
      return const SizedBox.shrink();
    } else if (selectedTab == "App Version Management") {
      return const SizedBox.shrink();
    } else if (selectedTab == "Maintenance Mode") {
      return const SizedBox.shrink();
    }
    return Column(
      children: [
        _buildPlatformStatusCard(),
        const SizedBox(height: 24),
        _buildHomeAppBarImageCard(),
      ],
    );
  }

  bool _isUploadingAppBarImage = false;

  Future<void> _uploadAppBarImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (picked == null) return;

      setState(() => _isUploadingAppBarImage = true);
      final bytes = await picked.readAsBytes();
      final ref = FirebaseStorage.instance
          .ref()
          .child('app_config/home_app_bar_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      final downloadUrl = await ref.getDownloadURL();

      await FirebaseFirestore.instance
          .collection('app_config')
          .doc('home_app_bar')
          .set({
        'imageUrl': downloadUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Home App Bar image updated successfully.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to upload image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingAppBarImage = false);
    }
  }

  Future<void> _removeAppBarImage() async {
    setState(() => _isUploadingAppBarImage = true);
    try {
      await FirebaseFirestore.instance
          .collection('app_config')
          .doc('home_app_bar')
          .set({
        'imageUrl': '',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Home App Bar image removed. Default color restored.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to remove image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingAppBarImage = false);
    }
  }

  Widget _buildHomeAppBarImageCard() {
    return _buildCard(
      child: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('app_config')
            .doc('home_app_bar')
            .snapshots(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data() as Map<String, dynamic>?;
          final imageUrl = (data?['imageUrl'] ?? '').toString().trim();
          final hasImage = imageUrl.isNotEmpty;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Home Page App Bar Image',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Upload a custom background image for the mobile Home Page App Bar, or remove it to use the default navy color.',
                style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
              ),
              const SizedBox(height: 16),
              Container(
                height: 120,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F2E5A),
                  borderRadius: BorderRadius.circular(14),
                  image: hasImage
                      ? DecorationImage(
                          image: NetworkImage(imageUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: hasImage
                    ? null
                    : const Center(
                        child: Text(
                          'Default Color (#0F2E5A)',
                          style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 16),
              if (_can('edit'))
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed:
                          _isUploadingAppBarImage ? null : _uploadAppBarImage,
                      icon: _isUploadingAppBarImage
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(hasImage ? Icons.refresh : Icons.upload),
                      label: Text(hasImage ? 'Replace Image' : 'Upload Image'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F2E5A),
                        foregroundColor: Colors.white,
                      ),
                    ),
                    if (hasImage) ...[
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed:
                            _isUploadingAppBarImage ? null : _removeAppBarImage,
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        label: const Text('Remove',
                            style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHomeAppBarSettingsCard() {
    final bool hasImage =
        _appBarBgType == 'image' && _appBarImageUrl.isNotEmpty;

    return _buildCard(
      child: StreamBuilder<DocumentSnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('site_settings')
                .doc('home_page')
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasData && snapshot.data!.exists && !_isUploadingAppBar && !_isSavingAppBar) {
            final data = snapshot.data!.data() as Map<String, dynamic>?;
            final appBar = data?['appBar'] as Map<String, dynamic>?;
            if (appBar != null) {
              _appBarBgType = appBar['backgroundType']?.toString() ?? 'color';
              _appBarImageUrl = appBar['imageUrl']?.toString() ?? '';
              _appBarImageFileId = appBar['imageFileId']?.toString() ?? '';
            }
          }

          final bool activeHasImage =
              _appBarBgType == 'image' && _appBarImageUrl.isNotEmpty;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Home Page App Bar Settings',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Customize the Home Page App Bar background with an ImageKit-hosted image or restore the default #0F2E5A color.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 20),
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
                child: Container(
                  height: 120,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F2E5A),
                    image:
                        activeHasImage
                            ? DecorationImage(
                              image: NetworkImage(_appBarImageUrl),
                              fit: BoxFit.cover,
                            )
                            : null,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color:
                          activeHasImage
                              ? Colors.black.withValues(alpha: 0.28)
                              : Colors.transparent,
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 18,
                          backgroundColor: Color(0xFFFFB800),
                          child: Text(
                            'N',
                            style: TextStyle(
                              color: Color(0xFF0F2E5A),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'NaattuLink Home App Bar',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            activeHasImage ? 'Image Mode' : 'Default Color',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  ElevatedButton.icon(
                    onPressed:
                        (_isUploadingAppBar || !_can(Perms.edit))
                            ? null
                            : _pickAndUploadAppBarImage,
                    icon:
                        _isUploadingAppBar
                            ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : const Icon(Icons.cloud_upload_outlined, size: 18),
                    label: Text(
                      _isUploadingAppBar
                          ? 'Uploading...'
                          : (hasImage ? 'Replace Image' : 'Upload Image'),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F2E5A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                  ),
                  if (activeHasImage)
                    OutlinedButton.icon(
                      onPressed:
                          (_isSavingAppBar || !_can(Perms.edit))
                              ? null
                              : _confirmRemoveHomeAppBarImage,
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: Colors.red,
                      ),
                      label: const Text(
                        'Remove Image',
                        style: TextStyle(color: Colors.red),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _pickAndUploadAppBarImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      if (file.bytes == null) return;

      if (file.bytes!.length > 5 * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Image must be smaller than 5 MB.'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      setState(() => _isUploadingAppBar = true);
      final uploadRes = await ImageKitService().uploadImage(
        storageType: ImageStorageType.banners,
        imageBytes: file.bytes!,
        fileName: 'appbar_${DateTime.now().millisecondsSinceEpoch}_${file.name}',
      );

      await FirebaseFirestore.instance
          .collection('site_settings')
          .doc('home_page')
          .set({
            'appBar': {
              'backgroundType': 'image',
              'backgroundColor': '#0F2E5A',
              'imageUrl': uploadRes.imageUrl,
              'imageFileId': uploadRes.imageFileId,
              'updatedAt': FieldValue.serverTimestamp(),
            },
          }, SetOptions(merge: true));

      if (mounted) {
        setState(() {
          _appBarBgType = 'image';
          _appBarImageUrl = uploadRes.imageUrl;
          _appBarImageFileId = uploadRes.imageFileId;
          _isUploadingAppBar = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Home Page App Bar image published!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingAppBar = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Upload failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _confirmRemoveHomeAppBarImage() {
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Remove App Bar Image?'),
            content: const Text(
              'This will restore the default #0F2E5A background color on the Home Page App Bar.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _removeHomeAppBarImage();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Remove'),
              ),
            ],
          ),
    );
  }

  Future<void> _removeHomeAppBarImage() async {
    setState(() => _isSavingAppBar = true);
    try {
      await FirebaseFirestore.instance
          .collection('site_settings')
          .doc('home_page')
          .set({
            'appBar': {
              'backgroundType': 'color',
              'backgroundColor': '#0F2E5A',
              'imageUrl': '',
              'imageFileId': '',
              'updatedAt': FieldValue.serverTimestamp(),
            },
          }, SetOptions(merge: true));

      if (mounted) {
        setState(() {
          _appBarBgType = 'color';
          _appBarImageUrl = '';
          _appBarImageFileId = '';
          _isSavingAppBar = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('App Bar restored to default color.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSavingAppBar = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to remove image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.04),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: child,
    );
  }

  Widget _buildSectionHeader(
    String title,
    String subtitle,
    IconData icon,
    Color iconBgColor,
    Color iconColor,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: iconBgColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 22),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 14, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    bool readOnly = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          readOnly: readOnly,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: readOnly ? const Color(0xFF94A3B8) : const Color(0xFF0F172A),
          ),
          decoration: InputDecoration(
            filled: readOnly,
            fillColor: readOnly ? const Color(0xFFF8F9FA) : Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF4F46E5),
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReadOnlyContainer(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F9FA),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Color(0xFF94A3B8),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown(
    String label,
    String value,
    List<String> items, {
    void Function(String?)? onChanged,
    bool disabled = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
            filled: disabled,
            fillColor: disabled ? const Color(0xFFF8F9FA) : Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF4F46E5),
                width: 1.5,
              ),
            ),
          ),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: disabled ? const Color(0xFF94A3B8) : const Color(0xFF0F172A),
          ),
          icon: const Icon(
            Icons.keyboard_arrow_down,
            size: 20,
            color: Color(0xFF64748B),
          ),
          dropdownColor: Colors.white,
          items:
              items.map((String item) {
                return DropdownMenuItem<String>(
                  value: item,
                  child: Text(item, style: const TextStyle(fontSize: 14)),
                );
              }).toList(),
          onChanged: disabled ? null : (onChanged ?? (_) {}),
        ),
      ],
    );
  }

  Widget _buildGeneralInfoCard() {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            'General Information',
            'Update your platform basic information.',
            Icons.computer,
            const Color(0xFFFFF8E1), // Light amber background
            const Color(0xFF1E293B), // Dark slate icon for contrast
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _buildReadOnlyContainer('Platform Name', 'NaattuLink'),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildReadOnlyContainer(
                  'Platform Tagline',
                  'Your City, One App',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  'Support Email',
                  _supportEmailController,
                  readOnly: !_can('edit'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildTextField(
                  'Support Phone',
                  _supportPhoneController,
                  readOnly: !_can('edit'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildDropdown('Default Language', 'English', [
                  'English',
                  'Malayalam',
                  'Hindi',
                ], disabled: !_can('edit')),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildDropdown('Timezone', 'Asia/Kolkata (GMT +05:30)', [
                  'Asia/Kolkata (GMT +05:30)',
                  'UTC',
                ], disabled: !_can('edit')),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  'Android App Version',
                  _appVersionController,
                  readOnly: !_can('edit'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildTextField(
                  'iOS App Version',
                  _iosAppVersionController,
                  readOnly: !_can('edit'),
                ),
              ),
            ],
          ),
          if (_can('edit') && hasGeneralChanges) ...[
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: _isSavingGeneral ? null : _saveGeneralSettings,
                icon:
                    _isSavingGeneral
                        ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.black,
                            strokeWidth: 2,
                          ),
                        )
                        : const Icon(
                          Icons.save_outlined,
                          color: Colors.black,
                          size: 18,
                        ),
                label: Text(
                  _isSavingGeneral ? 'Saving...' : 'Save Changes',
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFC107),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPaymentSettingsCard() {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            'Payment Settings',
            'Update your platform fees and payment statuses.',
            Icons.payments_outlined,
            const Color(0xFFFFF8E1),
            const Color(0xFF1E293B),
          ),
          const SizedBox(height: 24),
          const Text(
            'Online Store Settings',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const Divider(color: Color(0xFFE2E8F0)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  'Platform Fee',
                  _platformFeeController,
                  readOnly: !_can('edit'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Platform Fee Status',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Switch(
                      value: _platformFeeStatus == 'Active',
                      onChanged:
                          _can('edit')
                              ? (val) => setState(
                                () =>
                                    _platformFeeStatus =
                                        val ? 'Active' : 'Inactive',
                              )
                              : null,
                      activeColor: const Color(0xFFFFC107),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  'Online Store GST Fee',
                  _storeGstFeeController,
                  readOnly: !_can('edit'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Store GST Fee Status',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Switch(
                      value: _storeGstFeeStatus,
                      onChanged:
                          _can('edit')
                              ? (val) =>
                                  setState(() => _storeGstFeeStatus = val)
                              : null,
                      activeColor: const Color(0xFFFFC107),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          const Text(
            'Services Settings',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const Divider(color: Color(0xFFE2E8F0)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  'Service GST Fee',
                  _serviceGstFeeController,
                  readOnly: !_can('edit'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Service GST Fee Status',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Switch(
                      value: _serviceGstFeeStatus,
                      onChanged:
                          _can('edit')
                              ? (val) =>
                                  setState(() => _serviceGstFeeStatus = val)
                              : null,
                      activeColor: const Color(0xFFFFC107),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  'Service Platform Fee',
                  _servicePlatformFeeController,
                  readOnly: !_can('edit'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Service Platform Fee Status',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Switch(
                      value: _servicePlatformFeeStatus == 'Active',
                      onChanged:
                          _can('edit')
                              ? (val) => setState(
                                () =>
                                    _servicePlatformFeeStatus =
                                        val ? 'Active' : 'Inactive',
                              )
                              : null,
                      activeColor: const Color(0xFFFFC107),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_can('edit') && hasPaymentChanges) ...[
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: _isSavingPayment ? null : _savePaymentSettings,
                icon:
                    _isSavingPayment
                        ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.black,
                            strokeWidth: 2,
                          ),
                        )
                        : const Icon(
                          Icons.save_outlined,
                          color: Colors.black,
                          size: 18,
                        ),
                label: Text(
                  _isSavingPayment ? 'Saving...' : 'Save Changes',
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFC107),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPlatformStatusCard() {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            'Platform Status',
            'Monitor the current status of the system.',
            Icons.speed_outlined,
            const Color(0xFFFFF8E1), // Light amber background
            const Color(0xFF1E293B), // Dark slate icon for contrast
          ),
          const SizedBox(height: 24),
          _buildStatusRowText('Support Email', _origSupportEmail),
          const SizedBox(height: 16),
          _buildStatusRowText('Support Phone', _origSupportPhone),
          const SizedBox(height: 16),
          _buildStatusRowText('Android Version', _origAppVersion),
          const SizedBox(height: 16),
          _buildStatusRowText('iOS Version', _origIosAppVersion),
        ],
      ),
    );
  }

  Widget _buildStatusRowText(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: Colors.black87),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            color: Colors.black87,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusRow(String label, String status, bool isPositive) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: Colors.black87),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: isPositive ? Colors.green.shade50 : Colors.red.shade50,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            status,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isPositive ? Colors.green.shade700 : Colors.red.shade700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusRowWithDot(String label, String status, Color dotColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: Colors.black87),
        ),
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              status,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black87,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAppVersionManagementCard() {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            'App Version Management',
            'Manage app versions and forced updates for Android and iOS.',
            Icons.system_update_rounded,
            const Color(0xFFE0E7FF),
            const Color(0xFF3730A3),
          ),
          const SizedBox(height: 24),
          const Text(
            'Android Configuration',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const Divider(color: Color(0xFFE2E8F0)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  'Latest Android Version',
                  _appVersionController,
                  readOnly: !_can('edit'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildTextField(
                  'Minimum Supported Version',
                  _minAndroidVersionController,
                  readOnly: !_can('edit'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildTextField(
            'Android Compatibility Version (optional)',
            _androidCompatibilityVersionController,
            readOnly: !_can('edit'),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _buildTextField(
                  'Google Play Store URL',
                  _androidStoreUrlController,
                  readOnly: !_can('edit'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Force Update Android',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Switch(
                      value: _forceUpdateAndroid,
                      onChanged:
                          _can('edit')
                              ? (val) =>
                                  setState(() => _forceUpdateAndroid = val)
                              : null,
                      activeColor: const Color(0xFFFFC107),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Optional Update',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Switch(
                      value: _optionalUpdateAndroid,
                      onChanged:
                          _can('edit')
                              ? (val) =>
                                  setState(() => _optionalUpdateAndroid = val)
                              : null,
                      activeColor: const Color(0xFFFFC107),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          const Text(
            'iOS Configuration',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const Divider(color: Color(0xFFE2E8F0)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  'Latest iOS Version',
                  _iosAppVersionController,
                  readOnly: !_can('edit'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildTextField(
                  'Minimum Supported Version',
                  _minIosVersionController,
                  readOnly: !_can('edit'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildTextField(
            'iOS Compatibility Version (optional)',
            _iosCompatibilityVersionController,
            readOnly: !_can('edit'),
          ),
          const SizedBox(height: 6),
          const Text(
            'Payment visibility is automatically controlled by comparing the installed app version with this compatibility version. Payments are hidden when both versions match.',
            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 6),
          const Text(
            'Example — Android Compatibility Version: 1.0.1\n'
            '• Installed Android 1.0.0 → Payment UI visible.\n'
            '• Installed Android 1.0.1 → Payment UI hidden.\n'
            '• Installed Android 1.0.2 → Payment UI visible.\n'
            'iOS operates independently using iOS Compatibility Version.',
            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _buildTextField(
                  'App Store URL',
                  _iosStoreUrlController,
                  readOnly: !_can('edit'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Force Update iOS',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Switch(
                      value: _forceUpdateIos,
                      onChanged:
                          _can('edit')
                              ? (val) => setState(() => _forceUpdateIos = val)
                              : null,
                      activeColor: const Color(0xFFFFC107),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Optional Update',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Switch(
                      value: _optionalUpdateIos,
                      onChanged:
                          _can('edit')
                              ? (val) =>
                                  setState(() => _optionalUpdateIos = val)
                              : null,
                      activeColor: const Color(0xFFFFC107),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_can('edit') && hasAppVersionChanges) ...[
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: _isSavingAppVersion ? null : _saveAppVersionSettings,
                icon:
                    _isSavingAppVersion
                        ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.black,
                            strokeWidth: 2,
                          ),
                        )
                        : const Icon(
                          Icons.save_outlined,
                          color: Colors.black,
                          size: 18,
                        ),
                label: Text(
                  _isSavingAppVersion ? 'Saving Draft...' : 'Save as Draft',
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFC107),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVisibilitySwitchRow(
    String label,
    String description,
    bool value,
    void Function(bool)? onChanged,
  ) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: _can('edit') ? onChanged : null,
          activeColor: const Color(0xFFFFC107),
        ),
      ],
    );
  }

  Widget _buildAppVisibilityCard() {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            'App Visibility & Payments',
            'Hide amounts and payment navigation in the customer app, per platform.',
            Icons.visibility_outlined,
            const Color(0xFFEFF6FF),
            const Color(0xFF1D4ED8),
          ),
          const SizedBox(height: 24),
          const Text(
            'Android Configuration',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const Divider(color: Color(0xFFE2E8F0)),
          const SizedBox(height: 8),
          _buildVisibilitySwitchRow(
            'Free Mode Android',
            'Show "Free" instead of the amount.',
            _freeModeAndroid,
            (val) => setState(() => _freeModeAndroid = val),
          ),
          _buildVisibilitySwitchRow(
            'Show Prices Android',
            'Turn off to hide amount/price text.',
            _showPricesAndroid,
            (val) => setState(() => _showPricesAndroid = val),
          ),
          _buildVisibilitySwitchRow(
            'Show Payment Methods Android',
            'Turn off to hide Book/Pay navigation in the service flow.',
            _showPaymentMethodsAndroid,
            (val) => setState(() => _showPaymentMethodsAndroid = val),
          ),
          const SizedBox(height: 24),
          const Text(
            'iOS Configuration',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const Divider(color: Color(0xFFE2E8F0)),
          const SizedBox(height: 8),
          _buildVisibilitySwitchRow(
            'Free Mode iOS',
            'Show "Free" instead of the amount.',
            _freeModeIos,
            (val) => setState(() => _freeModeIos = val),
          ),
          _buildVisibilitySwitchRow(
            'Show Prices iOS',
            'Turn off to hide amount/price text.',
            _showPricesIos,
            (val) => setState(() => _showPricesIos = val),
          ),
          _buildVisibilitySwitchRow(
            'Show Payment Methods iOS',
            'Turn off to hide Book/Pay navigation in the service flow.',
            _showPaymentMethodsIos,
            (val) => setState(() => _showPaymentMethodsIos = val),
          ),
          if (_can('edit') && hasVisibilityChanges) ...[
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: _isSavingVisibility ? null : _saveVisibilitySettings,
                icon:
                    _isSavingVisibility
                        ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.black,
                            strokeWidth: 2,
                          ),
                        )
                        : const Icon(
                          Icons.save_outlined,
                          color: Colors.black,
                          size: 18,
                        ),
                label: Text(
                  _isSavingVisibility ? 'Saving...' : 'Save Visibility Settings',
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFC107),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMaintenanceModeCard() {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            'Maintenance Mode',
            'Take the platform offline for maintenance.',
            Icons.build_circle_outlined,
            const Color(0xFFFEF2F2),
            const Color(0xFFDC2626),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Enable Maintenance Mode',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'When enabled, the app will show the maintenance message.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              Switch(
                value: maintenanceMode,
                onChanged:
                    _can('edit')
                        ? (val) => setState(() => maintenanceMode = val)
                        : null,
                activeColor: const Color(0xFFDC2626),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildTextField(
            'Maintenance Message',
            _maintenanceMessageController,
            maxLines: 3,
            readOnly: !_can('edit'),
          ),
          if (_can('edit') &&
              (maintenanceMode != _origMaintenanceMode ||
                  _maintenanceMessageController.text !=
                      _origMaintenanceMessage)) ...[
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: _isSavingMaintenance ? null : _saveMaintenance,
                icon:
                    _isSavingMaintenance
                        ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                        : const Icon(
                          Icons.save_outlined,
                          color: Colors.white,
                          size: 18,
                        ),
                label: Text(
                  _isSavingMaintenance
                      ? 'Saving...'
                      : 'Save Maintenance Settings',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.black12, width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            '© 2024 NaattuLink. All rights reserved.',
            style: TextStyle(fontSize: 13, color: Colors.grey),
          ),
          Row(
            children: const [
              Text(
                'Privacy Policy',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              SizedBox(width: 16),
              Text('•', style: TextStyle(fontSize: 13, color: Colors.grey)),
              SizedBox(width: 16),
              Text(
                'Terms of Service',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              SizedBox(width: 16),
              Text('•', style: TextStyle(fontSize: 13, color: Colors.grey)),
              SizedBox(width: 16),
              Text(
                'Help Center',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
