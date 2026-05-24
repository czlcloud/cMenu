#!/bin/bash
set -e
cd "$(dirname "$0")/.."

APP_NAME="ContextMenu"
VERSION="1.0.0"
BUILD_DIR=".build/release"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
DMG_NAME="$APP_NAME-$VERSION.dmg"
DMG_PATH="$BUILD_DIR/$DMG_NAME"

echo "=== 1. Build app (SPM) ==="
swift build -c release 2>&1 | tail -3

echo "=== 3. Build extension (Xcode) ==="
xcodegen generate --spec project.yml --project . 2>&1 | tail -1
xcodebuild -project $APP_NAME.xcodeproj -scheme ${APP_NAME}FinderSync \
  -configuration Release -destination "platform=macOS" \
  build -allowProvisioningUpdates 2>&1 | grep -E "error:|BUILD|Compiling" | tail -3

# Xcode build may empty entitlements — rewrite them now (before signing)
ENT_EXT="Sources/$APP_NAME/Extensions/FinderSync/FinderSync.entitlements"
cat > "$ENT_EXT" << 'ENTITLEMENT'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>com.apple.application-identifier</key>
<string>X5PXM3NZR6.com.contextmenu.app.findersync</string>
<key>com.apple.developer.team-identifier</key>
<string>X5PXM3NZR6</string>
<key>com.apple.security.app-sandbox</key><true/>
<key>com.apple.security.files.user-selected.read-write</key><true/>
<key>com.apple.security.temporary-exception.files.absolute-path.read-only</key>
<array><string>/</string></array>
</dict></plist>
ENTITLEMENT
ENT_APP="Sources/$APP_NAME/App/ContextMenu.entitlements"
cat > "$ENT_APP" << 'ENTITLEMENT2'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>com.apple.security.app-sandbox</key><false/>
<key>com.apple.security.files.user-selected.read-write</key><true/>
</dict></plist>
ENTITLEMENT2

DERIVED=$(ls -d ~/Library/Developer/Xcode/DerivedData/$APP_NAME-* | head -1)
EXT_SRC="$DERIVED/Build/Products/Release/${APP_NAME}FinderSync.appex"

echo "=== 3. Create app bundle ==="
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents"/{MacOS,Resources,PlugIns}

# Binary
cp .build/arm64-apple-macosx/release/$APP_NAME "$APP_BUNDLE/Contents/MacOS/"

# Info.plist
cat > "$APP_BUNDLE/Contents/Info.plist" << PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleDisplayName</key><string>$APP_NAME</string>
    <key>CFBundleExecutable</key><string>$APP_NAME</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleIdentifier</key><string>com.contextmenu.app</string>
    <key>CFBundleName</key><string>$APP_NAME</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
echo -n 'APPL????' > "$APP_BUNDLE/Contents/PkgInfo"

# Icon
cp Sources/$APP_NAME/App/AppIcon.icns "$APP_BUNDLE/Contents/Resources/" 2>/dev/null || true

# Extension (with provisioning profile)
cp -R "$EXT_SRC" "$APP_BUNDLE/Contents/PlugIns/"

echo "=== 4. Sign with Apple Development ==="
xattr -cr "$APP_BUNDLE"
ENT_EXT="Sources/$APP_NAME/Extensions/FinderSync/FinderSync.entitlements"
ENT_APP="Sources/$APP_NAME/App/ContextMenu.entitlements"

# Embed provisioning profile
PROFILE=""
for f in ~/Library/Developer/Xcode/UserData/Provisioning\ Profiles/*.provisionprofile; do
    if security cms -D -i "$f" 2>/dev/null | grep -q "com.contextmenu.app.findersync"; then
        PROFILE="$f"
        break
    fi
done
if [ -n "$PROFILE" ]; then
    cp "$PROFILE" "$APP_BUNDLE/Contents/PlugIns/${APP_NAME}FinderSync.appex/Contents/embedded.provisionprofile"
    echo "  Provisioning profile embedded"
else
    echo "  WARNING: No provisioning profile found"
fi

codesign --force -s "Apple Development" --entitlements "$ENT_EXT" \
  "$APP_BUNDLE/Contents/PlugIns/${APP_NAME}FinderSync.appex" 2>&1
codesign --force -s "Apple Development" --entitlements "$ENT_APP" "$APP_BUNDLE" 2>&1

echo "=== Verify: TeamIdentifier=$(codesign -dvvv "$APP_BUNDLE/Contents/PlugIns/${APP_NAME}FinderSync.appex" 2>&1 | grep TeamIdentifier | awk '{print $2}') ==="

echo "=== 5. Create README ==="
cat > "$BUILD_DIR/README.txt" << 'README'
ContextMenu — Finder 右键菜单管理工具
========================================

安装步骤：
  1. 将 ContextMenu.app 拖入 /Applications 文件夹
  2. 首次打开：右键点击 ContextMenu.app → 选择"打开"
     （弹出安全提示时点"打开"确认）
  3. 启用扩展：系统设置 → 通用 → 登录项与扩展 → Finder 扩展
     找到 ContextMenu 并开启
  4. 重启 Finder：按住 Option 键右键点击 Dock 上的 Finder 图标 → 重新开启
     或终端执行：killall Finder

使用说明：
  - 启动 ContextMenu 后，左侧 5 个标签页分别管理不同类型的右键菜单
  - 新建文件：在 Finder 当前目录创建模板文件
  - 发送到：复制/移动文件到指定文件夹
  - 常用：预设操作（打开终端、复制路径等）
  - 快速操作：经典的 Automator 快捷操作
  - 主菜单：自定义 Shell 脚本，直接出现在一级右键菜单

问题排查：
  - 右键无菜单 → 检查扩展是否已启用（系统设置 → Finder 扩展）
  - 点击无反应 → 确保 ContextMenu.app 保持运行
README

# Copy README to staging
STAGING="$BUILD_DIR/dmg_staging"
rm -rf "$STAGING"
mkdir -p "$STAGING"
cp -R "$APP_BUNDLE" "$STAGING/"
cp "$BUILD_DIR/README.txt" "$STAGING/"
ln -s /Applications "$STAGING/Applications"

echo "=== 6. Create DMG ==="
rm -f "$DMG_PATH"
hdiutil create -volname "$APP_NAME" -srcfolder "$STAGING" \
  -ov -format UDZO "$DMG_PATH" 2>&1 | tail -1
codesign -s - "$DMG_PATH" 2>/dev/null || true
rm -rf "$STAGING"

echo ""
echo "=== Done ==="
echo "DMG: $DMG_PATH ($(du -h "$DMG_PATH" | cut -f1))"
