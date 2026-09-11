import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ProductSpecificationBuilder extends StatefulWidget {
  final Map<String, dynamic> initialSpecifications;
  final Function(Map<String, dynamic>) onChanged;

  const ProductSpecificationBuilder({
    super.key,
    required this.initialSpecifications,
    required this.onChanged,
  });

  @override
  State<ProductSpecificationBuilder> createState() =>
      _ProductSpecificationBuilderState();
}

class _ProductSpecificationBuilderState
    extends State<ProductSpecificationBuilder> {
  late List<MapEntry<TextEditingController, TextEditingController>> _specs;

  @override
  void initState() {
    super.initState();
    _specs = [];
    widget.initialSpecifications.forEach((key, value) {
      _specs.add(MapEntry(
        TextEditingController(text: key),
        TextEditingController(text: value.toString()),
      ));
    });
  }

  @override
  void dispose() {
    for (var entry in _specs) {
      entry.key.dispose();
      entry.value.dispose();
    }
    super.dispose();
  }

  void _addSpec() {
    setState(() {
      _specs.add(MapEntry(
        TextEditingController(),
        TextEditingController(),
      ));
    });
    _notifyChanges();
  }

  void _removeSpec(int index) {
    setState(() {
      final removed = _specs.removeAt(index);
      removed.key.dispose();
      removed.value.dispose();
    });
    _notifyChanges();
  }

  void _notifyChanges() {
    final Map<String, dynamic> specsMap = {};
    for (var entry in _specs) {
      final key = entry.key.text.trim();
      final value = entry.value.text.trim();
      if (key.isNotEmpty) {
        specsMap[key] = value;
      }
    }
    widget.onChanged(specsMap);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Specifications",
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E293B),
              ),
            ),
            TextButton.icon(
              onPressed: _addSpec,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text("Add Specification"),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_specs.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            alignment: Alignment.center,
            child: Text(
              "No specifications added yet.",
              style: GoogleFonts.inter(color: const Color(0xFF64748B)),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _specs.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final entry = _specs[index];
              return Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: entry.key,
                      onChanged: (_) => _notifyChanges(),
                      decoration: InputDecoration(
                        hintText: "Key (e.g. Material)",
                        hintStyle: GoogleFonts.inter(
                          color: const Color(0xFF94A3B8),
                          fontSize: 14,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: entry.value,
                      onChanged: (_) => _notifyChanges(),
                      decoration: InputDecoration(
                        hintText: "Value (e.g. Cotton)",
                        hintStyle: GoogleFonts.inter(
                          color: const Color(0xFF94A3B8),
                          fontSize: 14,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () => _removeSpec(index),
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                    tooltip: "Remove",
                  ),
                ],
              );
            },
          ),
      ],
    );
  }
}
