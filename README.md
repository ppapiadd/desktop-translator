# 🌐 桌面翻译器 (Desktop Translator)

一个常驻 macOS 菜单栏的小工具，用**快捷键触发翻译**。选中英文、截图识别、一键翻译，所有翻译在本地完成，不联网、不上传。

**核心特性：**
- ⌘⇧D 翻译选中文字或剪贴板内容
- ⌘⇧A 截图识别翻译（用 OCR）
- 自动识别单词 / 句子，词典 vs 翻译不同展示
- 流式输出，首字秒出，无需等待
- 翻译历史回看，内存存储，无隐私泄露
- 完全离线，基于 Ollama 本地运行

---

## 📋 功能详解

### 1️⃣ 快捷键翻译 (`⌘⇧D`)

**场景：** 在浏览器、PDF、邮件、笔记中读到英文

**操作：**
1. 选中或复制要翻译的英文
2. 按 `⌘⇧D`
3. 右下方浮出翻译（约 1-2 秒）

**自动判断：**
- **1-3 个单词** → 词典模式：显示音标 `/[phonetic]/` + 词性 + 含义 + 2 条例句
- **句子/段落** → 翻译模式：返回完整中文翻译
- 中文输入 → 不触发（避免误操作）

**流式显示：** 翻译边生成边显示，第一个字会很快出现（不用等所有字生成完）

### 2️⃣ 截图翻译 (`⌘⇧A`)

**场景：** 菜单、按钮、设置项、视频字幕、PDF 扫描件（任何无法选中的文字）

**操作：**
1. 按 `⌘⇧A`
2. 拖框选择屏幕上的区域
3. 松开鼠标，自动 OCR 识别并翻译

**技术细节：** 用 Apple Vision 框架本地识别英文，然后翻译，完全不上传

### 3️⃣ 自动翻译（可选开关）

**默认关闭** → 菜单栏点「译」→「自动翻译选中文字」打开

打开后，在其他应用里复制英文（`⌘C`）会自动弹出翻译，但**有 1.5 秒延迟**来避免误触发。

### 4️⃣ 翻译历史

浮窗顶部的 🕒 按钮点开可查看最近 20 条翻译记录，点一条可重新展示。

---

## 🚀 安装使用

### 前置条件

- **Mac** (Intel / Apple Silicon，Big Sur 13.0+)
- **Ollama** 本地 AI 模型运行环境（免费）
- **qwen3:14b** 模型（约 9GB）或 **qwen3:4b**（约 4GB，推荐配置低的 Mac）

### Step 1: 安装 Ollama

1. 访问 [https://ollama.com](https://ollama.com) 下载 macOS 版本
2. 拖进 Applications 文件夹
3. 双击打开，菜单栏会出现羊驼图标

### Step 2: 下载翻译模型

打开**终端**（⌘空格 搜「Terminal」），运行：

```bash
ollama pull qwen3:14b
```

> **机器配置弱？** 换成 `ollama pull qwen3:4b`（4GB 模型，更快）
>
> 模型下载完后，在项目 `Sources/OllamaService.swift` 改第 2 行：
> ```swift
> var model = "qwen3:4b"  // 改成这个
> ```
> 再重新构建即可。

### Step 3: 构建翻译器

```bash
cd 桌面翻译器
bash build.sh
```

看到 `✅ 构建成功：桌面翻译器.app` 就完成了。

### Step 4: 启动并授权

**首次启动：**
```bash
open 桌面翻译器.app
```

弹窗提示「无法验证开发者」→ 右键点击 app → 选「打开」→ 再点「打开」

**授权辅助功能**（这样才能读取其他应用中选中的文字）：
1. 应用会弹出权限请求，点「打开系统偏好设置」
2. 或手动进：**系统设置 → 隐私与安全性 → 辅助功能** → 找到「桌面翻译器」打开
3. 退出应用，再次打开 app

**授权屏幕录制**（OCR 截图需要）：
- 同上，在 **系统设置 → 隐私与安全性 → 屏幕录制** 里加上本应用

✅ 菜单栏会出现「译」图标，代表成功

---

## 📖 使用示例

### 例 1：翻译英文句子

1. 在浏览器读文章，看到 *"The quick brown fox jumps over the lazy dog"*
2. 选中这句话
3. 按 `⌘⇧D`
4. 浮窗弹出：**快速的棕色狐狸跳过懒狗**（流式显示）

### 例 2：查询单词

1. 看到陌生单词 *"serendipity"*
2. 选中或复制它
3. 按 `⌘⇧D`
4. 词典面板弹出：
   ```
   serendipity
   /ˌserənˈdɪpɪti/
   noun  意外的幸运发现
   例: Meeting her by serendipity changed my life.
   例: It was pure serendipity that we found this place.
   ```

### 例 3：截图翻译菜单

1. 在日文软件中，不知道菜单是啥意思
2. 按 `⌘⇧A`
3. 拖框选择菜单区域
4. 自动识别和翻译

---

## 🎛️ 常见问题

### Q1：「无法连接 Ollama」错误

**原因：** Ollama 服务没启动

**解决：** 在 Applications 打开 Ollama.app（菜单栏保持运行），或终端运行：
```bash
ollama serve
```

### Q2：第一次翻译很慢（5+ 秒）

**原因：** 正常的。第一次 Ollama 要把 14GB 模型从磁盘加载到内存，后续会很快

**优化：** 
- 改小模型 qwen3:4b（4GB，更快）
- 给 Mac 更多内存空间
- 运行在 SSD 而不是外置硬盘

### Q3：快捷键没反应

**检查清单：**
1. 菜单栏「译」图标还在吗？（应用还活着吗）
2. **系统设置 → 隐私与安全性 → 辅助功能** 里「桌面翻译器」开关打开了吗？
3. 按 `⌘⇧D` 时，剪贴板有内容吗？（试试 ⌘C 复制一些文字再试）
4. 某些应用（如 VS Code）可能拦截了全局快捷键，换个应用试试

### Q4：OCR 截图没识别到文字

**原因：** 
- 图片文字太小或模糊
- 识别的不是英文（目前只支持英文）
- 屏幕录制权限没给

**解决：**
- **系统设置 → 隐私与安全性 → 屏幕录制** 确保本应用开启
- 对着清晰的英文文字截图

### Q5：翻译准确度一般般

**原因：** qwen3:14b 模型虽然不错，但不如云端 API

**改进：**
- 试试修改 prompt（在 `Sources/OllamaService.swift` 里的 `let prompt =` 部分）
- 换更大的模型（如 `qwen3:32b`，需要 32GB+ 内存）
- 或自己测试其他开源模型（Ollama 里有几百个）

### Q6：怎么卸载

1. 菜单栏「译」→「退出翻译器」
2. 删掉整个 `桌面翻译器.app` 和项目文件夹
3. （可选）**系统设置 → 隐私与安全性** 里移除本应用的权限

---

## 🔧 自定义配置

### 改翻译模型

编辑 `Sources/OllamaService.swift`：
```swift
var model = "qwen3:14b"  // 改成任何 Ollama 里有的模型
```
然后 `bash build.sh` 重新构建。

### 改快捷键

编辑 `Sources/HotkeyManager.swift`，改这两行的 `keyCode`：
```swift
if event.keyCode == 2 ...   // 2 是 D 键，改成其他数字改快捷键
if event.keyCode == 0 ...   // 0 是 A 键
```

[Mac 键盘 keyCode 对应表](https://eastmanreference.com/complete-list-of-applescript-key-codes/)

### 改翻译提示词

编辑 `Sources/OllamaService.swift`，修改 `let prompt =` 部分：
```swift
let prompt = """
你的自定义指令，比如翻译成某种方言、某种术语等
\(text)
"""
```

---

## 📂 项目结构

```
桌面翻译器/
├── Sources/
│   ├── main.swift              # 应用入口
│   ├── AppDelegate.swift       # 生命周期 & 核心逻辑
│   ├── MenuBarController.swift # 菜单栏 UI
│   ├── TranslationPanel.swift  # 翻译浮窗 UI（SwiftUI）
│   ├── HotkeyManager.swift     # 全局快捷键管理
│   ├── OllamaService.swift     # Ollama HTTP 客户端，流式 + 词典
│   ├── OCRService.swift        # 截图 OCR（Vision 框架）
│   ├── SelectionMonitor.swift  # 选中文字监听（可选自动翻译）
│   ├── WindowReader.swift      # 读应用 UI（备用）
│   └── DebugLog.swift          # 调试日志（默认关闭）
├── Info.plist                  # 应用元数据 & 权限说明
├── build.sh                    # 构建脚本
├── .gitignore                  # Git 忽略规则
└── README.md                   # 本文件

桌面翻译器.app/                 # 构建产物（git 忽略）
```

---

## 🔐 隐私 & 安全

- ✅ **完全离线** — 所有翻译在本地 Ollama 完成，不连网络
- ✅ **不保存记录** — 翻译历史只存在内存，重启应用清空
- ✅ **无用户追踪** — 没有任何分析、埋点、收集数据
- ✅ **开源可审计** — 所有源码可见，没有黑盒

> ⚠️ **OCR 截图说明：** 截图会临时保存在 `/tmp/ocr_screenshot.png`，经 Vision 框架识别后立即删除。Apple Vision 是本地处理，不上传到 Apple 服务器。

---

## 📝 开发信息

**开发语言：** Swift + SwiftUI (macOS)  
**最低系统：** Big Sur 13.0  
**构建工具：** swiftc（Apple Command Line Tools）

**依赖框架：**
- Cocoa（UI 和系统集成）
- SwiftUI（浮窗 UI）
- Vision（OCR）
- ApplicationServices（辅助功能 API）

**代码风格：** 简洁、功能优先，无过度设计

---

## 🤝 分享给朋友（Git）

### 推送到 GitHub

**第一次：**
```bash
cd 桌面翻译器
git remote add origin https://github.com/你的用户名/desktop-translator.git
git branch -M main
git push -u origin main
```

**后续更新：**
```bash
git add .
git commit -m "feat: 改进 XYZ"
git push
```

### 朋友使用

```bash
git clone https://github.com/你的用户名/desktop-translator.git
cd desktop-translator

# 1. 装 Ollama 和模型（同前）
ollama pull qwen3:14b

# 2. 构建
bash build.sh

# 3. 启动
open 桌面翻译器.app
```

---

## 📄 许可证

MIT License - 自用、修改、分享都没问题。

---

## 💬 遇到问题？

1. 看一遍上面的**常见问题**部分
2. 启用调试日志（`Sources/DebugLog.swift` 改 `enabled = true`），重新构建，查看 `/tmp/desktop-translator.log`
3. 检查 Ollama 日志：`tail -f ~/.ollama/logs/server.log`

祝你使用愉快！🎉
