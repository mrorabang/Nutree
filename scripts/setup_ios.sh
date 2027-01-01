#!/usr/bin/env bash
set -euo pipefail

# Generate standard iOS project files matching the active Flutter SDK (macOS only)
flutter create --platforms=ios --org com.nutries --project-name nutree_local .

PLIST="ios/Runner/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName Nutries" "$PLIST" 2>/dev/null || \
  /usr/libexec/PlistBuddy -c "Add :CFBundleDisplayName string Nutries" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleName Nutries" "$PLIST" 2>/dev/null || \
  /usr/libexec/PlistBuddy -c "Add :CFBundleName string Nutries" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :NSCameraUsageDescription Nutries cần quyền camera để chụp món ăn, quét mã vạch, đọc nhãn dinh dưỡng và Body Scan." "$PLIST" 2>/dev/null || \
  /usr/libexec/PlistBuddy -c "Add :NSCameraUsageDescription string Nutries cần quyền camera để chụp món ăn, quét mã vạch, đọc nhãn dinh dưỡng và Body Scan." "$PLIST"
/usr/libexec/PlistBuddy -c "Set :NSPhotoLibraryUsageDescription Nutries cần quyền thư viện ảnh để phân tích ảnh món ăn và lưu ảnh tiến độ cơ thể." "$PLIST" 2>/dev/null || \
  /usr/libexec/PlistBuddy -c "Add :NSPhotoLibraryUsageDescription string Nutries cần quyền thư viện ảnh để phân tích ảnh món ăn và lưu ảnh tiến độ cơ thể." "$PLIST"
/usr/libexec/PlistBuddy -c "Set :NSPhotoLibraryAddUsageDescription Nutries cần quyền lưu ảnh tiến độ trên thiết bị." "$PLIST" 2>/dev/null || \
  /usr/libexec/PlistBuddy -c "Add :NSPhotoLibraryAddUsageDescription string Nutries cần quyền lưu ảnh tiến độ trên thiết bị." "$PLIST"

# Ensure iOS deployment target >= 15.5 for MLKit & mobile_scanner
if [ -f ios/Podfile ]; then
  sed -i '' "s/# platform :ios, '.*'/platform :ios, '15.5'/g" ios/Podfile || true
  sed -i '' "s/platform :ios, '.*'/platform :ios, '15.5'/g" ios/Podfile || true
  if ! grep -q "platform :ios" ios/Podfile; then
    printf "platform :ios, '15.5'\n%s" "$(cat ios/Podfile)" > ios/Podfile
  fi
fi

# Populate AppIcon from extracted logo
ICON_SRC="assets/images/common/app-icon.png"
ICON_DIR="ios/Runner/Assets.xcassets/AppIcon.appiconset"
if [ -f "$ICON_SRC" ] && [ -d "$ICON_DIR" ] && command -v sips >/dev/null 2>&1; then
  for f in "$ICON_DIR"/*.png; do
    [ -f "$f" ] || continue
    w=$(sips -g pixelWidth "$f" | awk '/pixelWidth/{print $2}')
    if [ -n "$w" ] && [ "$w" -gt 0 ]; then
      sips -z "$w" "$w" "$ICON_SRC" --out "$f" >/dev/null
    fi
  done
fi
