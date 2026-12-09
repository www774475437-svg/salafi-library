"""Prepares the generated iOS project (runs on the Mac builder after `flutter create`):
Arabic name, export answer, purpose strings, deployment target, team and the app icon."""
import json, os, pathlib, plistlib, re
from pathlib import Path
from PIL import Image

BUNDLE = 'com.abualathari.salafiLibrary'
ios = pathlib.Path('ios')
p = ios / 'Runner/Info.plist'
d = plistlib.loads(p.read_bytes())
d['CFBundleDisplayName'] = 'مكتبة العلماء'
d['CFBundleName'] = 'SalafiLibrary'
d['CFBundleDevelopmentRegion'] = 'ar'
d['CFBundleLocalizations'] = ['ar']
d['ITSAppUsesNonExemptEncryption'] = False
# the file chooser (restoring a backup) carries these abilities even though only documents are picked
d['NSPhotoLibraryUsageDescription'] = 'لاختيار ملف النسخة الاحتياطية عند استعادتها.'
d['NSAppleMusicUsageDescription'] = 'لاختيار ملف النسخة الاحتياطية عند استعادتها.'
d['NSCameraUsageDescription'] = 'لا يستعمل التطبيق الكاميرا؛ هذا البيان تطلبه مكتبة اختيار الملفات.'
d['NSLocationWhenInUseUsageDescription'] = 'لا يستعمل التطبيق موقعك؛ هذا البيان تطلبه إحدى المكتبات المضمّنة.'
d['NSMicrophoneUsageDescription'] = 'لا يستعمل التطبيق الميكروفون؛ هذا البيان تطلبه مكتبة اختيار الملفات.'
# Google sign-in: its client and the address it comes back to
IOS_CLIENT = '382289271048-h5i2qqsr4irld1cakshdtec71tco75ff'
d['GIDClientID'] = IOS_CLIENT + '.apps.googleusercontent.com'
d['CFBundleURLTypes'] = [{'CFBundleTypeRole': 'Editor', 'CFBundleURLSchemes': ['com.googleusercontent.apps.' + IOS_CLIENT]}]
p.write_bytes(plistlib.dumps(d))
# «الدخول بحساب Apple»
(ios / 'Runner/Runner.entitlements').write_bytes(plistlib.dumps({'com.apple.developer.applesignin': ['Default']}))

# the Podfile written in full: Firebase needs iOS 15
Path("ios/Podfile").write_text('''platform :ios, '15.0'

ENV['COCOAPODS_DISABLE_STATS'] = 'true'

project 'Runner', {
  'Debug' => :debug,
  'Profile' => :release,
  'Release' => :release,
}

def flutter_root
  generated_xcode_build_settings_path = File.expand_path(File.join('..', 'Flutter', 'Generated.xcconfig'), __FILE__)
  unless File.exist?(generated_xcode_build_settings_path)
    raise "#{generated_xcode_build_settings_path} must exist. If you're running pod install manually, make sure flutter pub get is executed first"
  end

  File.foreach(generated_xcode_build_settings_path) do |line|
    matches = line.match(/FLUTTER_ROOT\\=(.*)/)
    return matches[1].strip if matches
  end
  raise "FLUTTER_ROOT not found in #{generated_xcode_build_settings_path}. Try deleting Generated.xcconfig, then run flutter pub get"
end

require File.expand_path(File.join('packages', 'flutter_tools', 'bin', 'podhelper'), flutter_root)

flutter_ios_podfile_setup

target 'Runner' do
  use_frameworks!

  flutter_install_all_ios_pods File.dirname(File.realpath(__FILE__))
  target 'RunnerTests' do
    inherit! :search_paths
  end
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    flutter_additional_ios_build_settings(target)
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0'
    end
  end
end
''', encoding="utf-8")
pbx = ios / 'Runner.xcodeproj/project.pbxproj'
s = pbx.read_text()
s = re.sub(r'IPHONEOS_DEPLOYMENT_TARGET = [\d.]+;', 'IPHONEOS_DEPLOYMENT_TARGET = 15.0;', s)
assert f'PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE};' in s, 'unexpected bundle identifier'
team = os.environ.get('APPLE_TEAM_ID', '')
profile = os.environ.get('PROFILE_NAME', '')
extra = '\n\t\t\t\tCODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;'
if team:
    extra += f'\n\t\t\t\tDEVELOPMENT_TEAM = {team};'
if team and profile and os.environ.get('SIGN') == '1':
    # signed while building, so the Apple sign-in right is written into the app
    extra += ('\n\t\t\t\tCODE_SIGN_STYLE = Manual;'
              '\n\t\t\t\t"CODE_SIGN_IDENTITY[sdk=iphoneos*]" = "Apple Distribution";'
              f'\n\t\t\t\tPROVISIONING_PROFILE_SPECIFIER = "{profile}";')
    s = re.sub(r'\n\s*CODE_SIGN_STYLE = Automatic;', '', s)
s = s.replace(f'PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE};', f'PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE};' + extra)
pbx.write_text(s)

# the app icon, with no transparency (the App Store refuses it)
big = Image.open('tool/launcher/main_icon.png').convert('RGB').resize((1024, 1024), Image.LANCZOS)
ic = ios / 'Runner/Assets.xcassets/AppIcon.appiconset'
for e in json.loads((ic / 'Contents.json').read_text())['images']:
    if 'filename' not in e:
        continue
    px = round(float(e['size'].split('x')[0]) * int(e['scale'][0]))
    big.resize((px, px), Image.LANCZOS).save(ic / e['filename'])
print('ios patched', 'team set' if team else 'no team', 'signed' if os.environ.get('SIGN') == '1' else 'unsigned')
