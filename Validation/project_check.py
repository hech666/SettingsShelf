#!/usr/bin/env python3
from pathlib import Path
import json, plistlib, struct, subprocess, sys
root=Path(__file__).resolve().parents[1]
for p in root.rglob('*.plist'):
    if any(x in p.parts for x in ('.theos','packages')): continue
    plistlib.loads(p.read_bytes())
control=(root/'control').read_text()
assert 'Package: com.haoge.settingsshelf' in control
assert 'com.axs.tweakshub' in control
assert 'Bundles' in plistlib.loads((root/'HaogeSettingsShelf.plist').read_bytes())['Filter']
assert 'com.apple.Preferences' in plistlib.loads((root/'HaogeSettingsShelf.plist').read_bytes())['Filter']['Bundles']
runtime=(root/'Sources/HaogeSettingsShelfRuntime.m').read_text()
category=(root/'HaogeSettingsShelfPrefs/HaogeSettingsShelfCategoryListController.m').read_text()
assert 'HaogeSettingsShelfCategoryListController' in runtime
assert 'haoge_settingsshelf_snapshot' in category and 'dlsym' in category
assert 'AppBundleID' in (root/'Sources/HaogeSettingsShelfGrouping.m').read_text()
assert not (root/'Sources/HaogeSettingsShelfConfig.m').exists()
prefs='\n'.join(p.read_text() for p in (root/'HaogeSettingsShelfPrefs').glob('*.m'))
assert '修改插件名称' in prefs and '恢复默认名称' in prefs
assert '@"entryNames"' in prefs
production='\n'.join(p.read_text() for folder in ('Sources','Hooks','Headers','HaogeSettingsShelfPrefs') for p in (root/folder).rglob('*') if p.suffix in ('.h','.m','.xm','.mk') or p.name=='Makefile')
for removed in ('entryIcons','suppressBatteryServiceWarnings','suppressSoftwareUpdatePrompt','installGuards','guardRootRows','customIcon','ImageGrid','ImageCell','UIDocumentPicker','CGImageSource','ImageIO','UniformTypeIdentifiers','invalidateCustomization'):
    assert removed not in production, ('removed feature remains',removed)
for removed_file in ('Sources/HaogeSettingsShelfGuards.m','Sources/HaogeSettingsShelfGuards.h','Sources/HaogeSettingsShelfIconGeometry.h'):
    assert not (root/removed_file).exists(), removed_file
assert '@"enabled"' not in prefs
assert 'return desired;' in runtime
assert 'haoge_settingsshelf_applyCustomization' in runtime
assert 'enabled:YES' in runtime
assert '[live setArray:result]' in runtime
assert '[controller setSpecifiers:' not in runtime
assert 'reloadData' not in runtime and 'reloadData' not in category
assert 'setSpecifiers:' not in category
assert runtime.index('haoge_settingsshelf_captureRows(controller, rows);') < runtime.index('if (haoge_settingsshelf_busy) return rows;')
assert 'HAOGE_SETTINGSSHELF_SNAPSHOT_CHANGED_NOTIFICATION' in runtime and 'HAOGE_SETTINGSSHELF_SNAPSHOT_CHANGED_NOTIFICATION' in category
assert 'if (!_haoge_settingsshelf_visible) return;' in category
assert 'haoge_settingsshelf_sameRows(_haoge_settingsshelf_renderedItems, items)' in category
assert 'haoge_settingsshelf_isRoot(controller)' in runtime
assert 'removeContiguousSpecifiers:run animated:NO' in runtime
assert 'insertContiguousSpecifiers:navigation atIndex:insertionIndex animated:NO' in runtime
assert 'haoge_settingsshelf_navigationInsertionIndex([root specifiers])' in runtime
assert 'haoge_settingsshelf_rootRemovalRanges' in runtime
assert 'addSpecifiersFromArray:missingNavigation' not in runtime
grouping=(root/'Sources/HaogeSettingsShelfGrouping.m').read_text()
assert 'haoge_settingsshelf_navigationInsertionIndex(kept)' in grouping
assert 'haoge_settingsshelf_isSelfEntry(entry)' in grouping
assert not list((root/'layout').rglob('*.plist'))
assert not (root/'HaogeSettingsShelfPrefs/HaogeSettingsShelfRootListController.m').exists()
custom=(root/'Sources/HaogeSettingsShelfCustomization.m').read_text()
assert '@[@"navigation", @"tweaks", @"apps"]' not in custom
assert 'haoge_settingsshelf_scopedDisplayName' in custom
assert 'forKey:@"iconImage"' not in custom
assert 'setName:' in custom and 'forKey:@"label"' in custom
assert 'if (!apps) haoge_settingsshelf_categoryApply(entry)' in category
assert 'for (id row in state.haoge_settingsshelf_apps)' not in runtime
assert 'if ([controller isViewLoaded]) { haoge_settingsshelf_schedule(controller); return rows; }' in runtime
assert '_insertContiguousSpecifiers:atIndex:animated:' in runtime
# Preserve system insertion arguments, then reconcile through PSListController APIs.
assert 'original)(controller, insertSelector, rows, index, animated);' in runtime
assert 'MAX(0, MIN(index' not in runtime
assert 'haoge_settingsshelf_schedule(controller);' in runtime
assert 'PREFERENCES' not in (root/'Makefile').read_text()
assert (root/'.github/workflows/build.yml').is_file()
assert 'Name: 插件收纳' in control
assert json.loads((root/'tweak.json').read_text())['display_name']=='插件收纳'
hook=runtime
assert '@"越狱插件"' in hook and '@"应用软件"' in hook
assert '@"应用设置"' not in hook
for filename in ('HaogeSettingsShelfApps@2x.png','HaogeSettingsShelfTweaks@2x.png'):
    data=(root/'HaogeSettingsShelfPrefs/Resources'/filename).read_bytes()
    assert data[:8]==b'\x89PNG\r\n\x1a\n'
    assert struct.unpack_from('>II',data,16)==(60,60)
    assert filename in hook
shared_build=(root/'HaogeSettingsShelfBuild.mk').read_text()
assert [line.strip() for line in shared_build.splitlines() if line.strip().startswith('ARCHS')] == ['ARCHS = arm64e']
assert not any(line.strip().startswith('ARCHS') for line in (root/'Makefile').read_text().splitlines())
assert not any(line.strip().startswith('ARCHS') for line in (root/'HaogeSettingsShelfPrefs/Makefile').read_text().splitlines())
assert 'include HaogeSettingsShelfBuild.mk' in (root/'Makefile').read_text()
assert 'include ../HaogeSettingsShelfBuild.mk' in (root/'HaogeSettingsShelfPrefs/Makefile').read_text()
# PreferenceLoader inventory is independent of root partial-list observations.
inventory=(root/'Sources/HaogeSettingsShelfInventory.m').read_text()
assert 'haoge_settingsshelf_tweakInventoryForController' in runtime and 'haoge_settingsshelf_tweakInventoryForController' in category
assert '[self haoge_settingsshelf_categoryItems]' in category
assert '/Library/PreferenceLoader/Preferences' in runtime
assert '/Library/PreferenceBundles' in runtime and '/System/Library/PreferenceBundles' in runtime
assert 'enumeratorAtURL:rootURL' in inventory
assert 'CoreFoundationVersion' in inventory and 'current < upper' in inventory
assert 'source[@"filter"] ?: source[@"pl_filter"]' in inventory
assert 'entry[@"pl_filter"]' in inventory
assert 'HaogeSettingsShelfPrefs.bundle' in inventory
assert 'localizedCaseInsensitiveCompare' in inventory
assert 'SpecifiersFromPlist' in runtime and 'NSMutableArray *__strong *' in runtime
assert 'generate(input, nil, controller, filename, bundle, nil, nil, controller, &retained)' in runtime
assert '@{@"items":@[item]}' in runtime
assert 'forKey:PSLazilyLoadedBundleKey' in runtime
assert '[item removeObjectForKey:' not in runtime and '[item setObject:' not in runtime
assert 'haoge_settingsshelf_inventoryRowsForOwner' in runtime
assert 'owner && owner == requester' in inventory
assert 'if (![NSThread isMainThread] || !controller) return @[];' in runtime
assert 'return haoge_settingsshelf_inventoryRows ?: @[]' not in runtime
assert 'haoge_settingsshelf_inventoryRowsDescriptors isEqualToArray:' in runtime
assert 'haoge_settingsshelf_inventoryController = nil' not in runtime
assert 'HaogeSettingsShelfInventoryRetainedKey' not in runtime
workflow=(root/'.github/workflows/build.yml').read_text()
for regression in ('InventoryTests.m','GroupingTests.m','TopPlacementTests.m','NameTests.m','AccountPlacementTests.m','CustomizationScopeTests.m'):
    assert regression in workflow, regression
assert 'Publish verified package' not in workflow and 'action-gh-release' not in workflow
# Style-only candidate: no renderer target and no replacement of native controls.
style=(root/'Sources/HaogeSettingsShelfIOS26Style.m').read_text()
style_header=(root/'Sources/HaogeSettingsShelfIOS26Style.h').read_text()
assert 'haoge_settingsshelf_startIOS26Style();' in (root/'Hooks/HaogeSettingsShelfMain.xm').read_text()
assert '@"ios26SettingsStyleEnabled"' in style_header
assert 'haoge_settingsshelf_setPreferenceValue(HAOGE_SETTINGSSHELF_IOS26_STYLE_KEY' in category
assert '[style setProperty:@NO forKey:@"default"]' in category
assert style.count('haoge_settingsshelf_preferenceValue(')==1
assert 'if (!haoge_settingsshelf_ios26Active) return;' in style
assert 'com.apple.Preferences' in style
measurement=style.split('static BOOL haoge_settingsshelf_ios26MeasurementCell(',1)[1].split('\n}',1)[0]
assert '.window' not in measurement
assert 'cell.target' in measurement and 'specifier.target' in measurement
assert 'haoge_settingsshelf_ios26SettingsResponder(view)' in measurement
assert 'if (haoge_settingsshelf_ios26MeasurementCell(cell))' in style
assert 'return haoge_settingsshelf_ios26Active && view.window &&' in style
for forbidden in ('CAFilter','CABackdrop','Metal','backboardd','addTarget:','setTarget:','setAction:'):
    assert forbidden not in style, ('renderer or action replacement in style module',forbidden)
for removed_navigation in ('haoge_settingsshelf_ios26Navigation', 'haoge_settingsshelf_ios26HasBackMask', '@"UINavigationBar"', '_UIButtonBarButton'):
    assert removed_navigation not in style, ('back-button decoration remains', removed_navigation)
background=style.split('static void haoge_settingsshelf_ios26RoundCellTree(',1)[1].split('static void haoge_settingsshelf_ios26Cell(',1)[0]
content=style.split('static BOOL haoge_settingsshelf_ios26BackgroundContent(',1)[1].split('static void haoge_settingsshelf_ios26RoundCellTree(',1)[0]
assert 'NSMutableArray<UIView *> *stack = [NSMutableArray arrayWithObject:cell]' in background
assert '[stack addObjectsFromArray:view.subviews]' in background
assert 'haoge_settingsshelf_ios26BackgroundContent(view, minimumBackgroundWidth)' in background
assert 'view == cell.contentView' not in background
assert 'UIImageView.class' in content and 'UIControl.class' in content
assert 'UILabel.class' in content and 'UITextView.class' in content
assert 'maskedCorners =' not in background and 'masksToBounds =' not in background
assert 'haoge_settingsshelf_ios26RowCorner(layer.cornerRadius, height, previouslyStyled)' in background
assert 'HaogeSettingsShelfIOS26RowRadiusKey' in background
assert 'MIN(CGRectGetHeight(view.bounds), CGRectGetHeight(cell.bounds))' in background
assert 'cornerCurve =' not in background and 'singleRow' not in background
for geometry_write in ('.frame =', '.bounds =', '.mask ='):
    assert geometry_write not in background, ('background geometry rewrite', geometry_write)
policy=(root/'Sources/HaogeSettingsShelfIOS26StylePolicy.h').read_text()
row_corner=policy.split('static inline double haoge_settingsshelf_ios26RowCorner(',1)[1].split('static inline bool haoge_settingsshelf_ios26CanInset(',1)[0]
assert 'return fmin(radius, height * 0.5);' in row_corner
assert 'QuartzCore' in (root/'Makefile').read_text()
assert 'IOS26StylePolicyTests.c' in workflow
for filename in ('LICENSE','NOTICE.md'):
    source=root/'ThirdParty/Liquidass'/filename
    installed=root/'layout/usr/share/doc/com.haoge.settingsshelf'/('liquidass-'+filename)
    assert source.is_file() and installed.read_bytes()==source.read_bytes(), filename
subprocess.run(['sh','-n',str(root/'build.sh')],check=True)
print(json.dumps({'plists':'all valid','package':'com.haoge.settingsshelf','filter':['com.apple.Preferences'],'always_on':True,'legacy_switch_ignored':True,'grouping_model':'present','delayed_insertion_hook':'present','navigation':'between account and connectivity','live_table_updates':'native remove/insert only','initial_array_transform':'before view loaded only','shell_build_script':'syntax-ok','theos_link_or_package_build':False},indent=2))
