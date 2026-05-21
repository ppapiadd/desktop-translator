#!/bin/bash
set -e

APP_NAME="桌面翻译器"
BUNDLE="${APP_NAME}.app"

echo "▶ 正在构建 ${APP_NAME}..."

# Clean previous build
rm -rf "$BUNDLE"
mkdir -p "$BUNDLE/Contents/MacOS"
mkdir -p "$BUNDLE/Contents/Resources"

# Copy Info.plist
cp Info.plist "$BUNDLE/Contents/"

# Compile all Swift sources
swiftc \
    Sources/main.swift \
    Sources/AppDelegate.swift \
    Sources/MenuBarController.swift \
    Sources/TranslationPanel.swift \
    Sources/OllamaService.swift \
    Sources/SelectionMonitor.swift \
    Sources/WindowReader.swift \
    Sources/DebugLog.swift \
    Sources/HotkeyManager.swift \
    Sources/OCRService.swift \
    -framework Cocoa \
    -framework ApplicationServices \
    -framework Vision \
    -O \
    -o "$BUNDLE/Contents/MacOS/$APP_NAME"

# Ad-hoc code sign (required for Accessibility permissions)
codesign --sign - --force --deep "$BUNDLE"

echo ""
echo "✅ 构建成功：${BUNDLE}"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "首次运行步骤："
echo "1. open \"${BUNDLE}\""
echo "2. 如提示「无法打开」→ 右键点击 → 打开 → 打开"
echo "3. 系统设置 → 隐私与安全性 → 辅助功能 → 添加本应用并开启"
echo "4. 重启应用，菜单栏出现「译」图标即可使用"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
