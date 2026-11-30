#import "HaogeSettingsShelfCustomizationController.h"
#import "../Sources/HaogeSettingsShelfPreferences.h"
#import <Preferences/PSSpecifier.h>
#import <UIKit/UIKit.h>
#import <dlfcn.h>

static NSArray *haoge_settingsshelf_customizationEntriesFromRuntime(void) {
    NSArray *(*provider)(void) = (NSArray *(*)(void))dlsym(RTLD_DEFAULT, "haoge_settingsshelf_customizationEntries");
    id value = provider ? provider() : nil;
    return [value isKindOfClass:NSArray.class] ? value : @[];
}
static NSString *haoge_settingsshelf_customName(NSString *identifier, NSString *fallback) {
    NSString *(*function)(NSString *, NSString *) = (NSString *(*)(NSString *, NSString *))dlsym(RTLD_DEFAULT, "haoge_settingsshelf_displayName");
    return function ? function(identifier, fallback) : fallback;
}
static void haoge_settingsshelf_postPreferenceChange(void) {
    [[NSNotificationCenter defaultCenter] postNotificationName:HAOGE_SETTINGSSHELF_PREFERENCES_CHANGED_NOTIFICATION object:nil];
    [[NSNotificationCenter defaultCenter] postNotificationName:HAOGE_SETTINGSSHELF_REGROUP_NOTIFICATION object:nil];
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
        (__bridge CFStringRef)HAOGE_SETTINGSSHELF_PREFERENCES_CHANGED_NOTIFICATION, NULL, NULL, true);
}
static BOOL haoge_settingsshelf_customizationIdentifierAllowed(NSString *identifier) {
    BOOL (*function)(NSString *) = (BOOL (*)(NSString *))dlsym(RTLD_DEFAULT, "haoge_settingsshelf_canCustomizeIdentifier");
    return function && function(identifier);
}
static BOOL haoge_settingsshelf_storeDictionaryValue(NSString *dictionaryKey, NSString *entryKey, id value) {
    if (!haoge_settingsshelf_customizationIdentifierAllowed(entryKey)) return NO;
    id old = haoge_settingsshelf_preferenceValue(dictionaryKey);
    NSMutableDictionary *dictionary = [old isKindOfClass:NSDictionary.class] ? [old mutableCopy] : [NSMutableDictionary dictionary];
    if (value) dictionary[entryKey] = value; else [dictionary removeObjectForKey:entryKey];
    return haoge_settingsshelf_setPreferenceValue(dictionaryKey, dictionary);
}
static void haoge_settingsshelf_showSaveError(UIViewController *controller) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"保存失败" message:@"偏好设置未能同步。更改未确认保存，请重试。" preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
    [controller presentViewController:alert animated:YES completion:nil];
}

@implementation HaogeSettingsShelfCustomizationListController
- (NSMutableArray *)specifiers {
    if (!_specifiers) {
        NSMutableArray *rows = [NSMutableArray arrayWithObject:[PSSpecifier groupSpecifierWithName:@"选择要修改名称的插件"]];
        for (NSDictionary *entry in haoge_settingsshelf_customizationEntriesFromRuntime()) {
            NSString *identifier = entry[@"identifier"];
            NSString *fallback = entry[@"fallbackName"] ?: entry[@"name"] ?: identifier;
            if (![identifier isKindOfClass:NSString.class] || identifier.length == 0 ||
                !haoge_settingsshelf_customizationIdentifierAllowed(identifier)) continue;
            NSString *name = haoge_settingsshelf_customName(identifier, fallback);
            PSSpecifier *row = [PSSpecifier preferenceSpecifierNamed:name target:nil set:nil get:nil
                detail:HaogeSettingsShelfCustomizationDetailController.class cell:PSLinkCell edit:nil];
            [row setProperty:identifier forKey:@"HaogeSettingsShelfCustomizationIdentifier"];
            [row setProperty:fallback forKey:@"HaogeSettingsShelfCustomizationFallbackName"];
            UIImage *icon = entry[@"iconImage"];
            if ([icon isKindOfClass:UIImage.class]) [row setProperty:icon forKey:@"iconImage"];
            [rows addObject:row];
        }
        if (rows.count == 1) {
            PSSpecifier *empty = [PSSpecifier groupSpecifierWithName:nil];
            [empty setProperty:@"等待插件收纳分类加载后，可在此修改越狱插件入口及“越狱插件”分类的名称。" forKey:@"footerText"];
            [rows addObject:empty];
        }
        _specifiers = rows;
    }
    return _specifiers;
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    _specifiers = nil;
    [self reloadSpecifiers];
}
@end

@implementation HaogeSettingsShelfCustomizationDetailController
- (NSString *)haoge_settingsshelf_identifier {
    return [self.specifier propertyForKey:@"HaogeSettingsShelfCustomizationIdentifier"];
}
- (NSString *)haoge_settingsshelf_fallbackName {
    return [self.specifier propertyForKey:@"HaogeSettingsShelfCustomizationFallbackName"] ?: self.haoge_settingsshelf_identifier;
}
- (NSString *)haoge_settingsshelf_getName:(PSSpecifier *)specifier {
    return haoge_settingsshelf_customName(self.haoge_settingsshelf_identifier, self.haoge_settingsshelf_fallbackName);
}
- (void)haoge_settingsshelf_setName:(id)value specifier:(PSSpecifier *)specifier {
    NSString *trimmed = [value isKindOfClass:NSString.class] ? [value stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet] : @"";
    NSString *identifier = self.haoge_settingsshelf_identifier;
    NSString *fallback = self.haoge_settingsshelf_fallbackName;
    id oldValue = haoge_settingsshelf_preferenceValue(@"entryNames");
    NSString *oldName = [oldValue isKindOfClass:NSDictionary.class] ? oldValue[identifier] : nil;
    BOOL ok = haoge_settingsshelf_storeDictionaryValue(@"entryNames", identifier, trimmed.length ? trimmed : nil);
    if (!ok) {
        haoge_settingsshelf_showSaveError(self);
        [self reloadSpecifier:specifier];
        return;
    }
    haoge_settingsshelf_postPreferenceChange();
    self.title = @"插件名称";
    if (oldName && ![oldName isEqualToString:trimmed]) [self reloadSpecifiers];
    (void)fallback;
}
- (void)haoge_settingsshelf_resetCustomization {
    if (!haoge_settingsshelf_storeDictionaryValue(@"entryNames", self.haoge_settingsshelf_identifier, nil)) {
        haoge_settingsshelf_showSaveError(self);
        return;
    }
    haoge_settingsshelf_postPreferenceChange();
    [self reloadSpecifiers];
}
- (NSMutableArray *)specifiers {
    if (!_specifiers) {
        NSMutableArray *rows = [NSMutableArray array];
        [rows addObject:[PSSpecifier groupSpecifierWithName:@"插件名称"]];
        PSSpecifier *name = [PSSpecifier preferenceSpecifierNamed:@"显示名称" target:self
            set:@selector(haoge_settingsshelf_setName:specifier:) get:@selector(haoge_settingsshelf_getName:)
            detail:nil cell:PSEditTextCell edit:nil];
        [name setProperty:@"HaogeSettingsShelfDisplayName" forKey:@"key"];
        [rows addObject:name];
        PSSpecifier *reset = [PSSpecifier preferenceSpecifierNamed:@"恢复默认名称" target:self set:nil get:nil detail:nil cell:PSButtonCell edit:nil];
        [reset setButtonAction:@selector(haoge_settingsshelf_resetCustomization)];
        [rows addObject:reset];
        _specifiers = rows;
    }
    return _specifiers;
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.title = @"插件名称";
    _specifiers = nil;
    [self reloadSpecifiers];
}
@end
