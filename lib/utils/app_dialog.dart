import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// 다이얼로그를 현재 화면과 같은 Navigator에 올려 시스템 뒤로가기로 닫는다.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) =>
    showDialog<T>(
      context: context,
      builder: builder,
      useRootNavigator: false,
    );

Future<T?> showAppGeneralDialog<T>({
  required BuildContext context,
  required RoutePageBuilder pageBuilder,
  bool barrierDismissible = false,
  String? barrierLabel,
  Color barrierColor = const Color(0x80000000),
  Duration transitionDuration = const Duration(milliseconds: 200),
  RouteTransitionsBuilder? transitionBuilder,
}) =>
    showGeneralDialog<T>(
      context: context,
      pageBuilder: pageBuilder,
      barrierDismissible: barrierDismissible,
      barrierLabel: barrierLabel,
      barrierColor: barrierColor,
      transitionDuration: transitionDuration,
      transitionBuilder: transitionBuilder,
      useRootNavigator: false,
    );

Future<T?> showAppCupertinoDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) =>
    showCupertinoDialog<T>(
      context: context,
      builder: builder,
      useRootNavigator: false,
    );
