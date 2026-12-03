#import "HaogeSettingsShelfRuntime.h"
#import "HaogeSettingsShelfIOS26Style.h"

%ctor {
    @autoreleasepool {
        haoge_settingsshelf_start();
        haoge_settingsshelf_startIOS26Style();
    }
}
