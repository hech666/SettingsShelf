#include "HaogeSettingsShelfIOS26StylePolicy.h"
#include <assert.h>
#include <stdio.h>
int main(void) {
    assert(haoge_settingsshelf_ios26RowHeight(44, false, false) == 52);
    assert(haoge_settingsshelf_ios26RowHeight(52, false, false) == 52);
    assert(haoge_settingsshelf_ios26RowHeight(52.01, false, false) == 52.01);
    assert(haoge_settingsshelf_ios26RowHeight(55, false, false) == 55);
    assert(haoge_settingsshelf_ios26RowHeight(INFINITY, false, false) == INFINITY);
    assert(haoge_settingsshelf_ios26RowHeight(80, false, false) == 80);
    assert(haoge_settingsshelf_ios26RowHeight(44, true, false) == 44);
    assert(haoge_settingsshelf_ios26RowHeight(44, false, true) == 44);
    assert(haoge_settingsshelf_ios26RowHeight(43.99, false, false) == 43.99);
    assert(isnan(haoge_settingsshelf_ios26RowHeight(NAN, false, false)));
    assert(haoge_settingsshelf_ios26Corner(10, 52) == 32);
    assert(haoge_settingsshelf_ios26Corner(27, 52) == 32);
    assert(haoge_settingsshelf_ios26Corner(32, 52) == 32);
    assert(haoge_settingsshelf_ios26Corner(60, 52) == 60);
    assert(haoge_settingsshelf_ios26Corner(0, 52) == 0);
    assert(isnan(haoge_settingsshelf_ios26Corner(NAN, 52)));
    assert(haoge_settingsshelf_ios26Corner(4, 52) == 4);
    assert(haoge_settingsshelf_ios26Corner(10, 0) == 10);
    assert(haoge_settingsshelf_ios26CanInset(340, 800, 12));
    assert(!haoge_settingsshelf_ios26CanInset(200, 800, 12));
    assert(!haoge_settingsshelf_ios26CanInset(340, 80, 12));
    assert(!haoge_settingsshelf_ios26CanInset(INFINITY, 800, 12));
    assert(haoge_settingsshelf_ios26Scale(40, 1.25) == 50);
    assert(haoge_settingsshelf_ios26Scale(40, 1.30) == 52);
    assert(haoge_settingsshelf_ios26Scale(300, 0.9635) == 289);
    assert(haoge_settingsshelf_ios26Scale(0, 1.25) == 0);
    assert(haoge_settingsshelf_ios26Scale(40, NAN) == 40);
    assert(haoge_settingsshelf_ios26RowCorner(10, 52, false, false) == 32);
    assert(haoge_settingsshelf_ios26RowCorner(10, 52, true, false) == 26);
    assert(haoge_settingsshelf_ios26RowCorner(27, 52, true, false) == 26);
    assert(haoge_settingsshelf_ios26RowCorner(32, 44, true, false) == 22);
    assert(haoge_settingsshelf_ios26RowCorner(32, 64, true, false) == 32);
    assert(haoge_settingsshelf_ios26RowCorner(32, 80, true, false) == 32);
    assert(haoge_settingsshelf_ios26RowCorner(26, 52, false, true) == 32);
    assert(haoge_settingsshelf_ios26RowCorner(26, 44, true, true) == 22);
    assert(haoge_settingsshelf_ios26RowCorner(26, 52, false, false) == 26);
    assert(haoge_settingsshelf_ios26RowCorner(4, 52, true, false) == 4);
    assert(haoge_settingsshelf_ios26RowCorner(0, 52, true, false) == 0);
    assert(haoge_settingsshelf_ios26RowCorner(10, 0, true, false) == 10);
    assert(haoge_settingsshelf_ios26RowCorner(26, NAN, true, true) == 26);
    assert(isnan(haoge_settingsshelf_ios26RowCorner(NAN, 52, true, false)));
    assert(haoge_settingsshelf_ios26RowCorner(60, 52, true, false) == 60);
    assert(haoge_settingsshelf_ios26RowCorner(32, 52, false, false) == 32);
    assert(haoge_settingsshelf_ios26RowCorner(26, INFINITY, true, true) == 26);
    assert(haoge_settingsshelf_ios26RowCorner(26, 52, true, true) == 26);
    puts("SettingsShelf style policy: 45 checks passed");
    return 0;
}
