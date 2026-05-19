import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/nfc_manager_android.dart';
import 'package:nfc_manager/nfc_manager_ios.dart';
import 'package:ndef_record/ndef_record.dart';

/// Derives a stable string to send as [tagId] from an [NfcTag] (NDEF text/URI, UID hex).
abstract final class NfcTagIdResolver {
  NfcTagIdResolver._();

  static String _bytesToHex(Uint8List bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  static Uint8List? _asBytes(Object? v) {
    if (v == null) return null;
    if (v is Uint8List) return v;
    if (v is List<int>) return Uint8List.fromList(v);
    if (v is List) {
      final out = <int>[];
      for (final e in v) {
        if (e is int) {
          out.add(e);
        } else if (e is num) {
          out.add(e.toInt());
        } else {
          return null;
        }
      }
      return Uint8List.fromList(out);
    }
    return null;
  }

  /// Depth-first search for likely UID/identifier bytes inside raw Android tag maps.
  static Uint8List? _findIdBytesDeep(Object? node) {
    if (node == null) return null;
    if (node is Uint8List || node is List<int>) return _asBytes(node);
    if (node is Map) {
      // Common keys: id / identifier / uid / tag.id
      for (final k in const ['id', 'identifier', 'uid']) {
        final b = _asBytes(node[k]);
        if (b != null && b.isNotEmpty) return b;
      }
      // Tech-specific maps: nfca / mifareultralight / isodep / ndef ...
      for (final v in node.values) {
        final b = _findIdBytesDeep(v);
        if (b != null && b.isNotEmpty) return b;
      }
    }
    if (node is List) {
      for (final v in node) {
        final b = _findIdBytesDeep(v);
        if (b != null && b.isNotEmpty) return b;
      }
    }
    return null;
  }

  static String? _tryDecodePayloadBytes(Uint8List payloadBytes) {
    // Prefer raw UTF-8 decode, then return trimmed.
    try {
      final s = utf8.decode(payloadBytes, allowMalformed: true).trim();
      return s.isEmpty ? null : s;
    } catch (_) {
      return null;
    }
  }

  /// Tries to extract a text payload from the Android raw map NDEF cached message shape.
  static String? _findNdefPayloadDeep(Object? node) {
    if (node == null) return null;
    if (node is Map) {
      // Typical shape: ndef -> cachedNdefMessage -> records -> [{payload:[..], type:[..], tnf:..}, ...]
      final records = node['records'];
      if (records is List) {
        for (final r in records) {
          if (r is! Map) continue;
          final payloadBytes = _asBytes(r['payload']);
          if (payloadBytes != null && payloadBytes.isNotEmpty) {
            final s = _tryDecodePayloadBytes(payloadBytes);
            if (s != null) return s;
          }
        }
      }
      for (final v in node.values) {
        final s = _findNdefPayloadDeep(v);
        if (s != null && s.isNotEmpty) return s;
      }
    }
    if (node is List) {
      for (final v in node) {
        final s = _findNdefPayloadDeep(v);
        if (s != null && s.isNotEmpty) return s;
      }
    }
    return null;
  }

  /// NFC Forum Text RTD: status byte, then language code, then UTF-8 or UTF-16BE text.
  static String? _textFromWellKnownTextPayload(Uint8List payload) {
    if (payload.length < 3) return null;
    final status = payload[0];
    final langLen = status & 0x3f;
    final utf16 = (status & 0x80) != 0;
    final textOffset = 1 + langLen;
    if (textOffset > payload.length) return null;
    final textBytes = payload.sublist(textOffset);
    if (textBytes.isEmpty) return null;
    if (utf16) {
      if (textBytes.length < 2) return null;
      final codeUnits = <int>[];
      for (var i = 0; i + 1 < textBytes.length; i += 2) {
        codeUnits.add((textBytes[i] << 8) | textBytes[i + 1]);
      }
      return String.fromCharCodes(codeUnits).trim();
    }
    return utf8.decode(textBytes, allowMalformed: true).trim();
  }

  static String? _typeString(Uint8List type) {
    if (type.isEmpty) return null;
    try {
      return String.fromCharCodes(type);
    } catch (_) {
      return null;
    }
  }

  static String? _textFromNdefMessage(NdefMessage? msg) {
    if (msg == null || msg.records.isEmpty) return null;
    for (final r in msg.records) {
      if (r.payload.isEmpty) continue;
      try {
        final tnf = r.typeNameFormat;
        final typeBytes = r.type;

        if (tnf == TypeNameFormat.wellKnown && typeBytes.isNotEmpty) {
          final t = typeBytes[0];
          if (t == 0x54) {
            final s = _textFromWellKnownTextPayload(r.payload);
            if (s != null && s.isNotEmpty) return s;
          }
          if (t == 0x55 && r.payload.isNotEmpty) {
            final uri = utf8.decode(r.payload.sublist(1), allowMalformed: true).trim();
            if (uri.isNotEmpty) return uri;
          }
        }

        if (tnf == TypeNameFormat.media && typeBytes.isNotEmpty) {
          final ts = _typeString(typeBytes)?.toLowerCase() ?? '';
          if (ts.startsWith('text/')) {
            final s = utf8.decode(r.payload, allowMalformed: true).trim();
            if (s.isNotEmpty) return s;
          }
        }

        if (tnf == TypeNameFormat.absoluteUri && r.payload.isNotEmpty) {
          final s = utf8.decode(r.payload, allowMalformed: true).trim();
          if (s.isNotEmpty) return s;
        }

        // Last resort: decode whole payload (covers odd encodings / vendor records).
        final raw = utf8.decode(r.payload, allowMalformed: true).trim();
        if (raw.isNotEmpty) return raw;
      } catch (_) {}
    }
    return null;
  }

  /// Best-effort: NDEF payload first, then tag UID / MiFare identifier.
  static Future<String?> resolve(NfcTag tag) async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final ndef = NdefAndroid.from(tag);
      if (ndef != null) {
        var msg = ndef.cachedNdefMessage;
        msg ??= await ndef.getNdefMessage();
        final fromNdef = _textFromNdefMessage(msg);
        if (fromNdef != null && fromNdef.isNotEmpty) return fromNdef;
      }
      final atag = NfcTagAndroid.from(tag);
      if (atag != null && atag.id.isNotEmpty) {
        return _bytesToHex(atag.id);
      }

      // Extra tech fallbacks: some devices report empty tag.id but expose the same id via a specific tech wrapper.
      final techTag = <NfcTagAndroid?>[
        NfcAAndroid.from(tag)?.tag,
        NfcBAndroid.from(tag)?.tag,
        NfcFAndroid.from(tag)?.tag,
        NfcVAndroid.from(tag)?.tag,
        IsoDepAndroid.from(tag)?.tag,
        MifareClassicAndroid.from(tag)?.tag,
        MifareUltralightAndroid.from(tag)?.tag,
        NfcBarcodeAndroid.from(tag)?.tag,
      ];
      for (final t in techTag) {
        if (t != null && t.id.isNotEmpty) {
          return _bytesToHex(t.id);
        }
      }

      // Last resort: raw map fallback (some devices/ROMs only expose UID here).
      try {
        // ignore: invalid_use_of_protected_member
        final raw = (tag as dynamic).data;
        if (raw is Map) {
          final ndefPayload = _findNdefPayloadDeep(raw);
          if (ndefPayload != null && ndefPayload.isNotEmpty) return ndefPayload;

          final idBytes = _findIdBytesDeep(raw);
          if (idBytes != null && idBytes.isNotEmpty) return _bytesToHex(idBytes);
        }
      } catch (_) {}
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ndef = NdefIos.from(tag);
      if (ndef != null) {
        var msg = ndef.cachedNdefMessage;
        msg ??= await ndef.readNdef();
        final fromNdef = _textFromNdefMessage(msg);
        if (fromNdef != null && fromNdef.isNotEmpty) return fromNdef;
      }
      final mifare = MiFareIos.from(tag);
      if (mifare != null && mifare.identifier.isNotEmpty) {
        return _bytesToHex(mifare.identifier);
      }
    }
    return null;
  }
}
