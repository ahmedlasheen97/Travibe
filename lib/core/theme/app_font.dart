/// Plus Jakarta Sans has no Arabic letters, so Arabic comes from Cairo. Set it
/// next to every explicit `fontFamily`: button themes, `RichText` and
/// `TextPainter` don't inherit the theme's fallback.
const appFontFallback = ['Cairo'];
