# SettingsShelf / 插件收纳 · 收纳改名与设置纯样式候选

独立 iOS 设置收纳插件，包标识 `com.haoge.settingsshelf`。仅注入 `com.apple.Preferences`；最低 iOS 15.0，主要待测环境为 iOS 16 / Roothide。**收纳功能安装后默认生效，没有收纳总开关；旧版保存的 enabled 值不再读取。新增「iOS 26 设置」仅控制设置外观，默认关闭。**设置首页只保留两个分类入口：

- **越狱插件**：使用用户提供的 `系统插件.png`。
- **应用软件**：使用用户提供的 `应用软件.png`。

两张图均缩至 **60×60 像素的 RGBA PNG**，保留透明边缘、移除图片附带元数据，并采用 PNG 压缩。以 `@2x` 资源在设置列表中按 30×30 pt 显示。

## 真正收纳与修复

- 将识别出的越狱插件设置、第三方应用设置从首页移入两个分类，系统设置仍在原位。
- 越狱插件列表移植原 TweaksHub 的 PreferenceLoader 流程：递归枚举 `/Library/PreferenceLoader/Preferences` 的 plist，检查外层 `filter`／`pl_filter` 与 entry 的 `pl_filter` CoreFoundation 版本范围，优先有效 `bundlePath`，否则查找越狱与系统 PreferenceBundles；只剔除插件自身。
- 将原始 entry 交给系统 Preferences 的真实 `SpecifiersFromPlist`，使用已核实的九参数 ABI：`input(items:[entry]), nil, 当前分类控制器, filename, NSBundle, nil, nil, 当前分类控制器, NSMutableArray *__strong *`。不改写第三方 target class／cellClass，保留 lazy-bundle，缺失 identifier 按原 label／文件名回退，缺失 name 使用文件名，最终按名称本地化不区分大小写排序并去重。
- 越狱插件分类不再依赖首页偶尔返回的部分列表；冷启动即可独立生成完整可发现的插件清单。完整扫描后允许新增、卸载与过滤变化更新；枚举或生成失败时不提交半成品。旧行只能回退给生成它的同一有效弱控制器，跨控制器失败返回空列表，避免已销毁 target；不持有控制器，不引入循环引用。
- 应用软件仍沿用原始首页 PSSpecifier、target、图标及跳转信息。同一个根控制器内合并实际观察到的第三方应用行，系统行只取当前快照；应用列表的部分返回不作为卸载证明。分类页通过主线程通知合并刷新，同 ID 的新对象仍会更新。
- 仅 Hook 设置根控制器；初始化列表时才修改数组，已加载页面通过 Preferences 原生连续移除／插入 API 更新，不对活表调用 `setSpecifiers:` 或 `reloadData`。
- 分类导航组固定放在 Apple ID／头像账户组下方、飞行模式／Wi-Fi 网络组上方；完整移动三项导航，兼容系统延迟插入及重复整理。
- 不提供独立状态面板；两个收纳入口始终启用。“越狱插件”分类底部提供“修改插件名称”和独立的“iOS 26 设置”外观开关。
- 只保留名称编辑及恢复默认名称；范围沿用原工程：越狱插件条目和“越狱插件”分类。应用软件条目及其分类名称不修改。
- 自定义仅对越狱插件入口和“越狱插件”分类生效；应用软件及其分类不展示自定义项，忽略旧应用映射，不删除用户存储。保留原 identifier、target、深链及 lazy-bundle；使用自家偏好域，不改写第三方 plist。
- 插件与应用沿用原图标。没有图片选择、导入、预览、解码、缓存、缩放或图标映射读取；两张默认分类 PNG 仍保留。
- 不包含原 TweaksHub 二进制；新增功能依据静态证据独立实现，不声称逐字节还原原版。
- 与 TweaksHub、Shuffle 等同类设置重排插件声明冲突。

## 精简范围与升级

维修/电池提示屏蔽、系统更新提示屏蔽及其 Hooks 已从源码删除，不是只隐藏开关。图标替换的文件选择器、图像网格、导入/删除文件、GIF 解码、缩放及缓存代码也已删除；两个 target 均不再链接 ImageIO，面板不再链接 UniformTypeIdentifiers。

包标识和偏好域仍为 `com.haoge.settingsshelf`，保留已有 `entryNames`。旧屏蔽开关和图标映射不会被读取；不删除用户历史配置或导入图片。替换旧版后完整退出并重新打开设置，以卸载旧进程中的 Hooks 和旧图标缓存。

## 新增：iOS 26 设置（纯样式）

入口：**设置 → 越狱插件 → 设置外观 → iOS 26 设置**。使用同一偏好域的 `ios26SettingsStyleEnabled`，缺键或类型异常按关闭处理。更改后需从后台彻底退出设置再打开；不主动结束进程，不要求注销或重启 backboardd。关闭时不安装本模块样式钩子，收纳和改名照常工作。

- 改动标准设置行的圆角、内边距与 52 pt 行高；原始高度超过 52 pt 的行不压缩，分段/滑条单元格与无障碍字号不调整行高。
- 离屏测高不要求 cell 已进入窗口，但必须由响应链、cell.target 或 specifier.target 确认属于 Preferences 列表控制器；未知归属保留原始结果。可见外观修改仍要求在窗。
- 返回按钮完全保留系统原样，不添加白色圆角底。分组背景以32pt为上限；所有已识别圆角的背景层（含多行首尾）均限制为 min(32pt, min(背景高度, 行高)/2)，52pt高度时最高26pt。保持从cell根节点到contentView内部的完整遍历，跳过小图标、文字和控件；保留系统原生cornerCurve、各角掩码和裁剪，不移动或加宽背景，复用时按当前高度重新计算。
- 保留顶部非交互渐变；在系统已采用分栏布局时调整侧栏卡片与搜索框，不强行让手机进入分栏。搜索框的尺寸缩放仅在识别出的侧栏内执行。
- 保留原生开关、滑条、图标、点击动作、路由与标识。不加入玻璃效果、Metal、自定义 CAFilter、private backdrop 或任何 backboardd／SpringBoard 注入。
- 是从 Liquid (Gl)ass 0.1.1-2b 样式部分适配的修改版，并非完整 SettingsControls，也不是苹果 iOS 26 原生设置。来源、固定提交和非商业许可见 `ThirdParty/Liquidass/NOTICE.md` 与同目录 `LICENSE`。

**本次基于已交付 5.2.0-24，用户截图反馈分组首尾外缘有小台阶。使用独立分支 `feature/ios26-group-edge-fit`，将半高限制扩展到所有被修改的背景层，并移除强制连续圆角曲线设置。截图不能证明底层根因，本修订仍待真机视觉确认。** 按用户偏好不追加本地编译或功能测试，保留既有 GitHub Actions 检查；最终链接与 deb 验收以云端记录为准。基于单 arm64e RootHide，不改 main，不创建 Release；行高、图标、文字、路由与其他功能保持不变。

## GitHub 云编译

本分支仅允许手动触发，默认 RootHide / 单 arm64e，不修改 main，也不自动发布 Release。

1. 运行源码正/反向检查：收纳和重命名必须存在，已删除能力不得回到生产源码或成包。
2. 保留分组、库存、冷启动、所有者失败回退、顶部和账户放置回归；增加直接编译生产名称模块的 Foundation 测试（覆盖名称修改/恢复、应用排除、目标/标识/原图标不变）。
3. 使用 macOS 15、Xcode、Theos 和目录名 iPhoneOS16.5.sdk 的 SDK 构建。SDK 实际版本以其 metadata 为准。
4. 版本为 `5.2.0-${{ github.run_number }}`；检查两个 thin 现代 arm64e Mach-O、代码签名页、偏好键、默认图标与 Preferences-only 过滤器。
5. 上传 deb、PackageVerification.json 和 SourceManifest.json 作为 Artifact，不创建 Release。

云构建和静态验包通过不等于真机功能验证。

## 本地 Theos 构建

```sh
sh build.sh roothide
# 或使用常规 rootless Theos
sh build.sh rootless
```

工程 SDK 固定 16.5、架构仅 arm64e（适配 iPhone 14 Pro Max 等 arm64e 系统设置进程）。旧 arm64 设备不适用。RootHide 使用官方 `jbroot()` API；不扫描随机根作为配置写入路径。

## 验证说明

`Validation/project_check.py` 是纯标准库静态检查；`Validation/verify_package.py` 检查真实 deb 的架构、CodeDirectory 哈希和图标。早期验证记录已移除，实际交付以本次云构建与验包报告为准。尚未安装/注入或执行真机功能测试。

## 主要源码

- `Hooks/HaogeSettingsShelfMain.xm`：加载收纳运行时，并按独立开关启动纯样式模块。
- `Sources/HaogeSettingsShelfIOS26Style.m`／`HaogeSettingsShelfIOS26StylePolicy.h`：Preferences-only 样式与几何策略。
- `Sources/HaogeSettingsShelfRuntime.m`：动态 Hook、保留真实数组、兼容延迟插入、分类导航和前台刷新。
- `Sources/HaogeSettingsShelfGrouping.m`：可独立测试的分桶、重复刷新与原对象保留逻辑。
- `HaogeSettingsShelfPrefs/HaogeSettingsShelfCategoryListController.m`：两个原生设置分类页。
- `HaogeSettingsShelfPrefs/HaogeSettingsShelfCustomizationController.m`：仅插件名称编辑与恢复默认名称。
- `Sources/HaogeSettingsShelfPaths.h`：官方 scheme 资源路径。
