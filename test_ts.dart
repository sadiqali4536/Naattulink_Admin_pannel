import 'package:cloud_firestore/cloud_firestore.dart';

void main() {
  final d = DateTime(2026, 9, 8 + 30 - 1, 23, 59, 59, 999);
  final ts = Timestamp.fromDate(d);
  print(ts.toDate());
}
