import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'product_form_utils.dart';

class ProductShippingSection extends StatelessWidget {
  final String deliveryType; // "Free Shipping" or "Paid Delivery"
  final double deliveryCharge;
  final String paymentOption; // "Cash on Delivery" or "Online Payment"
  final String returnStatus; // "Return available" or "Return not available"

  final Function(String) onDeliveryTypeChanged;
  final Function(double) onDeliveryChargeChanged;
  final Function(String) onPaymentOptionChanged;
  final Function(String) onReturnStatusChanged;

  const ProductShippingSection({
    super.key,
    required this.deliveryType,
    required this.deliveryCharge,
    required this.paymentOption,
    required this.returnStatus,
    required this.onDeliveryTypeChanged,
    required this.onDeliveryChargeChanged,
    required this.onPaymentOptionChanged,
    required this.onReturnStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ProductFormUtils.buildDropdownField(
                label: "Delivery Charge",
                value: deliveryType,
                items: const ["Free Shipping", "Paid Delivery"],
                onChanged: (v) {
                  if (v != null) {
                    onDeliveryTypeChanged(v);
                    if (v == "Free Shipping") {
                      onDeliveryChargeChanged(0.0);
                    }
                  }
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: deliveryType == "Paid Delivery"
                  ? ProductFormUtils.buildFormField(
                      label: "Amount (₹)",
                      hint: "0.00",
                      initialValue: deliveryCharge > 0 ? deliveryCharge.toString() : "",
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onSaved: (v) => onDeliveryChargeChanged(double.tryParse(v ?? '') ?? 0.0),
                      onChanged: (v) => onDeliveryChargeChanged(double.tryParse(v) ?? 0.0),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ProductFormUtils.buildDropdownField(
                label: "Payment Option",
                value: paymentOption,
                items: const ["Cash on Delivery", "Online Payment"],
                onChanged: (v) {
                  if (v != null) onPaymentOptionChanged(v);
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ProductFormUtils.buildDropdownField(
                label: "Return Policy",
                value: returnStatus,
                items: const ["Return available", "Return not available"],
                onChanged: (v) {
                  if (v != null) onReturnStatusChanged(v);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

