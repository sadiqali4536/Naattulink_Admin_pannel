import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'product_form_utils.dart';

class ProductCategorySection extends StatelessWidget {
  final String category;
  final String subcategory;
  final String productType;
  final List<String> categories;
  
  final Function(String) onCategoryChanged;
  final Function(String) onSubcategoryChanged;
  final Function(String) onProductTypeChanged;

  const ProductCategorySection({
    super.key,
    required this.category,
    required this.subcategory,
    required this.productType,
    required this.categories,
    required this.onCategoryChanged,
    required this.onSubcategoryChanged,
    required this.onProductTypeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        Row(
          children: [
            Expanded(
              child: ProductFormUtils.buildDropdownField(
                label: "Category *",
                value: category.isNotEmpty && categories.contains(category)
                    ? category
                    : (categories.isNotEmpty ? categories.first : ""),
                items: categories.isNotEmpty
                    ? categories
                    : [category.isNotEmpty ? category : ""],
                onChanged: (v) {
                  if (v != null) onCategoryChanged(v);
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ProductFormUtils.buildFormField(
                label: "Subcategory",
                hint: "e.g. Shirts",
                initialValue: subcategory,
                onSaved: (v) => onSubcategoryChanged(v ?? ''),
                onChanged: onSubcategoryChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        ProductFormUtils.buildFormField(
          label: "Product Type",
          hint: "e.g. Cotton T-Shirt",
          initialValue: productType,
          onSaved: (v) => onProductTypeChanged(v ?? ''),
          onChanged: onProductTypeChanged,
        ),
      ],
    );
  }
}
