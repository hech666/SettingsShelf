#pragma once
#import <Foundation/Foundation.h>

// Foundation substitute for Preferences' row model. Production uses PSSpecifier.
@interface PSSpecifier : NSObject
@property(nonatomic, copy) NSString *identifier;
@property(nonatomic, copy) NSString *name;
@property(nonatomic) NSInteger cellType;
@property(nonatomic, strong) NSMutableDictionary *haoge_settingsshelf_properties;
@property(nonatomic) NSUInteger haoge_settingsshelf_iconWrites;
- (id)propertyForKey:(NSString *)key;
- (void)setProperty:(id)value forKey:(NSString *)key;
@end

NSDictionary *haoge_settingsshelf_snapshot(void);
id haoge_settingsshelf_preferenceValue(NSString *key);
