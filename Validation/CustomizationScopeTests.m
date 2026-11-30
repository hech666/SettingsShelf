#import <Foundation/Foundation.h>
#import "HaogeSettingsShelfCustomizationScope.h"
static NSUInteger assertions;
#define VERIFY(...) do { ++assertions; if (!(__VA_ARGS__)) { NSLog(@"FAILED line %d: %s", __LINE__, #__VA_ARGS__); return 1; } } while (0)
int main(void) { @autoreleasepool {
    VERIFY(haoge_settingsshelf_customizationScopeAllows(@"com.example.tweak", @"tweaks"));
    VERIFY(!haoge_settingsshelf_customizationScopeAllows(@"com.example.app", @"apps"));
    VERIFY(!haoge_settingsshelf_customizationScopeAllows(@"com.example.tweak", @"unknown"));
    VERIFY(!haoge_settingsshelf_customizationScopeAllows(nil, @"tweaks"));
    VERIFY(!haoge_settingsshelf_customizationScopeAllows(@42, @"tweaks"));
    VERIFY(!haoge_settingsshelf_customizationScopeAllows(@"", @"tweaks"));
    for (NSString *bucket in @[@"navigation", @"tweaks", @"apps", @"unknown"]) {
        VERIFY(!haoge_settingsshelf_customizationScopeAllows(@"com.haoge.settingsshelf.category.apps", bucket));
        VERIFY(!haoge_settingsshelf_customizationScopeAllows(@"com.haoge.settingsshelf.category.group", bucket));
    }
    VERIFY(haoge_settingsshelf_customizationScopeAllows(@"com.haoge.settingsshelf.category.tweaks", @"navigation"));
    NSLog(@"SettingsShelf name customization scope: %lu assertions passed", (unsigned long)assertions);
    return 0;
} }
