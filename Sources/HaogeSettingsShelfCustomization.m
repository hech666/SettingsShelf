#import "HaogeSettingsShelfCustomization.h"
#ifdef HAOGE_SETTINGSSHELF_NAME_TESTS
#import "../Validation/NameTestSupport.h"
#else
#import "HaogeSettingsShelfPreferences.h"
#import "HaogeSettingsShelfRuntime.h"
#import <Preferences/PSSpecifier.h>
#endif
#import "HaogeSettingsShelfGrouping.h"
#import "HaogeSettingsShelfCustomizationScope.h"
#import <objc/runtime.h>
#import <objc/message.h>

static BOOL haoge_settingsshelf_bucketContainsIdentifier(NSDictionary *snapshot, NSString *bucket, NSString *identifier) {
    id rows = snapshot[bucket];
    if (![rows isKindOfClass:NSArray.class]) return NO;
    for (id row in rows) {
        if (![row respondsToSelector:@selector(identifier)]) continue;
        id value = [row identifier];
        if ([value isKindOfClass:NSString.class] && [value isEqualToString:identifier]) return YES;
    }
    return NO;
}

BOOL haoge_settingsshelf_canCustomizeIdentifier(NSString *identifier) {
    if (![identifier isKindOfClass:NSString.class] || identifier.length == 0) return NO;
    NSDictionary *snapshot = haoge_settingsshelf_snapshot();
    if (haoge_settingsshelf_bucketContainsIdentifier(snapshot, @"apps", identifier)) return NO;
    if (haoge_settingsshelf_customizationScopeAllows(identifier, @"navigation")) return YES;
    return haoge_settingsshelf_customizationScopeAllows(identifier, @"tweaks") &&
        haoge_settingsshelf_bucketContainsIdentifier(snapshot, @"tweaks", identifier);
}

static char haoge_settingsshelf_originalSpecifierStateKey;
static id haoge_settingsshelf_specifierName(id specifier) {
    if ([specifier respondsToSelector:@selector(name)])
        return ((id (*)(id, SEL))objc_msgSend)(specifier, @selector(name));
    return nil;
}

NSArray *haoge_settingsshelf_customizationEntries(void) {
    NSDictionary *snapshot = haoge_settingsshelf_snapshot();
    NSMutableArray *result = [NSMutableArray array];
    for (NSString *bucket in @[@"navigation", @"tweaks"]) {
        id values = snapshot[bucket];
        if (![values isKindOfClass:NSArray.class]) continue;
        for (id specifier in values) {
            if (![specifier isKindOfClass:PSSpecifier.class]) continue;
            NSString *identifier = [specifier respondsToSelector:@selector(identifier)] ? [specifier identifier] : nil;
            if (![identifier isKindOfClass:NSString.class] || identifier.length == 0) continue;
            if ([specifier respondsToSelector:@selector(cellType)] && [specifier cellType] == 0) continue;
            if (!haoge_settingsshelf_customizationScopeAllows(identifier, bucket) ||
                !haoge_settingsshelf_canCustomizeIdentifier(identifier)) continue;
            NSMutableDictionary *state = objc_getAssociatedObject(specifier, &haoge_settingsshelf_originalSpecifierStateKey);
            id originalName = state ? (state[@"name"] == NSNull.null ? state[@"label"] : state[@"name"]) : haoge_settingsshelf_specifierName(specifier);
            if (![originalName isKindOfClass:NSString.class] || [originalName length] == 0)
                originalName = state ? state[@"label"] : [specifier propertyForKey:@"label"];
            if (![originalName isKindOfClass:NSString.class] || [originalName length] == 0) originalName = identifier;
            NSMutableDictionary *entry = [@{@"identifier":identifier,
                                             @"fallbackName":originalName,
                                             @"name":haoge_settingsshelf_displayName(identifier, originalName)} mutableCopy];
            // Read the original icon for the list only; never replace it.
            id icon = [specifier propertyForKey:@"iconImage"];
            if (icon) entry[@"iconImage"] = icon;
            [result addObject:[entry copy]];
        }
    }
    return [result copy];
}

static NSString *haoge_settingsshelf_scopedDisplayName(NSString *identifier, NSString *fallback) {
    if (![identifier isKindOfClass:NSString.class] || identifier.length == 0) return fallback ?: @"";
    id names = haoge_settingsshelf_preferenceValue(@"entryNames");
    id value = [names isKindOfClass:NSDictionary.class] ? names[identifier] : nil;
    return [value isKindOfClass:NSString.class] && [value length] ? value : (fallback ?: identifier);
}

NSString *haoge_settingsshelf_displayName(NSString *identifier, NSString *fallback) {
    if (!haoge_settingsshelf_canCustomizeIdentifier(identifier)) return fallback ?: @"";
    return haoge_settingsshelf_scopedDisplayName(identifier, fallback);
}

void haoge_settingsshelf_applyCustomization(id value) {
    if (![value isKindOfClass:PSSpecifier.class]) return;
    PSSpecifier *specifier = (PSSpecifier *)value;
    NSString *identifier = [specifier respondsToSelector:@selector(identifier)] ? [specifier identifier] : nil;
    // Reject before capturing/restoring any state. App routing and original presentation stay untouched.
    if (![identifier isKindOfClass:NSString.class] || !identifier.length) return;
    NSDictionary *snapshot = haoge_settingsshelf_snapshot();
    if (haoge_settingsshelf_bucketContainsIdentifier(snapshot, @"apps", identifier)) return;
    BOOL navigation = haoge_settingsshelf_customizationScopeAllows(identifier, @"navigation");
    if (!navigation && (!haoge_settingsshelf_customizationScopeAllows(identifier, @"tweaks") ||
                        haoge_settingsshelf_entryCategory(specifier) != 1)) return;
    NSMutableDictionary *state = objc_getAssociatedObject(specifier, &haoge_settingsshelf_originalSpecifierStateKey);
    if (!state) {
        id name = haoge_settingsshelf_specifierName(specifier);
        id label = [specifier propertyForKey:@"label"];
        state = [@{@"name":name ?: NSNull.null, @"label":label ?: NSNull.null} mutableCopy];
        objc_setAssociatedObject(specifier, &haoge_settingsshelf_originalSpecifierStateKey, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    id rawName = state[@"name"] == NSNull.null ? state[@"label"] : state[@"name"];
    NSString *fallback = [rawName isKindOfClass:NSString.class] ? rawName : identifier;
    NSString *name = haoge_settingsshelf_scopedDisplayName(identifier, fallback);
    if ([specifier respondsToSelector:@selector(setName:)])
        ((void (*)(id, SEL, id))objc_msgSend)(specifier, @selector(setName:), name);
    [specifier setProperty:name forKey:@"label"];

}
