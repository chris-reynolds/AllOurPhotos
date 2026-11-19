// console utilities
import 'dart:io';

typedef Logger = void Function(String message);

abstract class Terminal {
  static final csi = '\u001b[';
  static Logger logMessage = (String message) => stdout.writeln(message);
  static String cursorUp({int lines = 1}) => '$csi${lines}A';
  static String get clearLine => '${csi}2K';
  static void showCount(int sofar) =>
      logMessage('${cursorUp()}$clearLine$sofar');
}
