import 'package:google_maps_flutter/google_maps_flutter.dart';

enum ZoneMapMode {
  idle,
  drawing,
  editing,
  addingPoint,
  deletingPoint,
  testingLocation,
}

class UndoRedoManager {
  final List<List<LatLng>> _undoStack = [];
  final List<List<LatLng>> _redoStack = [];

  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  void saveState(List<LatLng> currentState) {
    if (_undoStack.isNotEmpty && _areListsEqual(_undoStack.last, currentState)) {
      return;
    }
    _undoStack.add(List.from(currentState));
    _redoStack.clear();
  }

  List<LatLng>? undo(List<LatLng> currentState) {
    if (!canUndo) return null;
    _redoStack.add(List.from(currentState));
    return _undoStack.removeLast();
  }

  List<LatLng>? redo(List<LatLng> currentState) {
    if (!canRedo) return null;
    _undoStack.add(List.from(currentState));
    return _redoStack.removeLast();
  }

  void clear() {
    _undoStack.clear();
    _redoStack.clear();
  }

  bool _areListsEqual(List<LatLng> a, List<LatLng> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].latitude != b[i].latitude || a[i].longitude != b[i].longitude) {
        return false;
      }
    }
    return true;
  }
}
