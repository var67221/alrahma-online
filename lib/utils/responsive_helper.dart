import 'package:flutter/material.dart';

/// مساعد للتصميم المتجاوب - يحسب الأحجام بناءً على عرض الشاشة
class ResponsiveHelper {
  static late double screenWidth;
  static late double screenHeight;

  /// يجب استدعاء هذه الدالة في بداية التطبيق
  static void init(BuildContext context) {
    screenWidth = MediaQuery.of(context).size.width;
    screenHeight = MediaQuery.of(context).size.height;
  }

  /// حجم الخط المتجاوب
  /// baseFontSize: الحجم الأساسي للشاشات العادية (360dp)
  static double fontSize(double baseFontSize) {
    // الشاشة المرجعية 360dp
    const referenceWidth = 360.0;
    final scale = screenWidth / referenceWidth;
    // نحدد الحد الأدنى والأقصى للتكبير/التصغير
    final clampedScale = scale.clamp(0.8, 1.3);
    return baseFontSize * clampedScale;
  }

  /// حجم الأيقونة المتجاوب
  static double iconSize(double baseSize) {
    const referenceWidth = 360.0;
    final scale = screenWidth / referenceWidth;
    final clampedScale = scale.clamp(0.8, 1.3);
    return baseSize * clampedScale;
  }

  /// padding متجاوب
  static double padding(double basePadding) {
    const referenceWidth = 360.0;
    final scale = screenWidth / referenceWidth;
    final clampedScale = scale.clamp(0.8, 1.2);
    return basePadding * clampedScale;
  }

  /// عرض متجاوب (نسبة من عرض الشاشة)
  static double width(double percentage) {
    return screenWidth * (percentage / 100);
  }

  /// ارتفاع متجاوب (نسبة من ارتفاع الشاشة)
  static double height(double percentage) {
    return screenHeight * (percentage / 100);
  }

  /// هل الشاشة صغيرة (أقل من 360dp)
  static bool get isSmallScreen => screenWidth < 360;

  /// هل الشاشة كبيرة (أكثر من 600dp - تابلت)
  static bool get isLargeScreen => screenWidth > 600;

  /// هل الشاشة متوسطة
  static bool get isMediumScreen => screenWidth >= 360 && screenWidth <= 600;
}
