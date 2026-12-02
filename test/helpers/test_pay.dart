import 'dart:io';

import 'package:career_switch/features/pay/data/pay_repository.dart';
import 'package:career_switch/features/pay/domain/pay_copy.dart';

/// The real pay and region wording, read straight from disk.
///
/// Reading a file synchronously works inside a widget test's fake clock,
/// unlike loading an asset, so screens can be tested with the real copy.
PayCopy realPayCopy() =>
    parsePayCopy(File(payCopyAssetPath).readAsStringSync());
