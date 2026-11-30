#import "NameTestSupport.h"
#import "HaogeSettingsShelfCustomization.h"

static NSDictionary *haoge_settingsshelf_testSnapshot;
static id haoge_settingsshelf_testNames;
static NSUInteger haoge_settingsshelf_testAssertions;
#define VERIFY(...) do { ++haoge_settingsshelf_testAssertions; if (!(__VA_ARGS__)) { NSLog(@"FAILED line %d: %s", __LINE__, #__VA_ARGS__); return 1; } } while (0)
NSDictionary *haoge_settingsshelf_snapshot(void) { return haoge_settingsshelf_testSnapshot ?: @{}; }
id haoge_settingsshelf_preferenceValue(NSString *key) {
    // A production read of anything other than names is a test failure.
    NSCAssert([key isEqualToString:@"entryNames"], @"unexpected preference key %@", key);
    return haoge_settingsshelf_testNames;
}
@implementation PSSpecifier
- (instancetype)init {
    if ((self = [super init])) { _haoge_settingsshelf_properties = [NSMutableDictionary dictionary]; _cellType = 1; }
    return self;
}
- (id)propertyForKey:(NSString *)key { return self.haoge_settingsshelf_properties[key]; }
- (void)setProperty:(id)value forKey:(NSString *)key {
    if ([key isEqualToString:@"iconImage"]) ++self.haoge_settingsshelf_iconWrites;
    if (value) self.haoge_settingsshelf_properties[key] = value;
    else [self.haoge_settingsshelf_properties removeObjectForKey:key];
}
@end
static PSSpecifier *haoge_settingsshelf_testRow(NSString *identifier, NSString *name, BOOL apps) {
    PSSpecifier *row = [PSSpecifier new]; row.identifier = identifier; row.name = name;
    if (name) row.haoge_settingsshelf_properties[@"label"] = name;
    row.haoge_settingsshelf_properties[@"iconImage"] = [NSObject new];
    row.haoge_settingsshelf_properties[@"target"] = [NSObject new];
    row.haoge_settingsshelf_properties[@"detail"] = @"OriginalThirdPartyController";
    row.haoge_settingsshelf_properties[@"lazy-bundle"] = @"/Library/PreferenceBundles/Original.bundle";
    if (apps) row.haoge_settingsshelf_properties[@"AppBundleID"] = identifier;
    return row;
}
int main(void) { @autoreleasepool {
    PSSpecifier *tweak = haoge_settingsshelf_testRow(@"com.example.tweak", @"Original", NO);
    PSSpecifier *app = haoge_settingsshelf_testRow(@"com.example.app", @"Application", YES);
    PSSpecifier *category = haoge_settingsshelf_testRow(@"com.haoge.settingsshelf.category.tweaks", @"越狱插件", NO);
    PSSpecifier *appsCategory = haoge_settingsshelf_testRow(@"com.haoge.settingsshelf.category.apps", @"应用软件", NO);
    PSSpecifier *group = haoge_settingsshelf_testRow(@"test.group", @"Group", NO); group.cellType = 0;
    haoge_settingsshelf_testSnapshot = @{@"tweaks":@[tweak,group], @"apps":@[app], @"navigation":@[category,appsCategory]};
    haoge_settingsshelf_testNames = @{tweak.identifier:@"Renamed", app.identifier:@"Must not apply", category.identifier:@"我的插件", appsCategory.identifier:@"Must not apply"};
    NSDictionary *before = [tweak.haoge_settingsshelf_properties copy];
    haoge_settingsshelf_applyCustomization(tweak);
    VERIFY([tweak.name isEqualToString:@"Renamed"]);
    VERIFY([[tweak propertyForKey:@"label"] isEqualToString:@"Renamed"]);
    VERIFY([tweak.identifier isEqualToString:@"com.example.tweak"]);
    for (NSString *key in @[@"iconImage",@"target",@"detail",@"lazy-bundle"])
        VERIFY([tweak propertyForKey:key] == before[key]);
    VERIFY(tweak.haoge_settingsshelf_iconWrites == 0);
    haoge_settingsshelf_applyCustomization(app); haoge_settingsshelf_applyCustomization(appsCategory);
    VERIFY([app.name isEqualToString:@"Application"]);
    VERIFY([appsCategory.name isEqualToString:@"应用软件"]);
    VERIFY(app.haoge_settingsshelf_iconWrites == 0 && appsCategory.haoge_settingsshelf_iconWrites == 0);
    haoge_settingsshelf_applyCustomization(category);
    VERIFY([category.name isEqualToString:@"我的插件"]);
    VERIFY(haoge_settingsshelf_canCustomizeIdentifier(tweak.identifier));
    VERIFY(haoge_settingsshelf_canCustomizeIdentifier(category.identifier));
    VERIFY(!haoge_settingsshelf_canCustomizeIdentifier(app.identifier));
    VERIFY(!haoge_settingsshelf_canCustomizeIdentifier(appsCategory.identifier));
    VERIFY(!haoge_settingsshelf_canCustomizeIdentifier(@"unknown"));
    VERIFY(!haoge_settingsshelf_canCustomizeIdentifier(nil));
    NSArray *entries = haoge_settingsshelf_customizationEntries();
    VERIFY(entries.count == 2);
    VERIFY([entries[1][@"fallbackName"] isEqualToString:@"Original"]);
    VERIFY(entries[1][@"iconImage"] == before[@"iconImage"]);
    VERIFY([haoge_settingsshelf_displayName(app.identifier,@"Application") isEqualToString:@"Application"]);
    // Repeated edits must never turn a prior alias into the reset baseline.
    for (NSUInteger i = 0; i < 100; ++i) {
        NSString *alias = [NSString stringWithFormat:@"别名%lu",(unsigned long)i];
        haoge_settingsshelf_testNames = @{tweak.identifier:alias};
        haoge_settingsshelf_applyCustomization(tweak);
        VERIFY([tweak.name isEqualToString:alias]);
        VERIFY(tweak.haoge_settingsshelf_iconWrites == 0);
    }
    haoge_settingsshelf_testNames = @{};
    haoge_settingsshelf_applyCustomization(tweak); haoge_settingsshelf_applyCustomization(category);
    VERIFY([tweak.name isEqualToString:@"Original"]);
    VERIFY([category.name isEqualToString:@"越狱插件"]);
    for (id malformed in @[@[],@42,@{tweak.identifier:@42},@{tweak.identifier:@""}]) {
        haoge_settingsshelf_testNames = malformed; haoge_settingsshelf_applyCustomization(tweak);
        VERIFY([tweak.name isEqualToString:@"Original"]);
    }
    // Reject a tweak/app ID collision even if present in the tweak inventory.
    PSSpecifier *collision = haoge_settingsshelf_testRow(app.identifier,@"Collision",NO);
    haoge_settingsshelf_testSnapshot = @{@"tweaks":@[collision],@"apps":@[app]};
    haoge_settingsshelf_testNames = @{app.identifier:@"Unsafe"};
    haoge_settingsshelf_applyCustomization(collision);
    VERIFY([collision.name isEqualToString:@"Collision"]);
    VERIFY(haoge_settingsshelf_customizationEntries().count == 0);
    // A replacement native row keeps its own original name for reset.
    PSSpecifier *fresh = haoge_settingsshelf_testRow(tweak.identifier,@"Updated upstream name",NO);
    haoge_settingsshelf_testSnapshot = @{@"tweaks":@[fresh],@"apps":@[]};
    haoge_settingsshelf_testNames = @{fresh.identifier:@"Alias"}; haoge_settingsshelf_applyCustomization(fresh);
    VERIFY([fresh.name isEqualToString:@"Alias"]);
    haoge_settingsshelf_testNames = @{}; haoge_settingsshelf_applyCustomization(fresh);
    VERIFY([fresh.name isEqualToString:@"Updated upstream name"]);
    VERIFY(fresh.haoge_settingsshelf_iconWrites == 0);
    haoge_settingsshelf_applyCustomization(nil); haoge_settingsshelf_applyCustomization(@42);
    NSLog(@"SettingsShelf production name code: %lu assertions passed",(unsigned long)haoge_settingsshelf_testAssertions);
    return 0;
} }
