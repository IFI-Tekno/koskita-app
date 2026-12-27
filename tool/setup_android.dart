// Menyiapkan folder android/ setelah `flutter create`.
// Jalankan dari folder proyek:  dart run tool/setup_android.dart
//
// Yang diubah (aman dijalankan berulang):
// 1. AndroidManifest.xml: izin kamera, notifikasi, boot; receiver pengingat terjadwal.
// 2. app/build.gradle.kts: minSdk 23 (Firebase), compileSdk >= 37 dan desugaring
//    (dibutuhkan flutter_local_notifications).
// 3. settings.gradle.kts: Android Gradle Plugin minimal 9.1.1.
import 'dart:io';

void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml');
  final gradle = File('android/app/build.gradle.kts');
  final settings = File('android/settings.gradle.kts');
  if (!manifest.existsSync() || !gradle.existsSync()) {
    stderr.writeln('Folder android/ belum ada. Jalankan dulu:\n'
        '  flutter create . --platforms=android --org id.ac.amikom --project-name koskita');
    exit(1);
  }

  // ---------- AndroidManifest.xml ----------
  var m = manifest.readAsStringSync();
  const izin = [
    'android.permission.INTERNET',
    'android.permission.CAMERA',
    'android.permission.POST_NOTIFICATIONS',
    'android.permission.RECEIVE_BOOT_COMPLETED',
  ];
  for (final p in izin) {
    if (!m.contains('"$p"')) {
      m = m.replaceFirst(RegExp(r'<application'), '<uses-permission android:name="$p"/>\n    <application');
    }
  }
  if (!m.contains('ScheduledNotificationReceiver')) {
    m = m.replaceFirst('</application>', '''
        <!-- Pengingat jatuh tempo (flutter_local_notifications) -->
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
    </application>''');
  }
  if (!m.contains('android.intent.action.VIEW')) {
    const lihat = '''
        <!-- Membuka WhatsApp / browser (url_launcher) -->
        <intent>
            <action android:name="android.intent.action.VIEW" />
            <data android:scheme="https" />
        </intent>''';
    if (m.contains('<queries>')) {
      m = m.replaceFirst('<queries>', '<queries>$lihat');
    } else {
      m = m.replaceFirst('</manifest>', '    <queries>$lihat\n    </queries>\n</manifest>');
    }
  }
  m = m.replaceAll(RegExp(r'android:label="[^"]*"'), 'android:label="KosKita"');
  manifest.writeAsStringSync(m);
  stdout.writeln('✓ AndroidManifest.xml');

  // ---------- app/build.gradle.kts ----------
  var g = gradle.readAsStringSync();
  g = g.replaceAll(RegExp(r'minSdk\s*=\s*[^\n]+'), 'minSdk = maxOf(flutter.minSdkVersion, 23)');
  g = g.replaceAll(RegExp(r'compileSdk\s*=\s*[^\n]+'), 'compileSdk = maxOf(flutter.compileSdkVersion, 37)');
  if (!g.contains('isCoreLibraryDesugaringEnabled')) {
    g = g.replaceFirst(RegExp(r'compileOptions\s*\{'), 'compileOptions {\n        isCoreLibraryDesugaringEnabled = true');
  }
  if (!g.contains('desugar_jdk_libs')) {
    if (RegExp(r'\ndependencies\s*\{').hasMatch(g)) {
      g = g.replaceFirst(RegExp(r'\ndependencies\s*\{'), '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")');
    } else {
      g = '$g\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n';
    }
  }
  gradle.writeAsStringSync(g);
  stdout.writeln('✓ app/build.gradle.kts');

  // ---------- settings.gradle.kts ----------
  if (settings.existsSync()) {
    var s = settings.readAsStringSync();
    final re = RegExp(r'id\("com\.android\.application"\) version "([0-9.]+)"');
    final hit = re.firstMatch(s);
    if (hit != null && _lebihKecil(hit.group(1)!, '9.1.1')) {
      s = s.replaceFirst(re, 'id("com.android.application") version "9.1.1"');
      settings.writeAsStringSync(s);
      stdout.writeln('✓ settings.gradle.kts (AGP ${hit.group(1)} -> 9.1.1)');
    } else {
      stdout.writeln('✓ settings.gradle.kts (AGP sudah cukup baru)');
    }
  }
  // ---------- Layar pembuka (splash) hijau KosKita ----------
  final res = 'android/app/src/main/res';
  Directory('$res/values').createSync(recursive: true);
  File('$res/values/koskita_colors.xml').writeAsStringSync(
    '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <color name="koskita_hijau">#1F5E4A</color>\n</resources>\n',
  );
  const latar = '''<?xml version="1.0" encoding="utf-8"?>
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:drawable="@color/koskita_hijau" />
</layer-list>
''';
  for (final dir in ['drawable', 'drawable-v21']) {
    final f = File('$res/$dir/launch_background.xml');
    if (f.parent.existsSync()) f.writeAsStringSync(latar);
  }
  // Android 12 ke atas memakai splash bawaan sistem: warnai latarnya juga.
  Directory('$res/values-v31').createSync(recursive: true);
  File('$res/values-v31/styles.xml').writeAsStringSync('''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="LaunchTheme" parent="@android:style/Theme.Light.NoTitleBar">
        <item name="android:windowSplashScreenBackground">@color/koskita_hijau</item>
        <item name="android:windowBackground">@drawable/launch_background</item>
    </style>
    <style name="NormalTheme" parent="@android:style/Theme.Light.NoTitleBar">
        <item name="android:windowBackground">?android:colorBackground</item>
    </style>
</resources>
''');
  stdout.writeln('✓ splash hijau KosKita');

  stdout.writeln('\nSelesai. Lanjutkan dengan: flutterfire configure');
}

bool _lebihKecil(String a, String b) {
  final x = a.split('.').map(int.parse).toList();
  final y = b.split('.').map(int.parse).toList();
  for (var i = 0; i < 3; i++) {
    final p = i < x.length ? x[i] : 0;
    final q = i < y.length ? y[i] : 0;
    if (p != q) return p < q;
  }
  return false;
}
