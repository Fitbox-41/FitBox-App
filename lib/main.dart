import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/app.dart';
import 'src/services/push_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicences();
  await bootstrapFirebase();
  runApp(const ProviderScope(child: FitBoxApp()));
}

/// Lists the bundled fonts' licences alongside the packages' on the licence page.
void _registerFontLicences() {
  LicenseRegistry.addLicense(() async* {
    for (final String name in <String>['InterTight', 'JetBrainsMono']) {
      yield LicenseEntryWithLineBreaks(<String>[name],
          await rootBundle.loadString('assets/fonts/OFL-$name.txt'));
    }
  });
}
