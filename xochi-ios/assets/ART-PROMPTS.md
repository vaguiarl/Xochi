# Generated production artwork

Created with the built-in ImageGen tool, 2026-09-08. Original generated files remain unchanged; these project copies are the runtime assets.

## canal-dawn.png

Use case: stylized-concept. Production game asset, NOT a mockup. Create a gorgeous wide 3:1 prerendered 2.5D side scrolling game BACKGROUND PLATE of Xochimilco's chinampa gardens at dawn after rain. PS1/Final Fantasy VIII prerendered richness reimagined at modern cinematic quality: miniature diorama realism, tactile old stone bridges, distant colorful trajinera boats, abundant marigolds and bougainvillea, huge willows, mist, sunbeams, warm copper pink sky and luminous teal canals. Continuous left-to-right composition, eye-level side view; layers of atmospheric depth. Upper two-thirds richly detailed far bank architecture and tree silhouettes; lower third is calm open turquoise canal WATER with subtle reflections, no foreground land or playable platforms. Game adds foreground boats and platforms independently. Warm magical inviting, not ominous. Highest-quality painterly physically lit stylized 3D rendering. No text, no people, no characters, no HUD, no border, no big objects crossing the lower open water strip.

## xochi.png

Use case: stylized-concept. Production transparent game character sprite. Reference image establishes the identity of Xochi: soft very cute charismatic pink axolotl female character with cream belly, coral gills, large warm dark eyes, a tiny marigold tucked by her gill, small jade scarf, no armor, no weapon. Produce ONE complete full-body sprite, facing right in friendly energetic neutral standing side/three-quarter profile appropriate for side scrolling platform game, arms loosely out, both feet on baseline, tail curling left behind her. Smooth beautifully lit prerendered 3D miniature clay-and-velvet quality, clean readable silhouette simplified for a 70px tall in-game character, beautiful face. Fit entire tail/gills/feet within frame with minimal padding. Real transparent alpha background, no floor shadow, no ground, no typography, no UI, no panels, no additional poses. Match reference character identity but remove all sheet layout and other poses.

Character reference: xochi-soft-character-concept.png from the approved creative direction. Both assets were visually inspected before integration.

## xochi-actions.png

Use case: stylized-concept. Production transparent game sprite ATLAS for the exact pink axolotl in the reference. Square image, precisely 2 columns and 2 rows of equal-sized cells, no visible grid. FOUR sprites only, each completely inside its own quadrant, identical camera scale, feet baseline at 92% of cell height and horizontally centered. All face right in 3/4 side profile, full body including tail/gills. UPPER LEFT: running stride with near foot forward and far foot back, arms jogging. UPPER RIGHT: opposite running stride, far foot forward, near foot back, arms swapped. LOWER LEFT: joyous upward jumping pose, feet tucked, arms up, tail pointing down-left. LOWER RIGHT: sending a friendly water ripple with hands forward, leaning forward with feet planted; NO detached water effects and no weapon. Same cute charismatic Xochi identity EXACTLY as reference: pink velvet clay skin, cream belly, coral gills, marigold, jade scarf, huge warm dark eyes. Simplify fine details for 70px tall gameplay. Beautiful consistent prerendered 3D lighting and model; no extra figures, no text, no weapons, no ground, no shadows, NO opaque background: preserve genuine transparent alpha. Keep the four sprites separate with ample empty transparent gutter so every cell can be cropped by the game engine without clipping.

Reference: the production xochi.png sprite. Native AtlasTexture regions animate the original alpha image without raster edits.

## garden-quay.png

Use case: stylized-concept. A production TRANSPARENT foreground platform sprite for a beautiful 2.5D game, wide 3:1 image. One richly textured old Xochimilco canal stone quay segment, viewed straight from the side with a VERY narrow visible top ledge, aligned horizontally at 3 percent from top of image and stretching all the way left to right with straight ends for repetition. Below the ledge: old irregular warm grey and ochre stone blocks, damp moss and trailing ferns, tiny marigolds clinging to cracks, gorgeous soft baked sunlight from upper right, convincing depth and tactile miniature diorama prerendered realism. Stone wall fills image width and upper 75 percent image height with roots and loose vegetation below to a ragged lower edge. Topmost playable edge is a straight warm golden limestone lip; absolutely no objects or plants protrude above it. Fully transparent background around asset, no sky, no water, no floor, no characters, no text. Matching luminous dawn watercolor-like realism of the reference BACKGROUND but this new image contains only an isolated stone ledge foreground asset.

Reference: canal-dawn.png. Runtime texture regions align the stone lip to the physical platform surface.

## trajinera.png

Use case: stylized-concept. Production transparent side-scrolling game platform sprite. ONE low flat-bottomed Mexican trajinera boat HULL, side view perfectly horizontal, no canopy or posts, straight flat deck at the top, curved up pointed ends. Deep jade turquoise painted wooden sides with delicate coral pink flowers, golden marigold medallions, ivory and gold pinstripes, subtle chipped lacquer, real wood seams, rich miniature diorama prerendered 3D material under dawn sunlight. Readable simple silhouette; top deck is horizontal and unobstructed so a character can stand on it. Wide 3:1 composition with the boat spanning almost all the image width. Genuine transparent alpha around the boat, no water, no reflection, no cast shadow, no background, no character, no text. Match the reference dawn canal palette and realism. Entire boat in frame with minimal transparent margin.

Reference: canal-dawn.png. The native renderer aligns the deck with the collider; the painted hull moves with its platform.

## app-icon.png

Production iOS app icon, square, full bleed opaque background, no transparency, no rounded corners (iOS supplies the mask). Use exact Xochi character identity from reference: adorable pink axolotl, coral gills, warm huge dark eyes, cream face, little golden marigold by her gill, jade scarf. Close-up joyous face and gills, centered, fills 85 percent canvas, inviting charismatic expression. Beautiful soft prerendered 3D clay and velvet rendering, gentle sunlit highlights, clear simple silhouette legible at app icon size. Background rich jade teal with subtle luminous gold sunlight near upper right. No text, no border, no extra elements, no weapon.

Reference: production xochi.png. Export tools provide Apple's required icon sizes from this opaque master.

## Chapter 2: canal-moonwake.png (2026-09-12)

Generated with the built-in image-generation tool as a new landscape background; no existing asset was replaced. Original output: `~/.codex/generated_images/01a0815c-0016-7d63-8f22-917365abb900/exec-1b283ca6-aefc-4427-94d6-6475a0f2fb88.png`. Copied without raster edits into `assets/canal-moonwake.png` and visually inspected.

Prompt: A rich widescreen prerendered Xochimilco night canal, indigo sky and luminous moon, colonial garden walls, jacaranda and willow silhouettes, marigold islands and distant lantern-lit trajineras. Soft cinematic 3D/painterly environmental detail, welcoming rather than frightening. Open water across the bottom 30 percent for gameplay; no characters, text, UI or close platforms. Quiet foreground contrast for pink Xochi sprites, layered depth and warm reflections.

## Canal campaign plates (2026-11-28)

Three new plates use the same side-on framing as the dawn and moonlit canals. The lower water is open for the moving trajineras. Each plate is drawn behind the collision geometry with its original aspect ratio and a slow camera pan. Runtime copies use WebP with mipmaps.

| Asset | ImageGen direction | Source filename |
| --- | --- | --- |
| `canal-mercado.webp` | A sunlit Xochimilco flower market, warm ochre buildings and stalls along the far bank, bright flowers and green canal water. | `exec-17c14215-92b2-459e-a737-0d288bd5b24c.png` |
| `canal-espejo.webp` | A moonlit volcanic grotto, obsidian columns, mineral reflections and an opening onto the canal in the distance. | `exec-69e31cec-da75-4458-9f25-3b352fa0629a.png` |
| `canal-fiesta.webp` | A violet Xochimilco evening with strings of bulbs and papel picado, marigolds, a band in a lit arch and amber reflections. | `exec-8699a338-35ea-4b58-8258-abdcd46e2d4b.png` |

The source PNGs are in the same local generated-images directory as the Moonwake plate above.

## The mariachi and the chinampa neighbors (2026-11-28)

The built-in ImageGen tool produced two transparent pose sheets. The runtime atlases use registered feet, three poses per performer, 256 px cells and mipmaps. The band sheet is [mariachi.webp](mariachi.webp). The dancer and flower vendor share [chinampa-friends.webp](chinampa-friends.webp). Original images are `exec-afafd4d2-3fc8-43dd-b63b-a6e17469e6c2.png` and `exec-02435a25-87a6-40cb-819d-9976b3e47c6f.png` in the generated-images directory listed above.

**Mariachi pose sheet**

Production sprite animation sheet for Xochi, a beautiful Xochimilco side-scrolling game. A landscape 3:2 transparent PNG atlas, exactly THREE COLUMNS and THREE ROWS. Every cell is a separate complete full-body charming miniature musician standing on an invisible ground. Keep every figure, heel, hat and instrument completely inside its own cell with generous transparent margins. THREE different people, each drawn in three successive expressions of their playing gesture, same anatomy, scale, camera, costume, registered boots and identity down its column. Left column: a joyful young Mexican WOMAN trumpeter in a deep wine-red embroidered traje de charra with cream sombrero and gold trim, golden trumpet aimed to the right. Middle column: a smiling Mexican man playing brown violin under his chin with a bow, navy blue embroidered traje de charro and broad pale sombrero, turned slightly left. Right column: a stocky older mustachioed Mexican man in turquoise/teal charro suit and large ochre sombrero, plucking a very round warm wooden Mexican guitarrón, the neck clearly visible. Top row all start a musical phrase: trumpet bell level, violin bow pulled inward, guitarrón player hand raised by the strings. Middle row all playing enthusiastically: trumpet bell tilted up, violin bow extended outward, fingers strumming low. Bottom row a different emphatic performance accent: trumpet bell up higher, the violinist leans into a long stroke, guitarrón player leans back plucking. Make motion distinctly readable through elbows, instrument angle and posture, with boots staying planted. Original playful high-end hand-painted miniature 3D adventure models, tangible velvet, burnished brass, embroidered trim readable even at very small phone resolution, clean strong silhouettes and colored edge light, expressive kind faces. Figures a little stout for good platformer readability. Straight-on side-scrolling game view, full figure front-three-quarter view. Each figure on its own, not touching any other. Exact isolated 3 by 3 arrangement on real fully transparent alpha, no scenery, no floor, no shadows behind them, no grid lines, no captions, no words or watermark.

**Dancer and flower vendor**

Transparent production sprite atlas for the joyous Xochimilco festival in the Mexican platform game Xochi. Exactly two columns by three rows of six complete isolated full-body figures with generous real clear alpha between each sprite. Three animation frames for each of two repeat characters. All figures show full shoes and full head and never overlap cells. Left column: same young woman Mexican folklórico dancer, black hair with ribbon braids, luminous coral-red and saffron-yellow traditional ribboned Jalisco dance skirt, white lace collar and tiny dark shoes, beaming. Frame 1 top she holds skirt at sides showing its pleats, frame 2 middle she fans the left side outward and takes a small step, frame 3 bottom she swirls the skirt to the right like a flowering fan with a lifted heel. Right column: same smiling grandmother flower vendor from the canal, turquoise Mexican rebozo over cream blouse, dark blue skirt, brown skin, flower-adorned braid, small basket of cempasúchil on her left arm. Top she arranges the basket, middle she raises her right arm waist-to-head height offering one flower, bottom she throws a handful of golden petals up in greeting with ONE arm overhead, still holding her basket. Readable variation in pose in each column while feet stay on the same imaginary baseline; generous margin around arms and skirts. Cute tangible cinematic miniature 3D with richly colored embroidered cloth, handpainted warm highlights, friendly faces, and the tactile detail of a prerendered side-scrolling adventure. Clear silhouettes at tiny phone size; face three-quarters right. No instruments, no text, no panel borders, no people besides the two performers shown in three poses, no background, no floor, no shadow behind. Entirely transparent alpha cutouts.
