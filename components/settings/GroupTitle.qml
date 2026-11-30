import QtQuick
import qs.Common
import qs.Widgets

// The title of a group of rows inside a long section, so the section reads as
// a few short lists. Wraps like every text of the page.
StyledText {
    width: parent.width
    topPadding: Theme.spacingS
    font.pixelSize: Theme.fontSizeSmall
    font.weight: Font.DemiBold
    color: Theme.primary
    wrapMode: Text.WordWrap
    elide: Text.ElideNone
    Accessible.role: Accessible.Heading
    Accessible.name: text
}
