import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'product_variant_card.dart';

class ProductVariantBuilder extends StatefulWidget {
  final int totalStockQuantity;
  final bool initialHasVariants;
  final List<String> initialAttributes;
  final List<dynamic> initialVariants;
  final Function(bool hasVariants, List<String> attributes, List<dynamic> variants)
      onChanged;

  const ProductVariantBuilder({
    super.key,
    required this.totalStockQuantity,
    required this.initialHasVariants,
    required this.initialAttributes,
    required this.initialVariants,
    required this.onChanged,
  });

  @override
  State<ProductVariantBuilder> createState() => _ProductVariantBuilderState();
}

class _ProductVariantBuilderState extends State<ProductVariantBuilder> {
  late bool _hasVariants;
  late List<String> _attributes;
  late List<Map<String, dynamic>> _variants;
  final TextEditingController _attrController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _hasVariants = widget.initialHasVariants;
    _attributes = List<String>.from(widget.initialAttributes);
    _variants = widget.initialVariants.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  @override
  void dispose() {
    _attrController.dispose();
    super.dispose();
  }

  void _notifyChanges() {
    widget.onChanged(_hasVariants, _attributes, _variants);
  }

  void _addAttribute() {
    final attr = _attrController.text.trim();
    if (attr.isNotEmpty && !_attributes.contains(attr)) {
      setState(() {
        _attributes.add(attr);
        _attrController.clear();
      });
      _notifyChanges();
    }
  }

  void _removeAttribute(int index) {
    setState(() {
      final removed = _attributes.removeAt(index);
      for (var variant in _variants) {
        if (variant['attributes'] != null) {
          (variant['attributes'] as Map).remove(removed);
        }
      }
    });
    _notifyChanges();
  }

  void _addVariant() {
    setState(() {
      _variants.add({
        'attributes': {},
        'sku': '',
        'price': 0.0,
        'discountPrice': 0.0,
        'stockQuantity': 0,
        'isAvailable': true,
        'images': [],
      });
    });
    _notifyChanges();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            "Product has variants",
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1E293B),
            ),
          ),
          subtitle: Text(
            "Enable this if your product comes in multiple options like size or color.",
            style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF64748B)),
          ),
          value: _hasVariants,
          onChanged: (val) {
            setState(() {
              _hasVariants = val;
            });
            _notifyChanges();
          },
          activeColor: const Color(0xFF3B82F6),
        ),
        if (_hasVariants) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Variant Attributes",
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _attrController,
                        decoration: InputDecoration(
                          hintText: "e.g. Size, Color, Material",
                          hintStyle: GoogleFonts.inter(fontSize: 13),
                          isDense: true,
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                        ),
                        onSubmitted: (_) => _addAttribute(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _addAttribute,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE2E8F0),
                        foregroundColor: const Color(0xFF1E293B),
                        elevation: 0,
                      ),
                      child: const Text("Add"),
                    ),
                  ],
                ),
                if (_attributes.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(_attributes.length, (index) {
                      return Chip(
                        label: Text(_attributes[index]),
                        onDeleted: () => _removeAttribute(index),
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                      );
                    }),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Variants (${_variants.length})",
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF475569),
                ),
              ),
              TextButton.icon(
                onPressed: _addVariant,
                icon: const Icon(Icons.add_circle_outline, size: 18),
                label: const Text("Add Variant"),
              )
            ],
          ),
          
          Builder(
            builder: (context) {
              int allocatedStock = _variants.fold(0, (sum, v) {
                int stock = 0;
                if (v['stockQuantity'] != null) {
                  stock = (v['stockQuantity'] is int) 
                      ? v['stockQuantity'] 
                      : int.tryParse(v['stockQuantity'].toString()) ?? 0;
                }
                return sum + stock;
              });
              int remaining = widget.totalStockQuantity - allocatedStock;
              
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: remaining < 0 ? const Color(0xFFFEF2F2) : const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: remaining < 0 ? const Color(0xFFFECACA) : const Color(0xFFBBF7D0),
                        ),
                      ),
                      child: Text(
                        "Available Stock to Allocate: $remaining",
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: remaining < 0 ? const Color(0xFFEF4444) : const Color(0xFF16A34A),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
          ),

          if (_variants.isEmpty)
            Text(
              "Add a variant to configure options and pricing.",
              style: GoogleFonts.inter(color: const Color(0xFF64748B)),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _variants.length,
              separatorBuilder: (_, __) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                return ProductVariantCard(
                  variant: _variants[index],
                  attributes: _attributes,
                  onChanged: (updated) {
                    setState(() {
                      _variants[index] = updated;
                    });
                    _notifyChanges();
                  },
                  onRemove: () {
                    setState(() {
                      _variants.removeAt(index);
                    });
                    _notifyChanges();
                  },
                );
              },
            ),
        ],
      ],
    );
  }
}
