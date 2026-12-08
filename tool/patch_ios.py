"""Prepares the generated iOS project (runs on the Mac builder after `flutter create`):
Arabic name, export answer, purpose strings, deployment target, team and the app icon."""
import json, os, pathlib, plistlib, re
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
p.write_bytes(plistlib.dumps(d))

pod = ios / 'Podfile'
if pod.exists():
    s = pod.read_text()
    s = re.sub(r"#?\s*platform :ios, '[\d.]+'", "platform :ios, '13.0'", s, count=1)
    pod.write_text(s)
pbx = ios / 'Runner.xcodeproj/project.pbxproj'
s = pbx.read_text()
s = re.sub(r'IPHONEOS_DEPLOYMENT_TARGET = [\d.]+;', 'IPHONEOS_DEPLOYMENT_TARGET = 13.0;', s)
assert f'PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE};' in s, 'unexpected bundle identifier'
team = os.environ.get('APPLE_TEAM_ID', '')
if team:
    s = s.replace(f'PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE};', f'PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE};\n\t\t\t\tDEVELOPMENT_TEAM = {team};')
pbx.write_text(s)

# the app icon, with no transparency (the App Store refuses it)
big = Image.open('tool/launcher/main_icon.png').convert('RGB').resize((1024, 1024), Image.LANCZOS)
ic = ios / 'Runner/Assets.xcassets/AppIcon.appiconset'
for e in json.loads((ic / 'Contents.json').read_text())['images']:
    if 'filename' not in e:
        continue
    px = round(float(e['size'].split('x')[0]) * int(e['scale'][0]))
    big.resize((px, px), Image.LANCZOS).save(ic / e['filename'])
print('ios patched', 'team set' if team else 'no team')
