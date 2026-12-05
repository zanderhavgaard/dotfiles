pragma Singleton

import Quickshell
import QtQuick

// One Dark (onedark.nvim "dark"), square: floating surfaces with square
// corners, borderless cards on soft shadows. Blue is focus (matches niri's
// active border). Text greys are lifted above the palette's for contrast on
// bg_d (WCAG ratios in the comments).
Singleton {
    // palette (names from navarasu/onedark.nvim, style "dark")
    readonly property color bgDark: "#21252b"      // bg_d: bar, cards
    readonly property color bg: "#282c34"          // bg0
    readonly property color bgHighlight: "#393f4a" // bg2: hover, dividers, empty tracks
    readonly property color bgVisual: "#2e4152"    // selection: blue at 20% over bg_d (not in the palette)
    readonly property color gutter: "#4b5263"      // dividers, seams, inner borders, the docked bar's bottom rule (Atom's gutter grey)
    readonly property color tile: bgDark           // the bar's segments: same as the bar, told apart by 1px seams
    readonly property color comment: "#7f8591"     // decoration only (4.2:1); lifted from grey #5c6370
    readonly property color subtext: "#aab0bb"     // muted text that must stay readable (7.1:1)
    readonly property color fgDark: "#c8ccd4"      // secondary text, idle icons (9.6:1); lifted from fg #abb2bf
    readonly property color fg: "#e6e8eb"          // primary text (12.5:1, not in the palette)
    readonly property color blue: "#61afef"
    readonly property color purple: "#c678dd"
    readonly property color cyan: "#56b6c2"
    readonly property color green: "#98c379"
    readonly property color yellow: "#e5c07b"
    readonly property color orange: "#d19a66"
    readonly property color red: "#e86671"

    readonly property color accent: blue

    // IBM Plex Sans for the interface (same as GTK/Qt), Martian Mono for
    // numbers (same as ghostty), nerd-font symbols for icons.
    readonly property string sans: "IBM Plex Sans"
    readonly property string mono: "MartianMono Nerd Font"
    readonly property string icons: "Symbols Nerd Font"
    readonly property string japanese: "IBM Plex Sans JP"

    readonly property int barSize: 30     // bar thickness
    readonly property int tileGap: 0      // between the bar's segments (Tile.qml); seams mark the edges
    readonly property int gap: 10         // between floating surfaces and screen edges
    readonly property int barGap: 0       // bar to screen edge: 0 docks it, gap floats it
    readonly property bool barDocked: barGap === 0
    // segments fill the bar; docked, they stop above the 1px bottom rule
    readonly property int tileHeight: barSize - (barDocked ? 1 : 0)
    readonly property int inset: 14       // left/right padding inside cards
    // square: every corner in the shell reads these two. Rounded was 12 and
    // 8; Qt caps a radius at half the shorter side, so small parts turn into
    // pills and dots on their own
    readonly property int radius: 0       // cards, bar, large surfaces
    readonly property int radiusSmall: 0  // rows, buttons, bars, tiles
    // windows holding a card are this much bigger on each side, so the
    // card's shadow isn't cut off; the extra is masked out for input
    readonly property int shadowPad: 28
    readonly property int popupOffset: 14 // from a bar item to its hover card

    // nerd-font glyphs (Material Design set)
    readonly property var glyph: ({
        volume: ["\u{f057f}", "\u{f0580}", "\u{f057e}"], // low, medium, high
        volumeOff: "\u{f0581}",
        mic: "\u{f036c}",
        micOff: "\u{f036d}",
        brightness: "\u{f00df}",
        battery: ["\u{f007a}", "\u{f007b}", "\u{f007c}", "\u{f007d}", "\u{f007e}",
                  "\u{f007f}", "\u{f0080}", "\u{f0081}", "\u{f0082}", "\u{f0079}"], // 10..100
        batteryCharging: "\u{f0084}",
        wifi: "\u{f05a9}",
        wifiOff: "\u{f05aa}",
        ethernet: "\u{f0200}",
        vpnOn: "\u{f0565}",
        vpnOff: "\u{f0499}",
        bell: "\u{f009c}",
        bellBadge: "\u{f0178}",
        bellOff: "\u{f0a91}",
        awake: "\u{f0176}",
        sleepy: "\u{f06ca}",
        updates: "\u{f03d5}",
        linux: "\u{f033d}",
        play: "\u{f040a}",
        pause: "\u{f03e4}",
        search: "\u{f0349}",
        close: "\u{f0156}",
        lock: "\u{f033e}",
        checked: "\u{f0132}",
        unchecked: "\u{f0131}",
        radioOn: "\u{f043e}",
        radioOff: "\u{f043d}",
        expand: "\u{f0142}",
        collapse: "\u{f0140}",
    })

    readonly property var _digits: ["", "一", "二", "三", "四", "五", "六", "七", "八", "九"]

    // 1..99 as kanji numerals: 3 → 三, 11 → 十一, 24 → 二十四
    function kanji(n) {
        if (n <= 0 || n > 99) return String(n);
        const tens = Math.floor(n / 10), ones = n % 10;
        return (tens > 1 ? _digits[tens] : "") + (tens > 0 ? "十" : "") + _digits[ones];
    }

    // explicit locales: the system one (en_DK) would turn the English Danish
    readonly property var _en: Qt.locale("en_GB")
    readonly property var _ja: Qt.locale("ja_JP")

    // 十一月三日 火曜日
    function kanjiDate(d) {
        return kanji(d.getMonth() + 1) + "月" + kanji(d.getDate()) + "日 " + d.toLocaleDateString(_ja, "dddd");
    }

    // Tue 3 Nov
    function englishDate(d) {
        return d.toLocaleDateString(_en, "ddd d MMM");
    }

    // Tuesday 3 November
    function englishDateLong(d) {
        return d.toLocaleDateString(_en, "dddd d MMMM");
    }

    // connected / connecting / anything else (VPN states). Cyan is the
    // network family's hue (wifi icon, VPN).
    function stateColor(state) {
        return state === "connected" ? cyan
            : state === "connecting" || state === "disconnecting" ? yellow
            : subtext;
    }
}
