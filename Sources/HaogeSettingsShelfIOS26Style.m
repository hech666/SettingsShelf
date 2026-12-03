// Style-only adaptation of winaviation-tweaks/liquidass 0.1.1-2b Controls.x.
// CC BY-NC 4.0. See ThirdParty/Liquidass/NOTICE.md and LICENSE.
#import "HaogeSettingsShelfIOS26Style.h"
#import "HaogeSettingsShelfIOS26StylePolicy.h"
#import "HaogeSettingsShelfPreferences.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <Preferences/PSTableCell.h>
#import <Preferences/PSSpecifier.h>
#import <objc/runtime.h>
#import <substrate.h>
#include <string.h>
#include <stdlib.h>

static BOOL haoge_settingsshelf_ios26Active;
static NSMutableSet<NSString *> *haoge_settingsshelf_ios26Hooks;
static char HaogeSettingsShelfIOS26FadeKey;
static char HaogeSettingsShelfIOS26SidebarKey;
static char HaogeSettingsShelfIOS26FrameKey;

static BOOL haoge_settingsshelf_ios26Exact(UIView *view, NSString *name) {
    return view && [NSStringFromClass(view.class) isEqualToString:name];
}
static BOOL haoge_settingsshelf_ios26Controller(UIViewController *controller, NSUInteger depth) {
    if (!controller || depth > 8) return NO;
    Class list = NSClassFromString(@"PSListController");
    if (list && [controller isKindOfClass:list]) return YES;
    if ([controller isKindOfClass:UINavigationController.class])
        return haoge_settingsshelf_ios26Controller(((UINavigationController *)controller).visibleViewController, depth + 1);
    if ([controller isKindOfClass:UISplitViewController.class]) {
        for (UIViewController *child in controller.childViewControllers)
            if (haoge_settingsshelf_ios26Controller(child, depth + 1)) return YES;
    }
    return NO;
}
static BOOL haoge_settingsshelf_ios26SettingsResponder(UIView *view) {
    for (UIResponder *node = view; node; node = node.nextResponder)
        if ([node isKindOfClass:UIViewController.class])
            return haoge_settingsshelf_ios26Controller((UIViewController *)node, 0);
    return NO;
}
static BOOL haoge_settingsshelf_ios26SettingsView(UIView *view) {
    return haoge_settingsshelf_ios26Active && view.window &&
        haoge_settingsshelf_ios26SettingsResponder(view);
}
static BOOL haoge_settingsshelf_ios26MeasurementCell(UIView *view) {
    if (!haoge_settingsshelf_ios26Active || !view) return NO;
    // Sizing cells may belong to a Preferences controller before entering a window.
    // Keep actual appearance changes window-scoped; only measurement uses this path.
    if (haoge_settingsshelf_ios26SettingsResponder(view)) return YES;
    Class cellClass = NSClassFromString(@"PSTableCell");
    if (!cellClass || ![view isKindOfClass:cellClass]) return NO;
    PSTableCell *cell = (PSTableCell *)view;
    id owner = [cell respondsToSelector:@selector(target)] ? cell.target : nil;
    if ([owner isKindOfClass:UIViewController.class] &&
        haoge_settingsshelf_ios26Controller(owner, 0)) return YES;
    if (![cell respondsToSelector:@selector(specifier)]) return NO;
    PSSpecifier *specifier = cell.specifier;
    owner = [specifier respondsToSelector:@selector(target)] ? specifier.target : nil;
    return [owner isKindOfClass:UIViewController.class] &&
        haoge_settingsshelf_ios26Controller(owner, 0);
}
static BOOL haoge_settingsshelf_ios26Sidebar(UIView *view) {
    for (UIView *node = view; node; node = node.superview)
        if (objc_getAssociatedObject(node, &HaogeSettingsShelfIOS26SidebarKey)) return YES;
    return NO;
}
static BOOL haoge_settingsshelf_ios26ExemptCell(UIView *cell) {
    for (NSString *name in @[@"PSSegmentTableCell", @"PSSliderTableCell"]) {
        Class cls = NSClassFromString(name);
        if (cls && [cell isKindOfClass:cls]) return YES;
    }
    return NO;
}
static BOOL haoge_settingsshelf_ios26Accessibility(UIView *view) {
    return UIContentSizeCategoryIsAccessibilityCategory(view.traitCollection.preferredContentSizeCategory);
}
static CGSize haoge_settingsshelf_ios26CellSize(UIView *cell, CGSize size) {
    if (haoge_settingsshelf_ios26MeasurementCell(cell))
        size.height = haoge_settingsshelf_ios26RowHeight(size.height,
            haoge_settingsshelf_ios26ExemptCell(cell), haoge_settingsshelf_ios26Accessibility(cell));
    return size;
}
static BOOL haoge_settingsshelf_ios26BackgroundContent(UIView *view, CGFloat minimumBackgroundWidth) {
    BOOL smallImageContent = [view isKindOfClass:UIImageView.class] &&
        CGRectGetWidth(view.bounds) < minimumBackgroundWidth;
    return smallImageContent || [view isKindOfClass:UIControl.class] ||
        [view isKindOfClass:UILabel.class] || [view isKindOfClass:UITextView.class];
}
static void haoge_settingsshelf_ios26RoundBackground(UIView *view, NSUInteger depth, CGFloat minimumBackgroundWidth) {
    if (!view || depth > 8 || haoge_settingsshelf_ios26BackgroundContent(view, minimumBackgroundWidth)) return;
    // Large image-backed UIKit background views are valid card layers; small icon images are excluded.
    // Preserve the system's corner mask so middle rows remain square.
    CALayer *layer = view.layer;
    CGFloat radius = haoge_settingsshelf_ios26Corner(layer.cornerRadius, CGRectGetHeight(view.bounds));
    if (radius != layer.cornerRadius) {
        layer.cornerRadius = radius;
        layer.cornerCurve = kCACornerCurveContinuous;
    }
    CALayer *mask = layer.mask;
    if (mask) {
        CGFloat maskRadius = haoge_settingsshelf_ios26Corner(mask.cornerRadius, CGRectGetHeight(mask.bounds));
        if (maskRadius != mask.cornerRadius) {
            mask.cornerRadius = maskRadius;
            mask.cornerCurve = kCACornerCurveContinuous;
        }
    }
    for (UIView *child in view.subviews)
        haoge_settingsshelf_ios26RoundBackground(child, depth + 1, minimumBackgroundWidth);
}
static void haoge_settingsshelf_ios26FindBackground(UITableViewCell *cell, UIView *view, NSUInteger depth) {
    CGFloat minimumBackgroundWidth = CGRectGetWidth(cell.bounds) * 0.8;
    if (!view || depth > 8 || view == cell.contentView ||
        haoge_settingsshelf_ios26BackgroundContent(view, minimumBackgroundWidth)) return;
    BOOL namedBackground = [NSStringFromClass(view.class) containsString:@"Background"] &&
        CGRectGetWidth(view.bounds) >= minimumBackgroundWidth;
    CGFloat existingRadius = view.layer.cornerRadius;
    BOOL wideRoundedImage = [view isKindOfClass:UIImageView.class] &&
        CGRectGetWidth(view.bounds) >= minimumBackgroundWidth &&
        (fabs(existingRadius - 10.0) <= 0.25 || fabs(existingRadius - 27.0) <= 0.25);
    if (view == cell.backgroundView || view == cell.selectedBackgroundView || namedBackground || wideRoundedImage) {
        haoge_settingsshelf_ios26RoundBackground(view, 0, minimumBackgroundWidth);
        return;
    }
    for (UIView *child in view.subviews)
        haoge_settingsshelf_ios26FindBackground(cell, child, depth + 1);
}
static void haoge_settingsshelf_ios26Cell(UITableViewCell *cell) {
    if (!haoge_settingsshelf_ios26SettingsView(cell)) return;
    UIEdgeInsets inset = UIEdgeInsetsMake(0, 16, 0, 16);
    if (!UIEdgeInsetsEqualToEdgeInsets(cell.separatorInset, inset)) cell.separatorInset = inset;
    if (!UIEdgeInsetsEqualToEdgeInsets(cell.layoutMargins, inset)) cell.layoutMargins = inset;
    cell.preservesSuperviewLayoutMargins = NO;
    if (haoge_settingsshelf_ios26ExemptCell(cell)) return;
    // Only row backgrounds: do not restyle icons, text, accessory views or controls.
    CGFloat minimumBackgroundWidth = CGRectGetWidth(cell.bounds) * 0.8;
    haoge_settingsshelf_ios26RoundBackground(cell.backgroundView, 0, minimumBackgroundWidth);
    haoge_settingsshelf_ios26RoundBackground(cell.selectedBackgroundView, 0, minimumBackgroundWidth);
    for (UIView *child in cell.subviews)
        haoge_settingsshelf_ios26FindBackground(cell, child, 0);
}

@interface HaogeSettingsShelfIOS26FadeView : UIView
@end
@implementation HaogeSettingsShelfIOS26FadeView
+ (Class)layerClass { return CAGradientLayer.class; }
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.userInteractionEnabled = NO;
        self.isAccessibilityElement = NO;
        self.accessibilityElementsHidden = YES;
        self.backgroundColor = UIColor.clearColor;
        [self haoge_settingsshelf_ios26UpdateColors];
    }
    return self;
}
- (void)haoge_settingsshelf_ios26UpdateColors {
    static const CGFloat alpha[] = {1.0, 0.896, 0.648, 0.352, 0.104, 0.0};
    UIColor *base = [UIColor.systemGroupedBackgroundColor resolvedColorWithTraitCollection:self.traitCollection];
    NSMutableArray *colors = [NSMutableArray arrayWithCapacity:6];
    for (NSUInteger i = 0; i < 6; ++i)
        [colors addObject:(__bridge id)[base colorWithAlphaComponent:0.8 * alpha[i]].CGColor];
    CAGradientLayer *gradient = (CAGradientLayer *)self.layer;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    gradient.colors = colors;
    gradient.locations = @[@0.0, @0.2, @0.4, @0.6, @0.8, @1.0];
    gradient.startPoint = CGPointMake(0.5, 0.0); gradient.endPoint = CGPointMake(0.5, 1.0);
    [CATransaction commit];
}
- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    [super traitCollectionDidChange:previous];
    if (!previous || previous.userInterfaceStyle != self.traitCollection.userInterfaceStyle)
        [self haoge_settingsshelf_ios26UpdateColors];
}
@end

static void haoge_settingsshelf_ios26TopFade(UIView *wrapper) {
    HaogeSettingsShelfIOS26FadeView *fade = objc_getAssociatedObject(wrapper, &HaogeSettingsShelfIOS26FadeKey);
    UIWindow *window = wrapper.window;
    CGRect frame = window ? [wrapper convertRect:wrapper.bounds toView:window] : CGRectZero;
    BOOL fullHeight = window && fabs(CGRectGetMinY(frame) - CGRectGetMinY(window.bounds)) <= 1.0 &&
        fabs(CGRectGetHeight(frame) - CGRectGetHeight(window.bounds)) <= 1.0 && CGRectGetWidth(frame) >= 240.0;
    BOOL closest = YES;
    for (UIView *node = wrapper.superview; node && node != window; node = node.superview)
        if (haoge_settingsshelf_ios26Exact(node, @"UIViewControllerWrapperView")) { closest = NO; break; }
    if (!haoge_settingsshelf_ios26SettingsView(wrapper) || !fullHeight || !closest) {
        [fade removeFromSuperview];
        objc_setAssociatedObject(wrapper, &HaogeSettingsShelfIOS26FadeKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    if (!fade) {
        fade = [[HaogeSettingsShelfIOS26FadeView alloc] initWithFrame:CGRectZero];
        objc_setAssociatedObject(wrapper, &HaogeSettingsShelfIOS26FadeKey, fade, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [wrapper addSubview:fade];
    }
    // Keep the real navigation bar and its native background above this content-only fade.
    CGFloat top = MAX(0, wrapper.safeAreaInsets.top);
    fade.frame = CGRectMake(0, 0, CGRectGetWidth(wrapper.bounds), MAX(60, top + 16));
    [wrapper bringSubviewToFront:fade];
}

@interface HaogeSettingsShelfIOS26SidebarState : NSObject
@property(nonatomic, strong) NSMapTable<UIView *, NSDictionary *> *haoge_settingsshelf_ios26Views;
@end
@implementation HaogeSettingsShelfIOS26SidebarState
- (instancetype)init {
    if ((self = [super init])) _haoge_settingsshelf_ios26Views = [NSMapTable weakToStrongObjectsMapTable];
    return self;
}
@end
static void haoge_settingsshelf_ios26Remember(UIView *view, HaogeSettingsShelfIOS26SidebarState *state) {
    if (!view || [state.haoge_settingsshelf_ios26Views objectForKey:view]) return;
    id border = view.layer.borderColor ? (__bridge id)view.layer.borderColor : NSNull.null;
    [state.haoge_settingsshelf_ios26Views setObject:@{
        @"background":view.backgroundColor ?: NSNull.null,
        @"radius":@(view.layer.cornerRadius), @"masks":@(view.layer.masksToBounds),
        @"borderWidth":@(view.layer.borderWidth), @"borderColor":border,
        @"curve":view.layer.cornerCurve ?: kCACornerCurveCircular
    } forKey:view];
}
static BOOL haoge_settingsshelf_ios26Column(UIView *view) {
    if (!haoge_settingsshelf_ios26Exact(view, @"UILayoutContainerView")) return NO;
    for (UIView *child in view.subviews)
        if (haoge_settingsshelf_ios26Exact(child, @"UINavigationTransitionView")) return YES;
    return NO;
}
static void haoge_settingsshelf_ios26ResetSidebar(UIView *container) {
    HaogeSettingsShelfIOS26SidebarState *state = objc_getAssociatedObject(container, &HaogeSettingsShelfIOS26SidebarKey);
    if (!state) return;
    for (UIView *view in state.haoge_settingsshelf_ios26Views.keyEnumerator.allObjects) {
        NSDictionary *saved = [state.haoge_settingsshelf_ios26Views objectForKey:view];
        view.backgroundColor = saved[@"background"] == NSNull.null ? nil : saved[@"background"];
        view.layer.cornerRadius = [saved[@"radius"] doubleValue];
        view.layer.masksToBounds = [saved[@"masks"] boolValue];
        view.layer.borderWidth = [saved[@"borderWidth"] doubleValue];
        view.layer.borderColor = saved[@"borderColor"] == NSNull.null ? nil : (__bridge CGColorRef)saved[@"borderColor"];
        view.layer.cornerCurve = saved[@"curve"];
    }
    objc_setAssociatedObject(container, &HaogeSettingsShelfIOS26SidebarKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    for (UIView *child in container.subviews)
        if (haoge_settingsshelf_ios26Exact(child, @"UINavigationTransitionView")) child.frame = container.bounds;
}
static void haoge_settingsshelf_ios26LayoutSidebar(UIView *container) {
    BOOL sidebar = haoge_settingsshelf_ios26SettingsView(container) && haoge_settingsshelf_ios26Column(container) &&
        haoge_settingsshelf_ios26Exact(container.superview, @"UILayoutContainerView");
    BOOL siblingFound = NO;
    if (sidebar) {
        for (UIView *sibling in container.superview.subviews) {
            if (sibling == container || !haoge_settingsshelf_ios26Column(sibling)) continue;
            siblingFound = YES;
            if (CGRectGetWidth(sibling.bounds) <= CGRectGetWidth(container.bounds)) { sidebar = NO; break; }
        }
    }
    sidebar = sidebar && siblingFound;
    CGFloat top = 12;
    if (container.window) {
        CGFloat y = [container convertPoint:CGPointZero toView:container.window].y;
        top = MAX(12, container.window.safeAreaInsets.top - y);
    }
    if (!sidebar || !haoge_settingsshelf_ios26CanInset(CGRectGetWidth(container.bounds), CGRectGetHeight(container.bounds), top)) {
        haoge_settingsshelf_ios26ResetSidebar(container); return;
    }
    HaogeSettingsShelfIOS26SidebarState *state = objc_getAssociatedObject(container, &HaogeSettingsShelfIOS26SidebarKey);
    if (!state) {
        state = [HaogeSettingsShelfIOS26SidebarState new];
        objc_setAssociatedObject(container, &HaogeSettingsShelfIOS26SidebarKey, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    CGRect inset = CGRectMake(CGRectGetMinX(container.bounds) + 12, CGRectGetMinY(container.bounds) + top,
        CGRectGetWidth(container.bounds) - 24, CGRectGetHeight(container.bounds) - top - 12);
    for (UIView *transition in container.subviews) {
        if (!haoge_settingsshelf_ios26Exact(transition, @"UINavigationTransitionView")) continue;
        haoge_settingsshelf_ios26Remember(transition, state);
        if (!CGRectEqualToRect(transition.frame, inset)) transition.frame = inset;
        transition.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor;
        transition.layer.cornerRadius = 24;
        transition.layer.cornerCurve = kCACornerCurveContinuous;
        transition.layer.masksToBounds = YES;
        transition.layer.borderWidth = 2;
        UIColor *border = container.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark
            ? [UIColor colorWithWhite:0.32 alpha:0.65] : [UIColor.whiteColor colorWithAlphaComponent:0.65];
        transition.layer.borderColor = border.CGColor;
        for (UIView *wrapper in transition.subviews) {
            if (!haoge_settingsshelf_ios26Exact(wrapper, @"UIViewControllerWrapperView")) continue;
            haoge_settingsshelf_ios26Remember(wrapper, state); wrapper.backgroundColor = UIColor.clearColor;
            for (UIView *page in wrapper.subviews) {
                haoge_settingsshelf_ios26Remember(page, state); page.backgroundColor = UIColor.clearColor;
                for (UIView *child in page.subviews) {
                    if (![child isKindOfClass:UITableView.class]) continue;
                    haoge_settingsshelf_ios26Remember(child, state); child.backgroundColor = UIColor.clearColor;
                }
            }
        }
    }
}
static void haoge_settingsshelf_ios26Split(UISplitViewController *split) {
    if (!haoge_settingsshelf_ios26Controller(split, 0) || !split.view.window || split.isCollapsed) return;
    // Native split controller owns column layout; do not force split mode on phones.
    if (split.minimumPrimaryColumnWidth > HAOGE_SETTINGSSHELF_IOS26_SIDEBAR_WIDTH)
        split.minimumPrimaryColumnWidth = HAOGE_SETTINGSSHELF_IOS26_SIDEBAR_WIDTH;
    if (fabs(split.maximumPrimaryColumnWidth - HAOGE_SETTINGSSHELF_IOS26_SIDEBAR_WIDTH) > 0.5)
        split.maximumPrimaryColumnWidth = HAOGE_SETTINGSSHELF_IOS26_SIDEBAR_WIDTH;
}
static CGRect haoge_settingsshelf_ios26SearchFrame(UIView *view, CGRect incoming, BOOL textField) {
    NSArray *prior = objc_getAssociatedObject(view, &HaogeSettingsShelfIOS26FrameKey);
    CGRect natural = prior.count == 2 && CGRectEqualToRect(incoming, [prior[1] CGRectValue]) ? [prior[0] CGRectValue] : incoming;
    CGRect result = natural;
    if (haoge_settingsshelf_ios26SettingsView(view) && haoge_settingsshelf_ios26Sidebar(view) &&
        !haoge_settingsshelf_ios26Accessibility(view) && isfinite(natural.origin.x) && isfinite(natural.origin.y) &&
        isfinite(natural.size.width) && isfinite(natural.size.height) && natural.size.width > 1 && natural.size.height > 1) {
        CGFloat height = haoge_settingsshelf_ios26Scale(natural.size.height, textField ? 1.30 : 1.25);
        result.size.height = height;
        if (textField) result.origin.y -= round((height - natural.size.height) * 0.5);
        else {
            CGFloat width = haoge_settingsshelf_ios26Scale(natural.size.width, 0.9635);
            result.origin.x += round((natural.size.width - width) * 0.5); result.size.width = width;
        }
    }
    objc_setAssociatedObject(view, &HaogeSettingsShelfIOS26FrameKey, @[[NSValue valueWithCGRect:natural], [NSValue valueWithCGRect:result]], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return result;
}
static void haoge_settingsshelf_ios26SearchPill(UIView *view) {
    if (!haoge_settingsshelf_ios26SettingsView(view) || CGRectGetHeight(view.bounds) <= 1) return;
    view.layer.cornerRadius = CGRectGetHeight(view.bounds) * 0.5;
    view.layer.cornerCurve = kCACornerCurveContinuous; view.layer.masksToBounds = YES;
}

static BOOL haoge_settingsshelf_ios26MethodMatches(Class cls, SEL selector, NSUInteger arguments, const char *result) {
    if (!cls || ![cls instancesRespondToSelector:selector]) return NO;
    Method method = class_getInstanceMethod(cls, selector);
    if (!method || method_getNumberOfArguments(method) != arguments) return NO;
    char *type = method_copyReturnType(method);
    BOOL matches = type && strcmp(type, result) == 0; free(type); return matches;
}
static BOOL haoge_settingsshelf_ios26Argument(Class cls, SEL selector, NSUInteger index, const char *expected) {
    char *type = method_copyArgumentType(class_getInstanceMethod(cls, selector), (unsigned int)index);
    BOOL matches = type && strcmp(type, expected) == 0; free(type); return matches;
}
static void haoge_settingsshelf_ios26HookVoid(NSString *name, NSString *selectorName, void (^update)(id)) {
    Class cls = NSClassFromString(name); SEL selector = NSSelectorFromString(selectorName);
    NSString *key = [name stringByAppendingFormat:@".%@", selectorName];
    if ([haoge_settingsshelf_ios26Hooks containsObject:key] || !haoge_settingsshelf_ios26MethodMatches(cls, selector, 2, @encode(void))) return;
    __block IMP original = NULL;
    IMP replacement = imp_implementationWithBlock(^(id object) {
        if (original) ((void (*)(id, SEL))original)(object, selector);
        if ([NSThread isMainThread]) update(object);
    });
    MSHookMessageEx(cls, selector, replacement, &original);
    [haoge_settingsshelf_ios26Hooks addObject:key];
}
static void haoge_settingsshelf_ios26HookFrame(NSString *name, BOOL textField) {
    Class cls = NSClassFromString(name); SEL selector = @selector(setFrame:);
    NSString *key = [name stringByAppendingString:@".setFrame:"];
    if ([haoge_settingsshelf_ios26Hooks containsObject:key] ||
        !haoge_settingsshelf_ios26MethodMatches(cls, selector, 3, @encode(void)) ||
        !haoge_settingsshelf_ios26Argument(cls, selector, 2, @encode(CGRect))) return;
    __block IMP original = NULL;
    IMP replacement = imp_implementationWithBlock(^(UIView *view, CGRect frame) {
        if ([NSThread isMainThread]) frame = haoge_settingsshelf_ios26SearchFrame(view, frame, textField);
        if (original) ((void (*)(id, SEL, CGRect))original)(view, selector, frame);
    });
    MSHookMessageEx(cls, selector, replacement, &original);
    [haoge_settingsshelf_ios26Hooks addObject:key];
}
static void haoge_settingsshelf_ios26HookCellSizes(void) {
    Class cls = NSClassFromString(@"PSTableCell");
    SEL fit = @selector(sizeThatFits:); NSString *fitKey = @"PSTableCell.sizeThatFits:";
    if (![haoge_settingsshelf_ios26Hooks containsObject:fitKey] &&
        haoge_settingsshelf_ios26MethodMatches(cls, fit, 3, @encode(CGSize)) &&
        haoge_settingsshelf_ios26Argument(cls, fit, 2, @encode(CGSize))) {
        __block IMP original = NULL;
        IMP replacement = imp_implementationWithBlock(^CGSize(UIView *cell, CGSize size) {
            CGSize result = original ? ((CGSize (*)(id, SEL, CGSize))original)(cell, fit, size) : size;
            return [NSThread isMainThread] ? haoge_settingsshelf_ios26CellSize(cell, result) : result;
        });
        MSHookMessageEx(cls, fit, replacement, &original); [haoge_settingsshelf_ios26Hooks addObject:fitKey];
    }
    SEL layout = @selector(systemLayoutSizeFittingSize:withHorizontalFittingPriority:verticalFittingPriority:);
    NSString *layoutKey = @"PSTableCell.systemLayoutSizeFittingSize:withHorizontalFittingPriority:verticalFittingPriority:";
    if (![haoge_settingsshelf_ios26Hooks containsObject:layoutKey] &&
        haoge_settingsshelf_ios26MethodMatches(cls, layout, 5, @encode(CGSize)) &&
        haoge_settingsshelf_ios26Argument(cls, layout, 2, @encode(CGSize)) &&
        haoge_settingsshelf_ios26Argument(cls, layout, 3, @encode(UILayoutPriority)) &&
        haoge_settingsshelf_ios26Argument(cls, layout, 4, @encode(UILayoutPriority))) {
        __block IMP original = NULL;
        IMP replacement = imp_implementationWithBlock(^CGSize(UIView *cell, CGSize size, UILayoutPriority horizontal, UILayoutPriority vertical) {
            CGSize result = original ? ((CGSize (*)(id, SEL, CGSize, UILayoutPriority, UILayoutPriority))original)(cell, layout, size, horizontal, vertical) : size;
            return [NSThread isMainThread] ? haoge_settingsshelf_ios26CellSize(cell, result) : result;
        });
        MSHookMessageEx(cls, layout, replacement, &original); [haoge_settingsshelf_ios26Hooks addObject:layoutKey];
    }
}
static void haoge_settingsshelf_ios26Install(void) {
    if (!haoge_settingsshelf_ios26Active || ![NSThread isMainThread]) return;
    haoge_settingsshelf_ios26HookCellSizes();
    haoge_settingsshelf_ios26HookVoid(@"PSTableCell", @"layoutSubviews", ^(id value) { haoge_settingsshelf_ios26Cell(value); });
    for (NSString *selector in @[@"didMoveToWindow", @"layoutSubviews"]) {
        haoge_settingsshelf_ios26HookVoid(@"UIViewControllerWrapperView", selector, ^(id value) { haoge_settingsshelf_ios26TopFade(value); });
        haoge_settingsshelf_ios26HookVoid(@"UILayoutContainerView", selector, ^(id value) { haoge_settingsshelf_ios26LayoutSidebar(value); });
    }
    haoge_settingsshelf_ios26HookVoid(@"UISplitViewController", @"viewDidLayoutSubviews", ^(id value) { haoge_settingsshelf_ios26Split(value); });
    haoge_settingsshelf_ios26HookFrame(@"PSKeyboardNavigationSearchBar", NO);
    haoge_settingsshelf_ios26HookFrame(@"UISearchBarTextField", YES);
    haoge_settingsshelf_ios26HookVoid(@"UISearchBarTextField", @"layoutSubviews", ^(id value) { haoge_settingsshelf_ios26SearchPill(value); });
    haoge_settingsshelf_ios26HookVoid(@"_UISearchBarSearchFieldBackgroundView", @"layoutSubviews", ^(id value) { haoge_settingsshelf_ios26SearchPill(value); });
}
void haoge_settingsshelf_startIOS26Style(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.Preferences"]) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            id value = haoge_settingsshelf_preferenceValue(HAOGE_SETTINGSSHELF_IOS26_STYLE_KEY);
            haoge_settingsshelf_ios26Active = [value isKindOfClass:NSNumber.class] && [value boolValue];
            if (!haoge_settingsshelf_ios26Active) return;
            haoge_settingsshelf_ios26Hooks = [NSMutableSet set];
            [[NSNotificationCenter defaultCenter] addObserverForName:NSBundleDidLoadNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
                haoge_settingsshelf_ios26Install();
            }];
            haoge_settingsshelf_ios26Install();
        });
    });
}
