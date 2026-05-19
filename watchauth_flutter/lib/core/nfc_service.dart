import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/nfc_manager_android.dart';
import 'package:nfc_manager/nfc_manager_ios.dart';
import 'package:ndef_record/ndef_record.dart';

import 'nfc_tag_id_resolver.dart';

class NfcWriteOutcome {
  const NfcWriteOutcome({
    required this.payload,
    this.tagId,
  });

  final String payload;
  final String? tagId;
}

abstract final class NfcService {
  NfcService._();

  static bool get platformSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<String?> availabilityError() async {
    if (!platformSupported) {
      return 'NFC is only available on Android and iOS devices.';
    }
    final availability = await NfcManager.instance.checkAvailability();
    if (availability == NfcAvailability.unsupported) {
      return 'This device does not support NFC.';
    }
    if (availability == NfcAvailability.disabled) {
      return 'Please enable NFC in your device settings.';
    }
    return null;
  }

  static NdefMessage _textMessage(String text) {
    final lang = ascii.encode('en');
    final body = utf8.encode(text);
    final payload = Uint8List.fromList([
      lang.length,
      ...lang,
      ...body,
    ]);
    return NdefMessage(
      records: [
        NdefRecord(
          typeNameFormat: TypeNameFormat.wellKnown,
          type: Uint8List.fromList([0x54]),
          identifier: Uint8List(0),
          payload: payload,
        ),
      ],
    );
  }

  static Future<NfcWriteOutcome> writeWatchId(String watchId) async {
    final err = await availabilityError();
    if (err != null) {
      throw Exception(err);
    }

    final nfc = NfcManager.instance;
    final message = _textMessage(watchId);
    String? tagId;
    Object? writeError;
    var handled = false;

    try {
      await nfc.startSession(
        pollingOptions: {
          NfcPollingOption.iso14443,
          NfcPollingOption.iso15693,
        },
        alertMessageIos: 'Hold your phone near the NFC tag to write watch data',
        invalidateAfterFirstReadIos: true,
        onDiscovered: (tag) async {
          if (handled) return;
          handled = true;
          try {
            tagId = await NfcTagIdResolver.resolve(tag);

            if (defaultTargetPlatform == TargetPlatform.android) {
              final ndef = NdefAndroid.from(tag);
              if (ndef != null) {
                if (!ndef.isWritable) {
                  throw Exception('This NFC tag is read-only.');
                }
                await ndef.writeNdefMessage(message);
              } else {
                final formatable = NdefFormatableAndroid.from(tag);
                if (formatable == null) {
                  throw Exception('This NFC tag cannot be written in NDEF format.');
                }
                await formatable.format(message);
              }
            } else if (defaultTargetPlatform == TargetPlatform.iOS) {
              final ndef = NdefIos.from(tag);
              if (ndef == null) {
                throw Exception('This NFC tag cannot be written in NDEF format.');
              }
              final status = await ndef.queryNdefStatus();
              if (status.status == NdefStatusIos.readOnly) {
                throw Exception('This NFC tag is read-only.');
              }
              if (status.status == NdefStatusIos.notSupported) {
                throw Exception('This NFC tag does not support NDEF writing.');
              }
              await ndef.writeNdef(message);
            }
          } catch (e) {
            writeError = e;
          } finally {
            await nfc.stopSession(
              alertMessageIos: writeError == null ? 'Watch data written' : null,
              errorMessageIos: writeError?.toString(),
            );
          }
        },
      );
    } catch (e) {
      writeError ??= e;
    }

    if (writeError != null) {
      throw Exception(writeError.toString());
    }
    return NfcWriteOutcome(payload: watchId, tagId: tagId);
  }

  static Future<String> readPayloadOrTagId() async {
    final err = await availabilityError();
    if (err != null) {
      throw Exception(err);
    }

    final done = Completer<String>();
    final nfc = NfcManager.instance;
    String? resolved;
    Object? readError;
    var handled = false;

    try {
      if (kDebugMode) {
        // ignore: avoid_print
        print('NFC: startSession() begin');
      }
      await nfc.startSession(
        pollingOptions: {
          NfcPollingOption.iso14443,
          NfcPollingOption.iso15693,
        },
        alertMessageIos: 'Hold your phone near the watch',
        invalidateAfterFirstReadIos: true,
        onDiscovered: (tag) async {
          if (handled) return;
          handled = true;
          try {
            if (kDebugMode) {
              // ignore: avoid_print
              print('NFC: onDiscovered() fired');
            }
            resolved = await NfcTagIdResolver.resolve(tag);
            if (kDebugMode) {
              // ignore: avoid_print
              print('NFC: resolver result="${resolved ?? ''}" (len=${resolved?.length ?? 0})');
            }
            if ((resolved == null || resolved!.trim().isEmpty) && defaultTargetPlatform == TargetPlatform.android) {
              // Second-chance fallback: directly read UID from Android tag wrappers.
              try {
                final atag = NfcTagAndroid.from(tag);
                if (atag != null && atag.id.isNotEmpty) {
                  resolved = atag.id.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
                }
              } catch (_) {}
              if (kDebugMode) {
                // ignore: avoid_print
                print('NFC: wrapper fallback result="${resolved ?? ''}" (len=${resolved?.length ?? 0})');
              }
              if (resolved == null || resolved!.trim().isEmpty) {
                try {
                  final t = NfcAAndroid.from(tag)?.tag ??
                      NfcBAndroid.from(tag)?.tag ??
                      NfcFAndroid.from(tag)?.tag ??
                      NfcVAndroid.from(tag)?.tag ??
                      IsoDepAndroid.from(tag)?.tag ??
                      MifareClassicAndroid.from(tag)?.tag ??
                      MifareUltralightAndroid.from(tag)?.tag ??
                      NfcBarcodeAndroid.from(tag)?.tag;
                  if (t != null && t.id.isNotEmpty) {
                    resolved = t.id.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
                  }
                } catch (_) {}
              }
            }
            if (resolved == null || resolved!.trim().isEmpty) {
              if (kDebugMode) {
                try {
                  // ignore: invalid_use_of_protected_member
                  final raw = (tag as dynamic).data;
                  // ignore: avoid_print
                  print('NFC read failed. Raw tag keys=${raw is Map ? raw.keys.toList() : raw.runtimeType}');
                  // ignore: avoid_print
                  print('NFC raw tag=$raw');
                } catch (_) {}
              }
              throw Exception('Could not read a tag id from this NFC tag.');
            }
          } catch (e) {
            readError = e;
            if (kDebugMode) {
              // ignore: avoid_print
              print('NFC: readError=$e');
            }
          } finally {
            await nfc.stopSession(
              alertMessageIos: readError == null ? 'Tag read' : null,
              errorMessageIos: readError?.toString(),
            );
            if (kDebugMode) {
              // ignore: avoid_print
              print('NFC: stopSession() done (resolved="${resolved ?? ''}", error=${readError != null})');
            }
            if (!done.isCompleted) {
              if (readError != null) {
                done.completeError(Exception(readError.toString()));
              } else {
                final out = (resolved ?? '').trim();
                if (out.isEmpty) {
                  done.completeError(Exception('Could not read a tag id from this NFC tag.'));
                } else {
                  done.complete(out);
                }
              }
            }
          }
        },
      );
    } catch (e) {
      readError ??= e;
      if (kDebugMode) {
        // ignore: avoid_print
        print('NFC: startSession() threw $e');
      }
      if (!done.isCompleted) {
        done.completeError(Exception(readError.toString()));
      }
    }
    return await done.future;
  }
}
