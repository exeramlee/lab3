import 'package:flutter/material.dart';

/// Показ коротких повідомлень про стан системи. Нове повідомлення
/// замінює попереднє, а не стає за ним у чергу.
extension AppSnackBar on ScaffoldMessengerState {
  void showMessage(String message) {
    hideCurrentSnackBar();
    showSnackBar(SnackBar(content: Text(message)));
  }
}
