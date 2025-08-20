import 'package:intl/intl.dart';

class Formatters {
  static String currency(double amount, {String symbol = '\$'}) {
    return '$symbol${amount.toStringAsFixed(2)}';
  }
  
  static String dateTime(DateTime dateTime) {
    return DateFormat('MMM dd, yyyy - HH:mm').format(dateTime);
  }
  
  static String date(DateTime dateTime) {
    return DateFormat('MMM dd, yyyy').format(dateTime);
  }
  
  static String time(DateTime dateTime) {
    return DateFormat('HH:mm').format(dateTime);
  }
  
  static String distance(double distanceInKm) {
    if (distanceInKm < 1) {
      return '${(distanceInKm * 1000).round()}m';
    }
    return '${distanceInKm.toStringAsFixed(1)}km';
  }
  
  static String phoneNumber(String phone) {
    // Format phone number to (XXX) XXX-XXXX
    if (phone.length >= 10) {
      final cleaned = phone.replaceAll(RegExp(r'\D'), '');
      if (cleaned.length == 10) {
        return '(${cleaned.substring(0, 3)}) ${cleaned.substring(3, 6)}-${cleaned.substring(6)}';
      }
    }
    return phone;
  }
  
  static String businessId(String id) {
    // Format business ID with dashes
    if (id.length >= 8) {
      return '${id.substring(0, 4)}-${id.substring(4, 8)}';
    }
    return id;
  }
  
  static String capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }
  
  static String truncate(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}...';
  }
}