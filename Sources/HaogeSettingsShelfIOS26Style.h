#pragma once
#import <Foundation/Foundation.h>

#define HAOGE_SETTINGSSHELF_IOS26_STYLE_KEY @"ios26SettingsStyleEnabled"

// Missing/malformed values mean OFF. Changes apply on the next Settings launch.
FOUNDATION_EXPORT void haoge_settingsshelf_startIOS26Style(void);
