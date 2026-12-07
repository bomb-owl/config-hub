#!/usr/bin/env sh
set -eu

project_root="$(git rev-parse --show-toplevel)"

. "$project_root"/utils/header.sh

printf "$(header info) Applying macOS defaults...\n"

###############################################################################
# System-wide
###############################################################################

# Disable boot sound (priviledge required)
sudo nvram StartupMute=%01

###############################################################################
# System Appearance
###############################################################################

# Always show file extensions
defaults write NSGlobalDomain AppleShowAllExtensions -bool true

# Always show scrollbars
defaults write NSGlobalDomain AppleShowScrollBars -string "Always"

# Set appearance to auto (switches between light/dark based on system)
defaults write NSGlobalDomain AppleInterfaceStyleSwitchesAutomatically -bool true

# Blur menu bar (Set menu bar background)
defaults write -g SLSMenuBarUseBlurredAppearance -bool true

# Use a larger magenta pointer with a white outline.
if ! {
    defaults write com.apple.universalaccess mouseDriverCursorSize -float 2.5 &&
    defaults write com.apple.universalaccess cursorFill '<dict>
        <key>red</key><real>1</real>
        <key>green</key><real>0</real>
        <key>blue</key><real>0.94013386964797974</real>
        <key>alpha</key><real>1</real>
    </dict>' &&
    defaults write com.apple.universalaccess cursorOutline '<dict>
        <key>red</key><real>1</real>
        <key>green</key><real>1</real>
        <key>blue</key><real>1</real>
        <key>alpha</key><real>1</real>
    </dict>' &&
    defaults write com.apple.universalaccess cursorIsCustomized -bool true
}; then
    printf '%s\n' 'Could not fully apply pointer appearance. Check Accessibility > Display > Pointer in System Settings.' >&2
fi

# Show the battery and its percentage in the menu bar
defaults -currentHost write com.apple.controlcenter Battery -int 18
defaults -currentHost write com.apple.controlcenter BatteryShowPercentage -bool true

###############################################################################
# Desktop & Window Manager
###############################################################################

# Disable double-click to minimize window
defaults write NSGlobalDomain AppleMiniaturizeOnDoubleClick -bool false

# Disable click desktop to show/hide windows
defaults write com.apple.WindowManager EnableStandardClickToShowDesktop -bool false

###############################################################################
# Keyboard
###############################################################################

# Disable press-and-hold for keys in favor of key repeat
defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false

# Set key repeat rate (1 = fastest)
defaults write NSGlobalDomain KeyRepeat -int 1

# Set initial key repeat delay (15 = shorter delay)
defaults write NSGlobalDomain InitialKeyRepeat -int 15

# Disable automatic capitalization
defaults write NSGlobalDomain NSAutomaticCapitalizationEnabled -bool false

# Disable automatic period substitution
defaults write NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled -bool false

# Disable auto-correct
defaults write NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false

# Functions keys as standard function keys (F1, F2, etc.) without needing to hold Fn
defaults write -g com.apple.keyboard.fnState -bool true

# Set Caps Lock to Control as in System Settings, preserving other modifier mappings.
hid_services="$(ioreg -r -c IOHIDEventService -d 1 -l -w 0)"
keyboard_ids="$(printf '%s\n' "$hid_services" | awk '
    function print_keyboard() {
        if (page == 1 && usage == 6)
            print (vendor + 0) "-" (product + 0) "-0"
    }
    /^\+-o / { print_keyboard(); page = usage = vendor = product = "" }
    $1 == "\"PrimaryUsagePage\"" { page = $3 }
    $1 == "\"PrimaryUsage\"" { usage = $3 }
    $1 == "\"VendorID\"" { vendor = $3 }
    $1 == "\"ProductID\"" { product = $3 }
    END { print_keyboard() }
' | sort -u)"
if [ -n "$keyboard_ids" ]; then
    host_defaults="$(defaults -currentHost export -g -)"
    for keyboard_id in $keyboard_ids; do
        key="com.apple.keyboard.modifiermapping.$keyboard_id"
        key_path="com\\.apple\\.keyboard\\.modifiermapping\\.$keyboard_id"
        if ! current="$(printf '%s' "$host_defaults" | plutil -extract "$key_path" json -o - -- - 2>/dev/null)"; then
            current='[]'
        fi
        mappings="$(osascript -l JavaScript - "$current" <<'JXA'
function run(argv) {
    const capsLock = 0x700000039;
    // System Settings uses the Right Control HID code for its Control option.
    const control = 0x7000000e4;
    const current = JSON.parse(argv[0]);
    const mappings = current.filter(mapping => Number(mapping.HIDKeyboardModifierMappingSrc) !== capsLock);
    mappings.push({
        HIDKeyboardModifierMappingSrc: capsLock,
        HIDKeyboardModifierMappingDst: control,
    });
    return JSON.stringify(mappings);
}
JXA
)"
        # Parse the JSON as a plist so macOS receives integer HID codes.
        plist="$(printf '%s' "$mappings" | plutil -convert xml1 -o - -- -)"
        defaults -currentHost write -g "$key" "$plist"
    done
fi

# Set keyboard shortcut for Lock Screen: Ctrl+Option+Cmd+L
defaults write NSGlobalDomain NSUserKeyEquivalents -dict-add "Lock Screen" "@~^l"

###############################################################################
# Trackpad
###############################################################################

# Enable tap-to-click
defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true

# Use traditional (non-natural) scroll direction
defaults write NSGlobalDomain com.apple.swipescrolldirection -bool false

###############################################################################
# Dock
###############################################################################

# Auto-hide the Dock
defaults write com.apple.dock autohide -bool true

# Show Dock on the left
defaults write com.apple.dock orientation -string "left"

# Set Dock icon size
defaults write com.apple.dock tilesize -int 77

# Don't show recent applications in Dock
defaults write com.apple.dock show-recents -bool false

# Unpin all apps from the Dock
defaults write com.apple.dock persistent-apps -array

###############################################################################
# Finder
###############################################################################

# Use list view by default
defaults write com.apple.finder FXPreferredViewStyle -string "Nlsv"

# Show the sidebar and open Home in new Finder windows
defaults write com.apple.finder ShowSidebar -bool true
defaults write com.apple.finder NewWindowTarget -string "PfHm"

printf "$(header info) macOS defaults applied. Some changes require logout/restart to take effect.\n"
