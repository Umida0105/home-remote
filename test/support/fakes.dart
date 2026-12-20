import 'dart:io';

import 'package:flutter/services.dart';
import 'package:home_remote/data/ir_database_service.dart';
import 'package:home_remote/services/ir_service.dart';

class FakeIrService extends IrService {
  const FakeIrService({required this.hasEmitter});

  final bool hasEmitter;

  @override
  Future<bool> hasIrEmitter() async => hasEmitter;
}

/// Reads the real database without the isolate that widget tests cannot wait
/// for.
class _FileBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(File(key).readAsBytesSync());

  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      File(key).readAsStringSync();
}

IrDatabaseService fileDatabaseService() =>
    IrDatabaseService(bundle: _FileBundle());
