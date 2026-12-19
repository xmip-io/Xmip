# Brand

What the Xmip mark and logo are made of, so the next change starts from the
same values.

## Files

| file | what it is |
|---|---|
| `xmip-x.svg` | The X mark as vectors: the master every PNG of the mark is rendered from. |
| `xmip-x.png` | The X mark, 1024 × 1024, transparent background. |
| `icon/xmip-x-<size>.png` | The X mark at 16, 32, 48, 64, 128, 256 and 512, each downscaled from the 1024 PNG with high-quality bicubic smoothing. |
| `xmip-logo.png` | The logo: the X mark followed by "mip", 888 × 403, transparent background. |
| `xmip-x.ico` | The Windows icon: the PNGs at 16 to 256 packed as they are, nothing redrawn. Made by `Sync-XmipEstate -Brand`. |
| `icon/xmip-x-<purpose>.ico` | The icon of each process Xmip starts: the mark at 16 to 256 with its purpose's badge in the lower right corner. Linked into each Rust executable with its version resource by its `build.rs`, so each System Tests image linked to one for an instance shows it too, and named by each .NET executable's `ApplicationIcon`. Made by `Sync-XmipEstate -Brand`. |
| `icon/xmip-x-<purpose>.png` | The same at 256, for what takes a picture rather than an icon: the desktop app's Windows icon. Made by `Sync-XmipEstate -Brand`. |
| `brand.toml` | Every surface that shows the mark or the logo, the copy it keeps and the file that names it; and each purpose's badge, its glyph as shapes. |

**Where it is used.** [`brand.toml`](brand.toml) lists every surface: this
README's repository, every executable Xmip builds (`xmip-service`, `xmip`,
`xmip-lsp`, the System Tests' four, `xmip-gui-web` and `xmip-operations`),
the VS Code extension, the PowerShell module, the desktop and phone app, and
the web GUI. A repository of its own cannot reach
this directory, so it keeps a copy; `Sync-XmipEstate -Brand` writes each copy
and the icons from what is here, and `test/Brand.Test.ps1` fails where a
surface does not name its mark, a copy differs, or an icon is not what the
mark and its badge make now. Change the mark or a badge here, run the
command, and every surface follows.

The [project presentation](presentation/README.md) also uses this logo.

The Operations executable's Windows MAUI icon preserves the PNG's transparency;
its icon background is transparent, as requested on 2026-12-16. The splash screen
keeps its own white background.
Its shared editorial source names the logo for both formats in the same manifest.

## Colors

| name | value | where |
|---|---|---|
| Brand lime | `#75c93b` | The mark and the "mip" letters. The accent color, `--brand` in the web GUI's `xmip.css`. Never a mood color. |
| Fold green | `#2a9e46` | The folded corner inside the mark's lower right arm in `xmip-x.svg` and its PNGs. |
| Logo greens | `#1e963c`, `#27ac3a` | In `xmip-logo.png`, sampled from the original drawing: the mark's fold, and the dot of the "i". |

## Badges

Every process Xmip starts carries the mark with a badge for what it does
(the owner, 2026-12-06: *Also the processes started by Xmip has to have the
Xmip icon. It would be great if the icon could have a sub icon. Sub icon for
what it does.*; ADR-0053, amendment 2026-12-06). The mark stays as drawn, each
size's PNG as `icon/` holds it. In its lower right corner the mark is cleared
in a gap and a disc of fold green sits there, the purpose's glyph cut out of
it, so the glyph shows whatever lies behind the icon and the badge needs no
color the brand does not have. The disc is 0.22 of the icon and a pixel in
radius, its gap 0.035 and 0.6 of a pixel, so a small icon gives it a larger
share; a line is never thinner than 1.25 pixels, so the glyph holds at 16.

| purpose | glyph | carried by |
|---|---|---|
| `node` | a hexagon | `xmip-service`, a node |
| `command-line` | a prompt and its cursor | `xmip` |
| `language-server` | the brackets of code | `xmip-lsp` |
| `web-view` | a globe | `xmip-gui-web`, the operations web view |
| `desktop` | a screen on its stand | `xmip-operations`, the Operations Desktop, on Windows |
| `test-roll` | play | `xmip-system-test-roll` |
| `test-cluster` | three dots | `xmip-system-test-cluster` |
| `test-node` | the hexagon with a dot | `xmip-system-test-node`, a simulated node |
| `far-end` | both ways | `xmip-system-test-external` |

Each glyph is shapes on the disc in `brand.toml`'s `[[badge]]`; the drawing
is `Xmip/Add-XmipIconBadge.ps1`, in PowerShell alone, so it is made alike on
every system. `Sync-XmipEstate -Brand -Preview <path>` draws every icon at
16, 32 and 256 on one sheet, on a light ground and a dark one, to judge a
badge by. The badges are drafts until the owner approves them.

## Shapes and type

- **The mark** is three shapes in brand lime: an upper V and two lower arms,
  with a gap between them. Its corners are rounded by a 8-unit stroke with
  round joins, on a 456 × 456 view box.
- **The logo** uses the mark as its X. "mip" follows with a 25 px gap, and the
  bottoms of the m, i and p stems sit on the mark's bottom edge; the p's
  descender drops below it.
- **The "mip" letters** are taken from the original logo drawing, not set from
  a font file. They are a thin geometric sans serif. The font they were drawn
  with is not recorded; Century Gothic is the closest installed match.

## How each was made

- The mark was redrawn as vectors from the original 456 × 456 PNG on
  2026-10-27, and rendered to 1024 × 1024 with Microsoft Edge in headless
  mode.
- The logo is the original 2026-09-28 drawing, edited on 2026-10-27: the
  letter X after the mark removed, "mip" moved down onto the mark's baseline
  and in to the 25 px gap.
