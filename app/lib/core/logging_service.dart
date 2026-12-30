import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

/// The app-wide log. Silent unless enabled in the developer options.
class LoggerService {
  LoggerService._();

  static final LoggerService _instance = LoggerService._();

  factory LoggerService() => _instance;

  bool _debug = false;
  bool _errors = !kReleaseMode;

  /// Applies the developer options: [debug] turns on everything, [errors]
  /// only warnings and errors.
  void configure({required bool debug, required bool errors}) {
    _debug = debug;
    _errors = errors;
  }

  final Logger _logger = Logger(
    printer: PrettyPrinter(
      methodCount: 2, // Number of method calls to be displayed
      errorMethodCount: 8, // Number of method calls if stacktrace is provided
      lineLength: 120, // Width of the output
      colors: true, // Colorful log messages
      printEmojis: true, // Print an emoji for each log message
      // Should each log print contain a timestamp
      dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
    ),
  );

  void info(String message) => _log(Level.info, message);

  void debug(String message) => _log(Level.debug, message);

  void error(String message, [Object? error, StackTrace? stackTrace]) {
    if (_errors || _debug) {
      _logger.e(message, error: error, stackTrace: stackTrace);
    }
  }

  void _log(Level level, String message) {
    if (_debug) _logger.log(level, message);
  }
}
