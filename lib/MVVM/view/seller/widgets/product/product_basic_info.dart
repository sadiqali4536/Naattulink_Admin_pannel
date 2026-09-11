import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'product_form_utils.dart';

class ProductBasicInfo extends StatelessWidget {
  final String productName;
  final String brand;
  final String description;
  final String sku;
  final String unit;
  final double price;
  final double discountPrice;
  final int stockQuantity;
  final String status;
  
  final Function(String) onNameChanged;
  final Function(String) onBrandChanged;
  final Function(String) onDescriptionChanged;
  final Function(String) onSkuChanged;
  final Function(String) onUnitChanged;
  final Function(double) onPriceChanged;
  final Function(double) onDiscountPriceChanged;
  final Function(int) onStockQuantityChanged;
  final Function(String) onStatusChanged;

  const ProductBasicInfo({
    super.key,
    required this.productName,
    required this.brand,
    required this.description,
    required this.sku,
    required this.unit,
    required this.price,
    required this.discountPrice,
    required this.stockQuantity,
    required this.status,
    required this.onNameChanged,
    required this.onBrandChanged,
    required this.onDescriptionChanged,
    required this.onSkuChanged,
    required this.onUnitChanged,
    required this.onPriceChanged,
    required this.onDiscountPriceChanged,
    required this.onStockQuantityChanged,
    required this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title removed from here since we will combine it at the parent level or keep it
        Text(
          "Product Details",
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: ProductFormUtils.buildFormField(
                label: "Product Name *",
                hint: "Enter product name",
                initialValue: productName,
                validator: (v) => (v == null || v.isEmpty) ? "Required" : null,
                onSaved: (v) => onNameChanged(v ?? ''),
                onChanged: onNameChanged,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ProductFormUtils.buildFormField(
                label: "Brand",
                hint: "Enter brand name",
                initialValue: brand,
                onSaved: (v) => onBrandChanged(v ?? ''),
                onChanged: onBrandChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        ProductFormUtils.buildFormField(
          label: "Description",
          hint: "Enter product description",
          initialValue: description,
          maxLines: 3,
          onSaved: (v) => onDescriptionChanged(v ?? ''),
          onChanged: onDescriptionChanged,
        ),
        const SizedBox(height: 20),
        Text(
          "Pricing & Inventory",
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: ProductFormUtils.buildFormField(
                label: "MRP (₹) *",
                hint: "0.00",
                initialValue: price > 0 ? price.toString() : "",
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v == null || v.isEmpty) return "Required";
                  if (double.tryParse(v) == null) return "Invalid number";
                  return null;
                },
                onSaved: (v) => onPriceChanged(double.tryParse(v ?? '') ?? 0.0),
                onChanged: (v) => onPriceChanged(double.tryParse(v) ?? 0.0),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ProductFormUtils.buildFormField(
                label: "Selling Price (₹)",
                hint: "0.00",
                initialValue: discountPrice > 0 ? discountPrice.toString() : "",
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v != null && v.isNotEmpty && double.tryParse(v) == null) {
                    return "Invalid number";
                  }
                  return null;
                },
                onSaved: (v) => onDiscountPriceChanged(double.tryParse(v ?? '') ?? 0.0),
                onChanged: (v) => onDiscountPriceChanged(double.tryParse(v) ?? 0.0),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: ProductFormUtils.buildFormField(
                label: "Total Stock Quantity *",
                hint: "0",
                initialValue: stockQuantity > 0 ? stockQuantity.toString() : "",
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.isEmpty) return "Required";
                  if (int.tryParse(v) == null) return "Invalid integer";
                  return null;
                },
                onSaved: (v) => onStockQuantityChanged(int.tryParse(v ?? '') ?? 0),
                onChanged: (v) => onStockQuantityChanged(int.tryParse(v) ?? 0),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ProductFormUtils.buildFormField(
                label: "SKU / Barcode",
                hint: "Stock Keeping Unit",
                initialValue: sku,
                onSaved: (v) => onSkuChanged(v ?? ''),
                onChanged: onSkuChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: ProductFormUtils.buildDropdownField(
                label: "Unit *",
                value: unit,
                items: const ["Piece", "Kg", "Pack", "Box", "Litre"],
                onChanged: (v) => onUnitChanged(v ?? "Piece"),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ProductFormUtils.buildDropdownField(
                label: "Status *",
                value: status,
                items: const ["Active", "Inactive"],
                onChanged: (v) => onStatusChanged(v ?? "Active"),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
