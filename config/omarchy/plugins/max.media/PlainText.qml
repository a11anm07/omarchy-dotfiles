import QtQuick
import qs.Commons
import qs.Commons as Commons

// Local Text wrapper enforcing Text.PlainText so untrusted MPRIS titles,
// artists, albums, and player identities can never be parsed as rich text.
Text {
  textFormat: Text.PlainText
  font.family: Style.font.family
  color: Commons.Color.popups.text
  elide: Text.ElideRight
}
