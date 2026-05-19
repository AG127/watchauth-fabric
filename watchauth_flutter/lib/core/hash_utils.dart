import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;

abstract final class HashUtils {
  HashUtils._();

  static String sha256Hex(String input) {
    final bytes = utf8.encode(input);
    return crypto.sha256.convert(bytes).toString();
  }

  static final RegExp _reZeroWidth = RegExp(r'[\u200B-\u200D\uFEFF]');
  static final RegExp _reWhitespace = RegExp(r'\s+');
  static final RegExp _reNonHex = RegExp(r'[^0-9a-fA-F]');

  /// Sanitizes "hex-ish" text pasted from chat/markdown:
  /// - removes whitespace + zero-width chars
  /// - strips optional `0x` prefix
  /// - strips backticks and any other non-hex characters
  /// - lowercases
  static String sanitizeHex(String input) {
    var s = input;
    s = s.replaceAll(_reZeroWidth, '');
    s = s.replaceAll(_reWhitespace, '');
    s = s.trim();
    if (s.startsWith('0x') || s.startsWith('0X')) {
      s = s.substring(2);
    }
    s = s.replaceAll(_reNonHex, '');
    return s.toLowerCase();
  }

  /// If [input] already looks like a SHA-256 hex digest, return it (normalized).
  /// Otherwise hash the raw input to produce the expected 64-hex value.
  static String nfcResponseHash(String input) {
    final s = sanitizeHex(input).isNotEmpty ? sanitizeHex(input) : input.trim();
    final isSha256Hex = RegExp(r'^[A-Fa-f0-9]{64}$').hasMatch(s);
    return isSha256Hex ? s.toLowerCase() : sha256Hex(s);
  }
}

