pragma Singleton

import QtQuick

QtObject {
    readonly property bool isRightToLeft: Qt.application.layoutDirection === Qt.RightToLeft
    readonly property string fontFamily: isRightToLeft ? "Vazirmatn" : "PT Root UI VF"

    function isMirroredIcon(source) {
        return isRightToLeft && /(chevron|arrow)-(left|right)\.svg$/.test(String(source))
    }

    function initial(text) {
        const match = text.match(/[0-9A-Za-z\u00C0-\u024F\u0400-\u04FF\u0600-\u06FF]/)
        return match ? match[0].toUpperCase() : text === "" ? "" : String.fromCodePoint(text.codePointAt(0))
    }

    property QtObject color: QtObject {
        readonly property color transparent: 'transparent'

        readonly property color textPrimary: '#FAFAFA'
        readonly property color textSecondary: '#E4E4E7'
        readonly property color textTertiary: '#A1A1AA'
        readonly property color textQuaternary: '#86868F'
        readonly property color textInverted: '#1C0D02'
        readonly property color textAccent: '#FDBA74'
        readonly property color textInfoInverse: '#0369A1'
        readonly property color textStaticWhite: '#FFFFFF'

        readonly property color bgBase: '#0E0E11'
        readonly property color bgSurface: '#16161B'
        readonly property color bgSurfaceAlt: '#1E1E25'
        readonly property color bgSheet: '#313136'
        readonly property color bgPanel: '#3F3F46'
        readonly property color bgPanelAlt: '#52525B'
        readonly property color bgOverlay: '#8009090B'
        readonly property color bgStateLayer: '#14FAFAFA'
        readonly property color bgStateLayerPressed: '#1AFAFAFA'
        readonly property color bgStateLayerAccent: '#14FDBA74'
        readonly property color bgSurfaceInverse: '#E4E4E7'
        readonly property color bgSurfaceInverseAlt: '#D4D4D8'
        readonly property color bgControlTrack: '#1E1E25'
        readonly property color bgField: '#1E1E25'
        readonly property color bgSelected: '#1F1F23'
        readonly property color bgAccentSubtle: '#4DD97706'
        readonly property color bgStaticWhite: '#FFFFFF'

        readonly property color bgAction: '#FB923C'
        readonly property color bgActionHover: '#FDA85D'
        readonly property color bgActionPress: '#F97316'

        readonly property color borderFaint: '#313136'
        readonly property color borderSoft: '#2E2E37'
        readonly property color borderMedium: '#52525B'
        readonly property color borderBold: '#A1A1AA'
        readonly property color borderEmphasis: '#E4E4E7'
        readonly property color borderAccent: '#FDBA74'
        readonly property color borderField: '#52525B'
        readonly property color borderFocus: '#FB923C'

        readonly property color accentLight: '#FDBA74'
        readonly property color accentDefault: '#F59E0B'
        readonly property color accentDark: '#D97706'
        readonly property color accentDeep: '#78350F'

        readonly property color statusDestructive: '#F87171'
        readonly property color statusWarning: '#EAB308'
        readonly property color statusSuccess: '#4ADE80'

        readonly property color promoRecommendation: '#A78BFA'
        readonly property color promoUpdate: '#38BDF8'
        readonly property color promoOverlay: '#148B5CF6'
        readonly property color promoPink: '#DB2777'
        readonly property color promoPinkDeep: '#9D174D'

        readonly property color iconDefault: '#E4E4E7'
        readonly property color iconSecondary: '#A1A1AA'
        readonly property color iconTertiary: '#3F3F46'
        readonly property color iconInverted: '#1C0D02'

        readonly property color shadowLayer1: '#26000000'
        readonly property color shadowLayer2: '#4D000000'
        readonly property color shadowGlow: '#FBB751'
    }
}
