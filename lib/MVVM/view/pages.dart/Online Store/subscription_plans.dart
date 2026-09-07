import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:swiftclean_admin/MVVM/model/models/admin_model.dart';
import 'package:swiftclean_admin/MVVM/utils/rbac_session.dart';

class CurrencyModel {
  final String code;
  final String name;
  final String symbol;
  final String flag;
  final String country;

  const CurrencyModel({
    required this.code,
    required this.name,
    required this.symbol,
    required this.flag,
    required this.country,
  });
}

const List<CurrencyModel> worldCurrencies = [
  CurrencyModel(
    code: "INR",
    name: "Indian Rupee",
    symbol: "₹",
    flag: "🇮🇳",
    country: "India",
  ),
  CurrencyModel(
    code: "USD",
    name: "US Dollar",
    symbol: "\$",
    flag: "🇺🇸",
    country: "United States",
  ),
  CurrencyModel(
    code: "GBP",
    name: "British Pound",
    symbol: "£",
    flag: "🇬🇧",
    country: "United Kingdom",
  ),
  CurrencyModel(
    code: "EUR",
    name: "Euro",
    symbol: "€",
    flag: "🇪🇺",
    country: "European Union",
  ),
  CurrencyModel(
    code: "JPY",
    name: "Japanese Yen",
    symbol: "¥",
    flag: "🇯🇵",
    country: "Japan",
  ),
  CurrencyModel(
    code: "AED",
    name: "UAE Dirham",
    symbol: "د.إ",
    flag: "🇦🇪",
    country: "United Arab Emirates",
  ),
  CurrencyModel(
    code: "AUD",
    name: "Australian Dollar",
    symbol: "A\$",
    flag: "🇦🇺",
    country: "Australia",
  ),
  CurrencyModel(
    code: "CAD",
    name: "Canadian Dollar",
    symbol: "C\$",
    flag: "🇨🇦",
    country: "Canada",
  ),
  CurrencyModel(
    code: "CNY",
    name: "Chinese Yuan",
    symbol: "¥",
    flag: "🇨🇳",
    country: "China",
  ),
  CurrencyModel(
    code: "SGD",
    name: "Singapore Dollar",
    symbol: "S\$",
    flag: "🇸🇬",
    country: "Singapore",
  ),
  CurrencyModel(
    code: "CHF",
    name: "Swiss Franc",
    symbol: "CHF",
    flag: "🇨🇭",
    country: "Switzerland",
  ),
  CurrencyModel(
    code: "NZD",
    name: "New Zealand Dollar",
    symbol: "NZ\$",
    flag: "🇳🇿",
    country: "New Zealand",
  ),
];

class SubscriptionPlansPage extends StatefulWidget {
  const SubscriptionPlansPage({super.key});

  @override
  State<SubscriptionPlansPage> createState() => _SubscriptionPlansPageState();
}

class _SubscriptionPlansPageState extends State<SubscriptionPlansPage> {
  final _session = RbacSession();
  bool _isLoading = true;
  List<DocumentSnapshot> _plans = [];
  int _totalPlans = 0;
  int _activePlans = 0;
  int _inactivePlans = 0;
  num _startingPrice = 0;

  bool _can(String action) {
    return _session.hasPermission(Modules.subscriptionPlans, action);
  }

  @override
  void initState() {
    super.initState();
    _fetchPlans();
  }

  Future<void> _fetchPlans() async {
    setState(() => _isLoading = true);
    try {
      final snapshot =
          await FirebaseFirestore.instance
              .collection('subscription_plans')
              .orderBy('sortOrder', descending: false)
              .get();

      int total = snapshot.docs.length;
      int active = 0;
      int inactive = 0;
      num minPrice = -1;

      for (var doc in snapshot.docs) {
        final data = doc.data();
        if (data['isActive'] == true) {
          active++;
          num price = data['price'] ?? 0;
          if (minPrice == -1 || price < minPrice) {
            minPrice = price;
          }
        } else {
          inactive++;
        }
      }

      if (mounted) {
        setState(() {
          _plans = snapshot.docs;
          _totalPlans = total;
          _activePlans = active;
          _inactivePlans = inactive;
          _startingPrice = minPrice == -1 ? 0 : minPrice;
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Error fetching subscription plans: \$e");
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<CurrencyModel?> _showCurrencyPicker(BuildContext context) async {
    String searchQuery = "";
    return showDialog<CurrencyModel>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            final filteredCurrencies =
                worldCurrencies.where((c) {
                  final query = searchQuery.toLowerCase();
                  return c.code.toLowerCase().contains(query) ||
                      c.name.toLowerCase().contains(query) ||
                      c.country.toLowerCase().contains(query);
                }).toList();

            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Container(
                width: 400,
                height: 500,
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Select Currency",
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      decoration: InputDecoration(
                        hintText: "🔍 Search currency...",
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      onChanged: (val) {
                        setState(() => searchQuery = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView.builder(
                        itemCount: filteredCurrencies.length,
                        itemBuilder: (context, index) {
                          final c = filteredCurrencies[index];
                          return ListTile(
                            leading: Text(
                              c.flag,
                              style: const TextStyle(fontSize: 24),
                            ),
                            title: Text("${c.code} — ${c.name}"),
                            trailing: Text(
                              c.symbol,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onTap: () {
                              Navigator.pop(context, c);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showPlanDialog({DocumentSnapshot? planDoc}) {
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    String name = "";
    num price = 0;
    String currency = "INR";
    String billingPeriod = "per month";
    int billingCount = 1;
    int durationDays = 30;
    int maxProducts = 0;
    List<String> features = [];
    int sortOrder = 0;
    bool isActive = true;
    bool isPopular = false;

    void updateDuration() {
      if (billingPeriod == "per month") {
        durationDays = billingCount * 30;
      } else {
        durationDays = billingCount * 365;
      }
    }

    if (planDoc != null) {
      final data = planDoc.data() as Map<String, dynamic>;
      name = data['name'] ?? "";
      price = data['price'] ?? 0;
      currency = data['currency'] ?? "INR";
      billingPeriod = data['billingPeriod'] ?? "per month";
      if (billingPeriod != "per month" && billingPeriod != "per year") {
        billingPeriod = "per month";
      }
      billingCount = data['billingCount'] ?? 1;
      durationDays = data['durationDays'] ?? 30;
      maxProducts = data['maxProducts'] ?? 0;
      if (data['features'] != null) {
        features = List<String>.from(data['features']);
      }
      sortOrder = data['sortOrder'] ?? 0;
      isActive = data['isActive'] ?? true;
      isPopular = data['isPopular'] ?? false;
    } else {
      features.add(""); // Start with one empty feature
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (dialogContext) => StatefulBuilder(
            builder: (context, setStateDialog) {
              return Dialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Container(
                  width: 500,
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: formKey,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            planDoc == null
                                ? "Create Subscription Plan"
                                : "Edit Subscription Plan",
                            style: GoogleFonts.inter(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildTextField(
                            "Plan Name *",
                            name,
                            (val) => name = val,
                            isNumber: false,
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 16.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Price *",
                                        style: GoogleFonts.inter(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: const Color(0xFF475569),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextFormField(
                                        initialValue: price.toString(),
                                        keyboardType: TextInputType.number,
                                        decoration: InputDecoration(
                                          filled: true,
                                          fillColor: const Color(0xFFF8FAFC),
                                          prefixIcon: Padding(
                                            padding: const EdgeInsets.all(14.0),
                                            child: Text(
                                              worldCurrencies
                                                  .firstWhere(
                                                    (c) => c.code == currency,
                                                    orElse:
                                                        () =>
                                                            worldCurrencies[0],
                                                  )
                                                  .symbol,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 16,
                                                vertical: 14,
                                              ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFF3B82F6),
                                              width: 1.5,
                                            ),
                                          ),
                                        ),
                                        onChanged:
                                            (val) =>
                                                price = num.tryParse(val) ?? 0,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 16.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Currency *",
                                        style: GoogleFonts.inter(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: const Color(0xFF475569),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      InkWell(
                                        onTap: () async {
                                          final selected =
                                              await _showCurrencyPicker(
                                                context,
                                              );
                                          if (selected != null) {
                                            setStateDialog(() {
                                              currency = selected.code;
                                            });
                                          }
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 14,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF8FAFC),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            border: Border.all(
                                              color: const Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                "${worldCurrencies.firstWhere((c) => c.code == currency, orElse: () => worldCurrencies[0]).flag} $currency",
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                ),
                                              ),
                                              const Icon(
                                                Icons.arrow_drop_down,
                                                color: Colors.grey,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 16.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Billing Period *",
                                        style: GoogleFonts.inter(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: const Color(0xFF475569),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      DropdownButtonFormField<String>(
                                        value: billingPeriod,
                                        decoration: InputDecoration(
                                          filled: true,
                                          fillColor: const Color(0xFFF8FAFC),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 16,
                                                vertical: 12,
                                              ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFF3B82F6),
                                              width: 1.5,
                                            ),
                                          ),
                                        ),
                                        items: const [
                                          DropdownMenuItem(
                                            value: "per month",
                                            child: Text("Per month"),
                                          ),
                                          DropdownMenuItem(
                                            value: "per year",
                                            child: Text("Per year"),
                                          ),
                                        ],
                                        onChanged: (val) {
                                          if (val != null) {
                                            setStateDialog(() {
                                              billingPeriod = val;
                                              updateDuration();
                                            });
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 16.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        billingPeriod == "per month"
                                            ? "Month Count *"
                                            : "Year Count *",
                                        style: GoogleFonts.inter(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: const Color(0xFF475569),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      DropdownButtonFormField<int>(
                                        value: billingCount,
                                        decoration: InputDecoration(
                                          filled: true,
                                          fillColor: const Color(0xFFF8FAFC),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 16,
                                                vertical: 12,
                                              ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFF3B82F6),
                                              width: 1.5,
                                            ),
                                          ),
                                        ),
                                        items: List.generate(12, (index) {
                                          final val = index + 1;
                                          final label =
                                              billingPeriod == "per month"
                                                  ? (val == 1
                                                      ? "1 month"
                                                      : "$val months")
                                                  : (val == 1
                                                      ? "1 year"
                                                      : "$val years");
                                          return DropdownMenuItem(
                                            value: val,
                                            child: Text(label),
                                          );
                                        }),
                                        onChanged: (val) {
                                          if (val != null) {
                                            setStateDialog(() {
                                              billingCount = val;
                                              updateDuration();
                                            });
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Duration",
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  "$durationDays days",
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: _buildTextField(
                                  "Maximum Products *",
                                  maxProducts.toString(),
                                  (val) => maxProducts = int.tryParse(val) ?? 0,
                                  isNumber: true,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildTextField(
                                  "Sort Order *",
                                  sortOrder.toString(),
                                  (val) => sortOrder = int.tryParse(val) ?? 0,
                                  isNumber: true,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "Features",
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: const Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...features.asMap().entries.map((entry) {
                            int idx = entry.key;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      initialValue: features[idx],
                                      decoration: InputDecoration(
                                        hintText: "Enter feature",
                                        filled: true,
                                        fillColor: const Color(0xFFF8FAFC),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 14,
                                            ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          borderSide: const BorderSide(
                                            color: Color(0xFFE2E8F0),
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          borderSide: const BorderSide(
                                            color: Color(0xFF3B82F6),
                                            width: 1.5,
                                          ),
                                        ),
                                      ),
                                      onChanged: (val) => features[idx] = val,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.close,
                                      color: Colors.red,
                                    ),
                                    onPressed: () {
                                      setStateDialog(() {
                                        features.removeAt(idx);
                                      });
                                    },
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          TextButton.icon(
                            onPressed: () {
                              setStateDialog(() {
                                features.add("");
                              });
                            },
                            icon: const Icon(Icons.add),
                            label: const Text("Add Feature"),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Checkbox(
                                value: isActive,
                                onChanged: (val) {
                                  setStateDialog(() {
                                    isActive = val ?? true;
                                  });
                                },
                              ),
                              Text(
                                "Active",
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(width: 24),
                              Checkbox(
                                value: isPopular,
                                onChanged: (val) {
                                  setStateDialog(() {
                                    isPopular = val ?? false;
                                  });
                                },
                              ),
                              Text(
                                "⭐ Mark as Most Popular",
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton(
                                onPressed:
                                    isSaving
                                        ? null
                                        : () => Navigator.pop(dialogContext),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 14,
                                  ),
                                  side: const BorderSide(
                                    color: Color(0xFFE2E8F0),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: Text(
                                  "Cancel",
                                  style: GoogleFonts.inter(
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              ElevatedButton(
                                onPressed:
                                    isSaving
                                        ? null
                                        : () async {
                                          if (formKey.currentState!
                                              .validate()) {
                                            formKey.currentState!.save();
                                            if (price < 0) {
                                              _showError(
                                                dialogContext,
                                                "Price must be >= 0",
                                              );
                                              return;
                                            }
                                            if (durationDays <= 0) {
                                              _showError(
                                                dialogContext,
                                                "Duration must be > 0",
                                              );
                                              return;
                                            }
                                            if (maxProducts < 0) {
                                              _showError(
                                                dialogContext,
                                                "Maximum products must be >= 0",
                                              );
                                              return;
                                            }

                                            List<String> validFeatures =
                                                features
                                                    .map((e) => e.trim())
                                                    .where((e) => e.isNotEmpty)
                                                    .toList();

                                            setStateDialog(
                                              () => isSaving = true,
                                            );
                                            try {
                                              Map<String, dynamic> planData = {
                                                'name': name,
                                                'price': price,
                                                'currency': currency,
                                                'billingPeriod': billingPeriod,
                                                'billingCount': billingCount,
                                                'durationDays': durationDays,
                                                'maxProducts': maxProducts,
                                                'features': validFeatures,
                                                'isActive': isActive,
                                                'isPopular': isPopular,
                                                'sortOrder': sortOrder,
                                                'updatedAt':
                                                    FieldValue.serverTimestamp(),
                                              };

                                              final firestore =
                                                  FirebaseFirestore.instance;

                                              if (isPopular) {
                                                final batch = firestore.batch();
                                                final querySnapshot =
                                                    await firestore
                                                        .collection(
                                                          'subscription_plans',
                                                        )
                                                        .where(
                                                          'isPopular',
                                                          isEqualTo: true,
                                                        )
                                                        .get();
                                                for (var doc
                                                    in querySnapshot.docs) {
                                                  if (planDoc != null &&
                                                      doc.id == planDoc.id)
                                                    continue;
                                                  batch.update(doc.reference, {
                                                    'isPopular': false,
                                                  });
                                                }
                                                await batch.commit();
                                              }

                                              if (planDoc == null) {
                                                planData['createdAt'] =
                                                    FieldValue.serverTimestamp();
                                                await firestore
                                                    .collection(
                                                      'subscription_plans',
                                                    )
                                                    .add(planData);
                                              } else {
                                                await firestore
                                                    .collection(
                                                      'subscription_plans',
                                                    )
                                                    .doc(planDoc.id)
                                                    .update(planData);
                                              }
                                              Navigator.pop(dialogContext);
                                              _fetchPlans();
                                            } catch (e) {
                                              _showError(
                                                dialogContext,
                                                "Error saving plan: \$e",
                                              );
                                              setStateDialog(
                                                () => isSaving = false,
                                              );
                                            }
                                          }
                                        },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF3B82F6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 14,
                                  ),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child:
                                    isSaving
                                        ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                        : Text(
                                          planDoc == null
                                              ? "Create Plan"
                                              : "Save Changes",
                                          style: GoogleFonts.inter(
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
    );
  }

  void _showError(BuildContext context, String msg) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  Widget _buildTextField(
    String label,
    String initialValue,
    Function(String) onSaved, {
    required bool isNumber,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: const Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            initialValue: initialValue,
            keyboardType: isNumber ? TextInputType.number : TextInputType.text,
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: Color(0xFF3B82F6),
                  width: 1.5,
                ),
              ),
            ),
            validator: (val) {
              if (val == null || val.trim().isEmpty) return "Required";
              return null;
            },
            onSaved: (val) => onSaved(val!.trim()),
          ),
        ],
      ),
    );
  }

  void _confirmDeactivate(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text("Deactivate Subscription Plan?"),
            content: Text(
              "Are you sure you want to deactivate \"\${data['name']}\"?\nThis plan may already be associated with sellers.",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  setState(() => _isLoading = true);
                  await FirebaseFirestore.instance
                      .collection('subscription_plans')
                      .doc(doc.id)
                      .update({'isActive': false});
                  _fetchPlans();
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text(
                  "Deactivate",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
    );
  }

  void _confirmActivate(DocumentSnapshot doc) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text("Activate Subscription Plan?"),
            content: const Text("Are you sure you want to activate this plan?"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  setState(() => _isLoading = true);
                  await FirebaseFirestore.instance
                      .collection('subscription_plans')
                      .doc(doc.id)
                      .update({'isActive': true});
                  _fetchPlans();
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                child: const Text(
                  "Activate",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FE),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Subscription Plans",
                        style: GoogleFonts.inter(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Manage subscription plans available to your store sellers.",
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                  if (_can(Perms.create))
                    ElevatedButton.icon(
                      onPressed: () => _showPlanDialog(),
                      icon: const Icon(
                        Icons.add,
                        size: 20,
                        color: Colors.white,
                      ),
                      label: Text(
                        "Add New Plan",
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF3B82F6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 32),

              // Summary Cards
              Row(
                children: [
                  _buildSummaryCard(
                    "Total Plans",
                    _totalPlans.toString(),
                    Icons.layers_rounded,
                    Colors.blue,
                  ),
                  const SizedBox(width: 16),
                  _buildSummaryCard(
                    "Active Plans",
                    _activePlans.toString(),
                    Icons.check_circle_outline_rounded,
                    Colors.green,
                  ),
                  const SizedBox(width: 16),
                  _buildSummaryCard(
                    "Inactive Plans",
                    _inactivePlans.toString(),
                    Icons.cancel_outlined,
                    Colors.red,
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Search and Filter Bar
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search, color: Colors.grey),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: "Search plans by name...",
                          hintStyle: GoogleFonts.inter(
                            color: Colors.grey,
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.withOpacity(0.2)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Text(
                            "All Status",
                            style: GoogleFonts.inter(
                              color: Colors.black87,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.keyboard_arrow_down,
                            size: 16,
                            color: Colors.grey,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.withOpacity(0.2)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Text(
                            "All Plans",
                            style: GoogleFonts.inter(
                              color: Colors.black87,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.keyboard_arrow_down,
                            size: 16,
                            color: Colors.grey,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Table
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.05),
                        spreadRadius: 2,
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child:
                      _isLoading
                          ? const Center(child: CircularProgressIndicator())
                          : _plans.isEmpty
                          ? const Center(
                            child: Text("No subscription plans found."),
                          )
                          : LayoutBuilder(
                            builder: (context, constraints) {
                              return SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minWidth: constraints.maxWidth,
                                  ),
                                  child: SingleChildScrollView(
                                    child: DataTable(
                                      dataRowMinHeight: 60,
                                      dataRowMaxHeight: double.infinity,
                                      headingTextStyle: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey,
                                      ),
                                      dataTextStyle: GoogleFonts.inter(
                                        fontSize: 14,
                                        color: Colors.black87,
                                      ),
                                      columns: const [
                                        DataColumn(label: Text('PLAN DETAILS')),
                                        DataColumn(label: Text('FEATURES')),
                                        DataColumn(label: Text('PRICE')),
                                        DataColumn(label: Text('DURATION')),
                                        DataColumn(label: Text('POPULAR')),
                                        DataColumn(label: Text('STATUS')),
                                        DataColumn(label: Text('ACTIONS')),
                                      ],
                                      rows:
                                          _plans.map((doc) {
                                            final data =
                                                doc.data()
                                                    as Map<String, dynamic>;
                                            final name =
                                                data['name'] ?? 'Unknown';
                                            final price = data['price'] ?? 0;
                                            final currency =
                                                data['currency'] ?? 'INR';
                                            final billing =
                                                data['billingPeriod'] ??
                                                'per month';
                                            final billingCount =
                                                data['billingCount'] ?? 1;
                                            final duration =
                                                data['durationDays'] ?? 0;
                                            final maxProd =
                                                data['maxProducts'] ?? 0;
                                            final isPopular =
                                                data['isPopular'] ?? false;
                                            final features =
                                                data['features'] != null
                                                    ? List<String>.from(
                                                      data['features'],
                                                    )
                                                    : <String>[];
                                            final isActive =
                                                data['isActive'] ?? false;
                                            final sortOrder =
                                                data['sortOrder'] ?? 0;

                                            return DataRow(
                                              cells: [
                                                DataCell(
                                                  Row(
                                                    children: [
                                                      Container(
                                                        padding:
                                                            const EdgeInsets.all(
                                                              12,
                                                            ),
                                                        decoration: BoxDecoration(
                                                          color: const Color(
                                                            0xFFF3E8FF,
                                                          ),
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                12,
                                                              ),
                                                        ),
                                                        child: const Icon(
                                                          Icons
                                                              .workspace_premium,
                                                          color: Color(
                                                            0xFF9333EA,
                                                          ),
                                                          size: 24,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 16),
                                                      Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .center,
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Row(
                                                            children: [
                                                              Text(
                                                                name,
                                                                style: GoogleFonts.inter(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  fontSize: 16,
                                                                  color: const Color(
                                                                    0xFF1E293B,
                                                                  ),
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                width: 8,
                                                              ),
                                                              if (sortOrder ==
                                                                  1) // Example condition for "Popular"
                                                                Container(
                                                                  padding:
                                                                      const EdgeInsets.symmetric(
                                                                        horizontal:
                                                                            8,
                                                                        vertical:
                                                                            4,
                                                                      ),
                                                                  decoration: BoxDecoration(
                                                                    color: const Color(
                                                                      0xFFF3E8FF,
                                                                    ),
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                          12,
                                                                        ),
                                                                  ),
                                                                  child: Text(
                                                                    "Popular",
                                                                    style: GoogleFonts.inter(
                                                                      color: const Color(
                                                                        0xFF9333EA,
                                                                      ),
                                                                      fontSize:
                                                                          10,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w600,
                                                                    ),
                                                                  ),
                                                                ),
                                                            ],
                                                          ),
                                                          const SizedBox(
                                                            height: 4,
                                                          ),
                                                          Text(
                                                            "Higher reach. More growth.",
                                                            style: GoogleFonts.inter(
                                                              color:
                                                                  const Color(
                                                                    0xFF64748B,
                                                                  ),
                                                              fontSize: 12,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            height: 8,
                                                          ),
                                                          Container(
                                                            padding:
                                                                const EdgeInsets.symmetric(
                                                                  horizontal: 8,
                                                                  vertical: 4,
                                                                ),
                                                            decoration: BoxDecoration(
                                                              color:
                                                                  const Color(
                                                                    0xFFF1F5F9,
                                                                  ),
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    12,
                                                                  ),
                                                            ),
                                                            child: Text(
                                                              "Sort Order: $sortOrder",
                                                              style: GoogleFonts.inter(
                                                                color:
                                                                    const Color(
                                                                      0xFF475569,
                                                                    ),
                                                                fontSize: 10,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                DataCell(
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          vertical: 12.0,
                                                        ),
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        ...features
                                                            .take(3)
                                                            .map(
                                                              (f) => Padding(
                                                                padding:
                                                                    const EdgeInsets.only(
                                                                      bottom:
                                                                          6.0,
                                                                    ),
                                                                child: Row(
                                                                  mainAxisSize:
                                                                      MainAxisSize
                                                                          .min,
                                                                  children: [
                                                                    const Icon(
                                                                      Icons
                                                                          .check,
                                                                      color: Color(
                                                                        0xFF22C55E,
                                                                      ),
                                                                      size: 16,
                                                                    ),
                                                                    const SizedBox(
                                                                      width: 8,
                                                                    ),
                                                                    Text(
                                                                      f,
                                                                      style: GoogleFonts.inter(
                                                                        color: const Color(
                                                                          0xFF334155,
                                                                        ),
                                                                        fontSize:
                                                                            13,
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                            )
                                                            .toList(),
                                                        if (features.length > 3)
                                                          Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              Text(
                                                                "View all features",
                                                                style: GoogleFonts.inter(
                                                                  color: const Color(
                                                                    0xFF3B82F6,
                                                                  ),
                                                                  fontSize: 12,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                width: 4,
                                                              ),
                                                              const Icon(
                                                                Icons
                                                                    .keyboard_arrow_down,
                                                                color: Color(
                                                                  0xFF3B82F6,
                                                                ),
                                                                size: 16,
                                                              ),
                                                            ],
                                                          ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                                DataCell(
                                                  Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        "${worldCurrencies.firstWhere((c) => c.code == currency, orElse: () => worldCurrencies[0]).symbol} $price",
                                                        style:
                                                            GoogleFonts.inter(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              fontSize: 18,
                                                              color:
                                                                  const Color(
                                                                    0xFF1E293B,
                                                                  ),
                                                            ),
                                                      ),
                                                      Text(
                                                        billingCount > 1
                                                            ? (billing ==
                                                                    'per month'
                                                                ? 'per $billingCount months'
                                                                : 'per $billingCount years')
                                                            : billing,
                                                        style:
                                                            GoogleFonts.inter(
                                                              color:
                                                                  const Color(
                                                                    0xFF64748B,
                                                                  ),
                                                              fontSize: 13,
                                                            ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                DataCell(
                                                  Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Container(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 10,
                                                              vertical: 6,
                                                            ),
                                                        decoration: BoxDecoration(
                                                          color: const Color(
                                                            0xFFEFF6FF,
                                                          ),
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                8,
                                                              ),
                                                        ),
                                                        child: Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            const Icon(
                                                              Icons
                                                                  .calendar_today,
                                                              color: Color(
                                                                0xFF3B82F6,
                                                              ),
                                                              size: 16,
                                                            ),
                                                            const SizedBox(
                                                              width: 6,
                                                            ),
                                                            Text(
                                                              duration
                                                                  .toString(),
                                                              style: GoogleFonts.inter(
                                                                color:
                                                                    const Color(
                                                                      0xFF3B82F6,
                                                                    ),
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                fontSize: 14,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Text(
                                                        "days",
                                                        style:
                                                            GoogleFonts.inter(
                                                              color:
                                                                  const Color(
                                                                    0xFF64748B,
                                                                  ),
                                                              fontSize: 12,
                                                            ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                DataCell(
                                                  isPopular
                                                      ? Container(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 8,
                                                              vertical: 4,
                                                            ),
                                                        decoration: BoxDecoration(
                                                          color: Colors.amber
                                                              .withValues(
                                                                alpha: 0.1,
                                                              ),
                                                          border: Border.all(
                                                            color:
                                                                Colors
                                                                    .amber
                                                                    .shade300,
                                                          ),
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                4,
                                                              ),
                                                        ),
                                                        child: Text(
                                                          "⭐ Most Popular",
                                                          style:
                                                              GoogleFonts.inter(
                                                                color:
                                                                    Colors
                                                                        .amber
                                                                        .shade900,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                fontSize: 12,
                                                              ),
                                                        ),
                                                      )
                                                      : Text(
                                                        "—",
                                                        style:
                                                            GoogleFonts.inter(
                                                              color:
                                                                  Colors.grey,
                                                            ),
                                                      ),
                                                ),
                                                DataCell(
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 12,
                                                          vertical: 6,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          isActive
                                                              ? const Color(
                                                                0xFFDCFCE7,
                                                              )
                                                              : const Color(
                                                                0xFFFEE2E2,
                                                              ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            20,
                                                          ),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Container(
                                                          width: 6,
                                                          height: 6,
                                                          decoration: BoxDecoration(
                                                            color:
                                                                isActive
                                                                    ? const Color(
                                                                      0xFF22C55E,
                                                                    )
                                                                    : const Color(
                                                                      0xFFEF4444,
                                                                    ),
                                                            shape:
                                                                BoxShape.circle,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          width: 6,
                                                        ),
                                                        Text(
                                                          isActive
                                                              ? "Active"
                                                              : "Inactive",
                                                          style: GoogleFonts.inter(
                                                            color:
                                                                isActive
                                                                    ? const Color(
                                                                      0xFF166534,
                                                                    )
                                                                    : const Color(
                                                                      0xFF991B1B,
                                                                    ),
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            fontSize: 12,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                                DataCell(
                                                  Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      if (_can(Perms.edit))
                                                        InkWell(
                                                          onTap:
                                                              () =>
                                                                  _showPlanDialog(
                                                                    planDoc:
                                                                        doc,
                                                                  ),
                                                          child: Container(
                                                            padding:
                                                                const EdgeInsets.all(
                                                                  8,
                                                                ),
                                                            decoration: BoxDecoration(
                                                              border: Border.all(
                                                                color: Colors
                                                                    .blue
                                                                    .withOpacity(
                                                                      0.2,
                                                                    ),
                                                              ),
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    8,
                                                                  ),
                                                            ),
                                                            child: const Icon(
                                                              Icons
                                                                  .edit_outlined,
                                                              color:
                                                                  Colors.blue,
                                                              size: 18,
                                                            ),
                                                          ),
                                                        ),
                                                      if (_can(
                                                        Perms.delete,
                                                      )) ...[
                                                        const SizedBox(
                                                          width: 8,
                                                        ),
                                                        InkWell(
                                                          onTap:
                                                              () =>
                                                                  isActive
                                                                      ? _confirmDeactivate(
                                                                        doc,
                                                                      )
                                                                      : _confirmActivate(
                                                                        doc,
                                                                      ),
                                                          child: Container(
                                                            padding:
                                                                const EdgeInsets.all(
                                                                  8,
                                                                ),
                                                            decoration: BoxDecoration(
                                                              border: Border.all(
                                                                color: Colors
                                                                    .red
                                                                    .withOpacity(
                                                                      0.2,
                                                                    ),
                                                              ),
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    8,
                                                                  ),
                                                            ),
                                                            child: Icon(
                                                              isActive
                                                                  ? Icons
                                                                      .delete_outline
                                                                  : Icons
                                                                      .check_circle_outline,
                                                              color:
                                                                  isActive
                                                                      ? Colors
                                                                          .red
                                                                      : Colors
                                                                          .green,
                                                              size: 18,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            );
                                          }).toList(),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.05),
              spreadRadius: 2,
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      color: const Color(0xFF64748B),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: GoogleFonts.inter(
                      color: const Color(0xFF1E293B),
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
