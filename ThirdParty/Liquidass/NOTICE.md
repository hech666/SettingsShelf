# Liquid (Gl)ass attribution — style-only adaptation

Upstream project: Liquid (Gl)ass, by the winaviation-tweaks/liquidass contributors.
Repository: https://github.com/winaviation-tweaks/liquidass
Reference release: 0.1.1-2b
Fixed reference commit: 0a73db01548cc52b2028878dc37dc242f091042c
Reference source: Hooks/Controls.x
License: Creative Commons Attribution-NonCommercial 4.0 International (CC BY-NC 4.0).
License link: https://creativecommons.org/licenses/by-nc/4.0/
The upstream LICENSE is reproduced alongside this notice.

SettingsShelf adapts the settings-row geometry, rounded backgrounds, content gradient, split-sidebar layout and search-field styling. Native back buttons are left undecorated. Grouped cell backgrounds use 32 pt as a maximum, capped at half the smaller of the background height and row height for every styled layer, including the first and last rows of multi-row sections (26 pt for a 52 pt height). UIKit's existing corner curve, masks and background geometry remain unchanged; reused layers recalculate the capped radius. Traversal starts at the cell and includes its complete subview hierarchy, including contentView; small icons, labels and controls are excluded, and system corner masks remain unchanged. It uses SettingsShelf-specific symbols and configuration. The default is OFF; changing it takes effect after quitting and reopening Settings. The adaptation preserves native controls, actions and identifiers, avoids reducing measured rows above 52 pt, exempts slider/segment cells and accessibility text sizes from row-height changes, and uses controller ownership for offscreen cell measurement.

This is a modified, noncommercial style-only adaptation, not a copy of all upstream SettingsControls features and not the Apple iOS 26 Settings implementation. No Liquid (Gl)ass endorsement is implied. The adaptation does not include its backboardd target, Metal shader, custom CAFilter registration, private backdrop renderer or liquid slider/switch controls. It does not require or initialize the original Liquid (Gl)ass backend.

This notice and the upstream license are also staged under usr/share/doc/com.haoge.settingsshelf in the package layout. The upstream Remove Widget Background module (and its separately attributed MIT code) is not included.
