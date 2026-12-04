# Bundled fonts

These files are self-hosted (no third-party CDN, no Google Fonts request,
no consent banner entanglement). Verify license terms before redistributing
this app outside its scaffolded context.

| Font               | Files                                                                 | License                                                                                          | Source                                                       |
|--------------------|-----------------------------------------------------------------------|--------------------------------------------------------------------------------------------------|--------------------------------------------------------------|
| Lato               | `Lato-{Regular,Bold,Italic,BoldItalic}.woff2`                         | SIL OFL 1.1                                                                                      | github.com/google/fonts (latin subset via fonts.gstatic.com) |
| JetBrains Mono     | `JetBrainsMono-Variable.woff2`, `JetBrainsMono-Italic-Variable.woff2` | SIL OFL 1.1                                                                                      | github.com/JetBrains/JetBrainsMono                           |
| Noto Sans Syriac   | `NotoSansSyriac-{Regular,Bold}.woff2`                                 | SIL OFL 1.1                                                                                      | github.com/notofonts/syriac (syriac subset via fontsource)   |
| Noto Sans Syriac Western | `NotoSansSyriacWestern-{Regular,Bold}.woff2`                    | SIL OFL 1.1                                                                                      | github.com/notofonts/syriac (syriac subset via fontsource)   |

Georgia (referenced in `--font-serif` and used for long-form prose) is
NOT bundled — it's a Microsoft proprietary system font installed on
macOS, Windows, iOS, and Android. The `--font-serif` stack falls back to
Cambria → Times New Roman → generic `serif` on platforms without Georgia.
