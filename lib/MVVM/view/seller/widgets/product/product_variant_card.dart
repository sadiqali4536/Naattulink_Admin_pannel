import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ProductVariantCard extends StatelessWidget {
  final Map<String, dynamic> variant;
  final List<String> attributes;
  final Function(Map<String, dynamic>) onChanged;
  final VoidCallback onRemove;

  const ProductVariantCard({
    super.key,
    required this.variant,
    required this.attributes,
    required this.onChanged,
    required this.onRemove,
  });

  void _updateVariant(String key, dynamic value) {
    final updated = Map<String, dynamic>.from(variant);
    updated[key] = value;
    onChanged(updated);
  }

  void _updateAttribute(String attr, String value) {
    final updated = Map<String, dynamic>.from(variant);
    if (updated['attributes'] == null) {
      updated['attributes'] = <String, dynamic>{};
    }
    updated['attributes'][attr] = value;
    onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> variantAttributes =
        variant['attributes'] != null ? Map<String, dynamic>.from(variant['attributes']) : {};

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Variant Details",
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E293B),
                ),
              ),
              IconButton(
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                tooltip: "Remove Variant",
                visualDensity: VisualDensity.compact,
              )
            ],
          ),
          const Divider(),
          if (attributes.isNotEmpty) ...[
            Text(
              "Options",
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: attributes.map((attr) {
                return SizedBox(
                  width: 150,
                  child: TextFormField(
                    initialValue: variantAttributes[attr]?.toString() ?? '',
                    onChanged: (val) => _updateAttribute(attr, val),
                    decoration: InputDecoration(
                      labelText: attr,
                      labelStyle: GoogleFonts.inter(fontSize: 12),
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              SizedBox(
                width: 150,
                child: TextFormField(
                  initialValue: variant['sku']?.toString() ?? '',
                  onChanged: (val) => _updateVariant('sku', val),
                  decoration: InputDecoration(
                    labelText: "SKU",
                    labelStyle: GoogleFonts.inter(fontSize: 12),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 120,
                child: TextFormField(
                  initialValue: variant['price']?.toString() ?? '',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (val) => _updateVariant('price', double.tryParse(val) ?? 0.0),
                  decoration: InputDecoration(
                    labelText: "Price (₹)",
                    labelStyle: GoogleFonts.inter(fontSize: 12),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 120,
                child: TextFormField(
                  initialValue: variant['discountPrice']?.toString() ?? '',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (val) => _updateVariant('discountPrice', double.tryParse(val) ?? 0.0),
                  decoration: InputDecoration(
                    labelText: "Discount (₹)",
                    labelStyle: GoogleFonts.inter(fontSize: 12),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 100,
                child: TextFormField(
                  initialValue: variant['stockQuantity']?.toString() ?? '',
                  keyboardType: TextInputType.number,
                  onChanged: (val) => _updateVariant('stockQuantity', int.tryParse(val) ?? 0),
                  decoration: InputDecoration(
                    labelText: "Stock",
                    labelStyle: GoogleFonts.inter(fontSize: 12),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
