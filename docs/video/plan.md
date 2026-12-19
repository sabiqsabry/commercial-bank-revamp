# Demo video plan: ComBank Refresh (UNOFFICIAL concept)

Written 19 Dec 2026. Nothing has been recorded or rendered yet. This is an engineering review, not legal advice.

## 0. Decisions in short

- Make all three videos in **HyperFrames**. Not Remotion, so team size does not block anything.
- **Music and sound effects: synthesise our own** with Python and ffmpeg. No downloaded tracks, no system voices, no voiceover by default.
- **One shared footage library** (web with Playwright, iOS with `simctl`), recorded once in light and dark.
- **"Before" views are schematic drawings we make ourselves.** No pixel from `combank current look/` appears in any video, even blurred.
- Every frame carries a small label: **Unofficial redesign concept · demo data**.
- Deliver **MP4 files only**. Do not hand over the video source project.

## 1. Tools reviewed

Shallow clones, read only; nothing was installed or run from them. Clones are in
`/private/tmp/claude-501/s/888915457929/scratchpad/repos3/` (temporary). Licences were read from each repo's licence file.

| Tool | What it is | Licence | Account, key, payment or upload | Use? |
|---|---|---|---|---|
| [hyperframes](https://github.com/heygen-com/hyperframes) | Renders HTML/CSS/JS animation to MP4 locally | Apache-2.0; third-party parts listed in `CREDITS.md` | None for local render. HeyGen Studio, catalog, cloud render, `share` and its voices need sign-in (some paid). Has telemetry | **Yes**, local CLI only |
| [remotion](https://github.com/remotion-dev/remotion) | React video framework | Custom Remotion License (source-available) | No key needed to run locally. Company licence is paid | **No** (see 1.1) |
| [brag](https://github.com/latent-spaces/brag) | Agent skill for ~20 s social launch videos | MIT. Bundled music is **CC BY 4.0** (Sascha Ende), not MIT | None locally; its hosted site letsbrag.app would receive our link | No. Tone and length are wrong for a bank pitch, and the music needs credit |
| [yt-dlp](https://github.com/yt-dlp/yt-dlp) | Video/audio downloader | Unlicense; bundled executables are GPLv3+ | None | **No.** We download no music or video |
| [apify-mcp-server](https://github.com/apify/apify-mcp-server) | Connects agents to Apify's hosted scrapers | MIT | **Apify account and token**, paid usage, data goes to their cloud; telemetry | **No** |
| [anatomy](https://github.com/wheresryan22/anatomy) | Skill that draws interactive isometric explainer figures | MIT | None (needs Node and Chrome) | No. A plain layer diagram suits the tech video better |
| [emilkowalski/skills](https://github.com/emilkowalski/skills) | Written guidance on UI animation | MIT | None | Read as a motion checklist only; not installed |
| [ffmpeg-skill](https://github.com/kajisho5/ffmpeg-skill) | Python wrappers around local ffmpeg | MIT | None; its privacy file says nothing is uploaded. Optional speech models download | Optional. Plain ffmpeg covers our needs; review a script before running it |
| [earshot](https://github.com/Leonxlnx/earshot) | Generates sound effects in code | MIT; says its source recordings are CC0 or public domain | None for making sounds. Extras download ~1.1 GB of models; `llm` extra needs a Gemini key | Optional fallback for foley, in a local venv. Its recording credits were not audited |
| [rembg](https://github.com/danielgatis/rembg) | Removes image backgrounds | MIT code; **each model has its own licence** | Models download on first use; some options are cloud APIs | No. UI captures need no cut-outs. `bria-rmbg` is, as far as I know, non-commercial without a BRIA licence |

### 1.1 Remotion licence

`LICENSE.md` allows free use by individuals, for-profit organisations with **up to 3 employees**, non-profits and evaluators. Others need a company licence.

The [FAQ](https://www.remotion.dev/docs/license/faq) (read 19 Dec 2026 through an automated fetch; confirm before relying on it) says:

- If the client receives only the MP4, only our headcount counts.
- If the client owns or operates the Remotion project, both headcounts are added, so a bank would need a licence.
- Freelancers or another agency operating it on the same project count towards our total.

NOVUSIAN's team size is **not confirmed**. HyperFrames avoids the question.

### 1.2 HyperFrames conditions

- Needs Node 22.19+ (we have 24.2.0) and ffmpeg (9.0.2). It will need a headless Chrome.
- Install it pinned inside a new `video/` folder (`npm i -D hyperframes@<exact version>`), not globally. Do not run `skills add` or `skills update`.
- Set `DO_NOT_TRACK=1`, `HYPERFRAMES_NO_TELEMETRY=1`, `HYPERFRAMES_NO_UPDATE_CHECK=1`, `HYPERFRAMES_NO_AUTO_INSTALL=1`.
- Never run `auth login`, `share`, `cloud render` or `media-use` generation. These can send project material out.
- Do not use catalog blocks. Some have assets whose origin is "to be confirmed".
- GSAP, if used, is under the [GSAP Standard License](https://gsap.com/standard-license): free for commercial use, not open source, and barred from tools competing with Webflow's animation builder. CSS or Web Animations are enough for most scenes.

## 2. Audio

**Approach: make everything ourselves.**

| Item | How |
|---|---|
| Music bed | A Python script (numpy is installed) writes a WAV: soft pad, plucked notes, light percussion. Fixed random seed, one variant per video |
| Sound effects | Same script: tap, sheet open, swipe, confirm, success chime (two notes), transition |
| Mix | ffmpeg: fades, music ducked under effects, `loudnorm` to -16 LUFS, true peak -1.5 dB, AAC 48 kHz stereo |
| Record | Keep the script and a line in an asset register: file, made by us, date, seed |

Tempos: A 96 BPM, B 80 BPM (quieter, under reading), C 110 BPM. Cuts land on beats. Do not imitate a real song or the bank's own jingle. Each video must also work with sound off.

**Voiceover: none.** The macOS licence on this machine limits system voices to "personal, non-commercial use", so `say` must not be used in a delivered video. If narration is wanted, a team member records it.

**If synthesised music is not good enough:** use only CC0 audio, and save proof for each file (source page URL, the licence statement as PDF or screenshot, date, file hash). "Royalty free" is not CC0. Nothing is to be downloaded until that record can be made.

## 3. Shared footage shot list

Raw files go in `video/footage/` (git-ignored). Record each shot **twice, light and dark**, with the same script so they can be wiped or split-screened.

### 3.1 Capture method

**Web**
- A separate capture script; do not change the existing e2e tests. Serve with `npm run build && npm run preview` (port 4173). Sign in `demo` / `demo1234` / `123456`.
- Frame: CSS viewport **1440×810**, shown at 1920×1080 or larger. Phone-web shot: 390×844.
- Quality: Playwright's `recordVideo` is fine for drafts. For finals, step time and save PNG frames at `deviceScaleFactor: 2` (2880×1620), which leaves room to zoom. **Test this first:** faked timers may not drive CSS transitions; if so, slow animations through the browser's animation controls and speed up in the edit.
- Theme: set `colorScheme`, or `localStorage['cb.prefs'] = {"theme":"dark"}`. Hide the OS cursor and draw our own.
- Reload between takes; it resets the mock data.

**Mobile** (iPhone 18 Pro simulator `CD93731E-4735-4AA8-800D-858A5CF43ACD`, currently booted, 1206×2622)
- New `integration_test/video_*.dart` files modelled on `motion_test.dart`, started by a copy of `tool/record.sh` (`REC:start` / `REC:stop` around `xcrun simctl io <udid> recordVideo --codec=h264`).
- `support.dart` `start()` forces the light theme; add a theme argument for dark takes.
- Tidy status bar: `xcrun simctl status_bar <udid> override --time 9:41 --batteryState charged --batteryLevel 100`.
- Print `REC:tap <x> <y> <ms>` for each tap so the composition can draw touch dots (the recording shows none).
- `recordVideo` frame rate varies; convert to constant 60 fps with ffmpeg. Simulator builds are debug builds, so animations may stutter. If they do, record with Flutter's `timeDilation` set to 2–4, scale the waits to match, and speed up in the edit.

### 3.2 Shots

| ID | Surface | Shot | Shows |
|---|---|---|---|
| M01 | iOS | Splash capsule, onboarding, sign in, simulated Face ID | Launch motion; faster access |
| M02 | iOS | Home: staggered entrance, balance hide/show, quick actions, recent activity | Overview |
| M03 | iOS | Dock morphs into action menu and back | Signature interaction |
| M04 | iOS | Pay → To someone → saved payee → keypad amount | Simple transfer |
| M05 | iOS | Review: from, to, fee, total, arrival → confirm → authorise → success and receipt | Trust |
| M06 | iOS | Account history: search, filter, transaction detail | Payee-first history |
| M07 | iOS | Cards carousel, freeze/unfreeze, limits | Card control |
| M08 | iOS | Bill payment to a saved biller | Bills |
| M09 | iOS | QR pay (simulated scanner; labelled "Proposed") | New capability |
| M10 | iOS | Insights: category spend, month in/out, chart wipe | Insight |
| M11 | iOS | Settings: theme switch, larger text and simple view, devices list | Dark mode, access, security |
| M12 | iOS | Insufficient funds and daily limit refused on the form | Errors caught early |
| W01 | Web | Sign-in, code paste, post-sign-in splash | Paste and autofill allowed |
| W02 | Web | Dashboard with rail navigation and entrance | Portal overview |
| W03 | Web | "New payment" morphs into action panel | Motion parity with mobile |
| W04 | Web | Other-bank transfer: rail, fee, arrival, review, receipt | Core journey |
| W05 | Web | Account history: search, filters, detail drawer, statement request | Desk work |
| W06 | Web | Cards: freeze, limits | Parity |
| W07 | Web | Open fixed deposit with maturity preview; loan schedule | Deposits and loans |
| W08 | Web | Insights charts | Insight |
| W09 | Web | Keyboard only: `/`, `n`, arrows, `Esc`, visible focus | Accessibility |
| W10 | Web | Phone browser: bottom bar, More sheet, payment | Responsive |
| W11 | Web | Unknown-outcome screen (transfer note `timeout`) | Safe failure |
| W12 | Both | Reduced motion on | Accessibility |

### 3.3 "Before" views (videos B, and two cards in A if wanted)

**Never use the files in `combank current look/`** in any frame, project folder or export. They hold real names and account numbers. Blur and black boxes are rejected too: easy to miss a field, and blur can be reversed.

Instead, draw **schematic recreations** in HTML:

- Grey-box layout in one neutral style, with only the colours needed to show a measured contrast issue.
- Obviously fake content: "Customer name", "•••• •••• 0000", "LKR 0.00". No real value retyped, no promo artwork, no bank photography, no logo.
- Caption on each: **Simplified recreation of the current app (v1.22.0), not a screenshot**.
- Someone checks each drawing against the source locally for fairness, so no issue is exaggerated.

| ID | Recreation | Audit item |
|---|---|---|
| R1 | Home headed "Favourites": balance tiles, no total or recent activity | B4, B6 |
| R2 | Long payment form: pale labels, orange button, banner inside the form | B1, B2, B14, B15 |
| R3 | History rows titled by transfer type, expanded raw fields | B8, B10 |
| R4 | Icon-only controls | B11 |

The web portal has no "before" picture: the audit only read its public sign-in templates, never rendered or signed in. Use a plain text card for it.

## 4. Three video concepts

All 1920×1080, H.264 MP4, built in HyperFrames from the same footage. Font: Inter (OFL). Colours from `shared/tokens.json`. Copy is sentence case with no hype.

| | A. Product film | B. Five everyday moments | C. In the details |
|---|---|---|---|
| Audience | Senior management, first viewing | Management and product owners | Tech, design and security teams |
| Length | 75 s | 120 s | 100 s |
| Frame rate | 60 fps | 30 fps | 60 fps |
| Shape | Music-led, little text | Before → after, problem by problem | Slow-motion details and how it is built |
| "Before" views | None (or none beyond R2) | R1–R4 | None |

### A. "Calm, clear, exact" (product film, 75 s, 60 fps)

**Style:** large device frames on a soft surface; one navy hero moment; the logo's slant as the transition wipe; slow push-ins; at most one line of text per scene. The second half turns dark.

| Time | Picture | On-screen copy |
|---|---|---|
| 0:00–0:05 | Logo on calm blue, label visible | "A redesign concept for ComBank Digital" |
| 0:05–0:13 | M01 launch and sign-in | "Sign in with Face ID (simulated) or password" |
| 0:13–0:23 | M02 home, hide and show balance | "What you have. What you can do. What just happened." |
| 0:23–0:29 | M03 dock morph, one slow close-up | "Common actions in one place" |
| 0:29–0:41 | M04 → M05 transfer to receipt | "See the fee and arrival time before you send" |
| 0:41–0:48 | M07 cards, freeze | "Freeze a card yourself" |
| 0:48–0:58 | W02, W03, W04 in a browser frame; phone beside it | "The same experience on the web" |
| 0:58–1:06 | Light-to-dark wipe across M02 and W02; M10 charts | "Light and dark, designed separately" |
| 1:06–1:15 | End card: phone and browser together | "ComBank Refresh. Unofficial redesign concept. Developed by NOVUSIAN." |

### B. "Five everyday moments" (before and after, 120 s, 30 fps)

**Style:** editorial and calm. Schematic on the left labelled "Today", real prototype capture on the right labelled "Concept". Numbered callouts, text held long enough to read. Tone: "here is what could be easier", never "bad".

| Time | Picture | On-screen copy |
|---|---|---|
| 0:00–0:08 | Title | "Five everyday moments, and how they could be easier" |
| 0:08–0:14 | Method card | "Based on five app screenshots, public store reviews and the public web sign-in page. A concept, not a full audit." |
| 0:14–0:34 | R1 → M02 | "1. Checking your money" · "Today: balances, but no total or recent activity." · "Concept: total, named accounts and latest transactions together." |
| 0:34–1:00 | R2 → M04, M05, M12 | "2. Sending money" · "Today: one long form, with pale labels." · "Concept: a short form, then a review. Fee, route and arrival shown before you approve." |
| 1:00–1:04 | Contrast callout on R2 and the concept | "Label contrast: about 2.3 to 1 today, 5.5 to 1 in the concept (guideline: 4.5 to 1)" |
| 1:04–1:20 | R3 → M06 | "3. Finding a payment" · "Today: rows named by transfer type." · "Concept: payee, amount and status first. Details when you tap." |
| 1:20–1:32 | R4 → M07, M11 | "4. Staying in control" · "Concept: labelled actions. Freeze a card, hide balances, remove a device." |
| 1:32–1:46 | Text card → W01, W04 | "5. Banking on the web" · "Allow pasting one-time codes and password autofill." |
| 1:46–1:52 | M11 theme and larger text | "Dark mode, larger text and reduced motion" |
| 1:52–2:00 | Next steps | "Worth validating together: customer testing, security review, Sinhala and Tamil, integration." · unofficial label and credit |

Public store complaints (lockouts, late codes) are unverified anecdotes. Leave them out of the video, or raise them verbally as things the bank can check against its own data.

### C. "In the details" (motion and tech tour, 100 s, 60 fps)

**Style:** dark canvas, close crops, a timing label beside each interaction ("Spring, 240 / 16"), occasional real code excerpt, a simple layer diagram. Footage slows to 0.25× for details, then plays once at normal speed.

| Time | Picture | On-screen copy |
|---|---|---|
| 0:00–0:06 | Title over M03 | "How it moves, and how it is built" |
| 0:06–0:22 | M03 frame by frame, then W03 | "One motion, two platforms" · "Height and width use different springs" |
| 0:22–0:36 | M04 keypad, sheet, button enable | "Feedback for every input" |
| 0:36–0:48 | M05 authorise and receipt | "Success appears only after confirmation" |
| 0:48–0:58 | W11 and M12 | "If the outcome is unknown, we say so. No blind retry." |
| 0:58–1:08 | Token file drives a light/dark swap on M02 and W02 | "One set of tokens for both apps" |
| 1:08–1:20 | Layer diagram: screens → repository interface → mock, later bank systems | "Flutter and React. A real backend replaces one layer." |
| 1:20–1:32 | W09, W12, M11 larger text | "Keyboard, reduced motion, larger text" |
| 1:32–1:40 | Open items | "Simulated: Face ID and QR scanning. Still to do: translations, screen-reader and device testing, real integration." · unofficial label |

Take spring values and code from the shipped source, not from the motion specs alone. Run the tests before putting any test count or "passes" claim on screen.

## 5. Claims and checks before any video leaves us

- Do not claim screen-reader tested, secure, compliant, approved, or faster. None of that is established.
- Fees, rates, limits and arrival times are illustrative; show "Illustrative values" wherever one is readable.
- Label QR pay "Proposed". Do not show Sinhala or Tamil as finished.
- The logo is the bank's trademark, taken from a third-party mirror (`docs/research/brand-assets/SOURCE.txt`). Do not redraw or recolour it. Get the bank's permission and master file if it allows; keep the videos private to the pitch until then.
- Watch each final video frame by frame for real data, debug banners, notifications from the Mac, and missing labels.
- Do not upload drafts to online review, transcription or video services.

## 6. Build order

1. Set up `video/` with pinned HyperFrames; add `video/` output and footage to `.gitignore`.
2. Spike: one web and one iOS shot at final quality, plus a 10 s render with synthesised audio.
3. Freeze the app UI, then record all shots in both themes.
4. Draw R1–R4 and check them.
5. Build A first (it sets the look), then B and C.

Open questions for the team: who records voiceover if wanted; whether the client wants "before" views at all; NOVUSIAN headcount (only matters if Remotion is reconsidered).
