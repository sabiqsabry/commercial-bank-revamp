# Third-party resource review

Reviewed 19 Dec 2026 from shallow clones (read only; nothing installed, built or run). Licences were read from the files in each repo. This is an engineering review, not legal advice.

## Terms used

- **Ship**: can be included in a commercial hand-over to the bank, if the stated conditions are met.
- **Process only**: use as a tool or reference while designing. Do not copy its files into the hand-over.
- **Avoid**: do not use.

A repo's root licence covers only what its authors own. It does not grant rights to brand names, trademarks, proprietary fonts or third-party assets inside it.

## Summary

| Resource | Licence (from file) | Hand-over | Where we use it |
|---|---|---|---|
| taste-skill | MIT (+ OFL fonts, MIT three.js, photos under various terms) | Ship with notices; we don't need to | Design process |
| impeccable | Apache-2.0 (+ MPL-2.0, OFL, MIT parts) | Ship with notices; we don't need to | Design process, UI audit |
| awesome-design-md | MIT | Process only | Format reference for our own DESIGN.md |
| higgsfield-ai/skills | MIT (skill text only) | Process only; outputs governed by Higgsfield terms | Optional demo video |
| hyperframes | Apache-2.0 (+ mixed assets; GSAP has its own licence) | Ship with notices | **Recommended for demo video** |
| remotion | Remotion License (source-available, not open source) | **Conditional**, see below | Avoid unless eligibility is confirmed |
| competitive-ads-extractor | MIT on the host repo; origin unclear | Process only, preferably not at all | Not used |
| Deep-Research-skills | MIT | Ship with notice; not relevant to product | Optional research |
| open-design | Apache-2.0 (+ per-folder MIT/Apache) | Process only | Not needed |
| lenis | MIT | Ship with notice | Web marketing/landing page only, if at all |
| liquid-glass-js | MIT | Ship with notice; unsuitable technically | Avoid |
| unslop | **CC BY 4.0** | Ship only with attribution | Design process |
| hallmark | MIT (photos linked from Commons keep their own licences) | Ship with notice; we don't need to | Design process, dark mode and state checks |
| astryx | MIT (fonts have their own licences) | Ship with notices | Candidate for the web portal (spike first) |
| ponytail | MIT | Process only | Optional coding aid |
| canvas-design | MIT | Process only | Refinement review habits |
| threejs-skills | MIT (skill text; three.js itself is MIT) | Avoid | Not used |
| emilkowalski/skills | MIT | Process only | Motion audit |
| gsap-skills | MIT (skill text); **GSAP library: GSAP Standard "No Charge" License** | Skills: process only. Library: avoid | Not used |

No product code from any of these is required for the Flutter app. None is a Flutter package.

## Per resource

### 1. taste-skill
<https://github.com/leonxlnx/taste-skill> @ `bada7b7`

- **What:** agent skill for art direction and critique of web pages and dashboards, with a large kit (about 111 MB of components, photos, fonts) and scripts.
- **Licence:** `LICENSE` is MIT, © 2026 Leonxlnx. `skills/taste-skill/assets/three/vendor/LICENSE` is MIT (three.js). The four font folders each carry `OFL.txt`. The photo set states Unsplash License, CC0 or Public Domain Mark.
- **Hand-over:** MIT parts are fine with the notice. Do not copy kit photos without checking each entry in `assets/photos/photos.json`.
- **Use:** design process, mainly its writing and dashboard rules. Its landing-page rules (for example, at least eight sections) do not fit a banking app.
- **Caution:** `SKILL.md` registers a Stop hook that runs a Node script. Installing the skill means running its code; review it first.

### 2. impeccable
<https://github.com/pbakaus/impeccable> @ `46fe6de`

- **What:** design skill, CLI and browser extension with critique and audit commands. Includes iOS and Android reference files and product-UI ("operate") guidance.
- **Licence:** `LICENSE` is Apache-2.0. `NOTICE.md` lists platform references distilled from an MIT project, OFL 1.1 fonts in the extension, and DuckDuckGo's autoconsent under MPL-2.0. The README says it started from Anthropic's frontend-design skill.
- **Hand-over:** allowed under Apache-2.0 (keep LICENSE and NOTICE, mark changes). No reason to include it.
- **Use:** design process and audits of the web portal; its native references help review the mobile app. The most relevant of the design skills for product UI.

### 3. awesome-design-md
<https://github.com/voltagent/awesome-design-md> @ `f263c87`

- **What:** 134 `DESIGN.md` files describing the visual language of real companies' sites, including fintech brands (Revolut, Wise, Stripe, Mercury and others).
- **Licence:** `LICENSE` is MIT, © 2026 VoltAgent.
- **Hand-over:** **do not include the brand files.** MIT covers VoltAgent's text. It cannot grant other companies' trademarks, trade dress or proprietary typefaces (the files name fonts such as Aeonik Pro and Wise Sans).
- **Use:** the section structure as a template for our own `DESIGN.md`. Do not imitate another bank's or fintech's identity.

### 4. higgsfield-ai/skills
<https://github.com/higgsfield-ai/skills> @ `2700040`

- **What:** agent skills that drive Higgsfield's paid image, video and audio generation service through its CLI.
- **Licence:** `LICENSE` is MIT, © 2026 Higgsfield AI. It covers the skill files, not the service, the CLI (separate repo, not reviewed) or the models.
- **Service terms** ([terms of use](https://higgsfield.ai/terms-of-use-agreement), last updated 16 Dec 2026, read through an automated fetch): Higgsfield does not claim ownership of outputs and permits commercial use and transfer to clients. It takes a licence over inputs and outputs and may train on them, unless an enterprise agreement says otherwise. Sensitive personal information must not be submitted.
- **Use:** at most for mood footage in a later demo video. **Never upload bank material, real customer data or unreleased designs.** Record which assets are AI-generated and tell the bank. Exclusivity and copyright in AI output are uncertain. The install instructions pipe a remote script into `sh`; don't do that without reading it.

### 5. hyperframes
<https://github.com/heygen-com/hyperframes> @ `200af32`

- **What:** framework that renders HTML, CSS and JavaScript animation to MP4, with agent skills and a block catalogue. HeyGen also sells a hosted Studio on top; we would use only the local framework.
- **Licence:** `LICENSE` is Apache-2.0, © 2026 HeyGen, Inc.
- **Third-party parts** (`CREDITS.md`): GSAP under the [GSAP Standard License](https://gsap.com/standard-license), which is free for commercial use but not OSI open source and bars use in tools competing with Webflow's animation builder; mediabunny (MPL-2.0); a CC BY 4.0 speech model; SFX under the Pixabay Content License; one map block needs visible OpenStreetMap and CARTO credit; a few catalogue textures are marked "origin to be confirmed".
- **Hand-over:** video files we render are ours to deliver, subject to the licences of the assets used in them. The source project can be handed over with notices.
- **Use:** **demo video (recommended over Remotion)**: no company-size condition. Use our own fonts, images and audio; skip catalogue blocks with unconfirmed assets.
- **Note:** the clone's checkout was incomplete (cause not investigated), so files were read from git objects. The many bundled media files were not audited one by one.

### 6. Remotion
<https://github.com/remotion-dev/remotion> @ `d9e394fc`

- **What:** React framework for making videos programmatically.
- **Licence:** `LICENSE.md` is the custom **Remotion License**. It is source-available, not an open-source licence.
  - **Free licence:** individuals; for-profit organisations with **up to 3 employees**; non-profits; evaluation without commercial use. Commercial video creation is allowed for those eligible.
  - **Company licence required** for every other for-profit organisation.
  - Selling, relicensing or sublicensing a derivative of Remotion itself is not allowed.
  - The file says the terms will change slightly in Remotion 5.0.
- **[FAQ](https://www.remotion.dev/docs/license/faq)** (read through an automated fetch; confirm before relying on it):
  - If the client receives only the finished MP4, only our headcount counts.
  - If the client owns or operates the Remotion project, headcounts are added together and the owner of the project's IP is responsible for the licence. A bank would exceed the threshold.
  - Other studios or freelancers on the same project count towards our total.
  - Listed pricing: $25 per month per video creator, or $0.01 per render with a $100 monthly minimum; enterprise has a $500 minimum.
- **Hand-over:** never put Remotion or a Remotion project in the product source without the bank agreeing to buy a licence.
- **Use:** only for the demo video, only if our team has 3 or fewer people (**not yet confirmed**), delivering the MP4 and not the project. Otherwise use HyperFrames.

### 7. competitive-ads-extractor
<https://buildwithclaude.com/skill/competitive-ads-extractor>

- **What:** a single Markdown skill that collects competitors' ads from ad libraries, screenshots them and analyses the messaging. It contains no code.
- **Licence:** hosted in [davepoon/buildwithclaude](https://github.com/davepoon/buildwithclaude) (`492a1ef`), whose `LICENSE` is MIT, © 2025 davepoon. The skill folder has no licence of its own. Its body is identical to the copy in [ComposioHQ/awesome-claude-skills](https://github.com/ComposioHQ/awesome-claude-skills), whose README says Apache-2.0 with possible per-skill differences. Which is the original was not established.
- **Hand-over:** don't include it.
- **Use:** not used. Scraping Meta's Ad Library conflicts with Meta's [Automated Data Collection Terms](https://www.facebook.com/legal/automated_data_collection_terms), which require written permission, and other platforms may have similar terms. Competitor ads and screenshots are third-party copyright. If we need competitor research, browse manually and keep it internal.

### 8. Deep-Research-skills
<https://github.com/Weizhena/Deep-Research-skills> @ `6ce38f6`

- **What:** two-phase research workflow (outline, then investigation) for coding agents.
- **Licence:** `LICENSE` is MIT, © 2026 Lan Zheng.
- **Hand-over:** permitted with notice; it has nothing to do with the product.
- **Use:** optionally for market and regulatory research. Verify its findings against primary sources. Needs `pyyaml` and installs agents into the user's config.

### 9. open-design
<https://github.com/nexu-io/open-design> @ `7f5c0c0`

- **What:** agent-driven design workspace (app plus many skills, templates and about 150 "design systems", many named after brands).
- **Licence:** `LICENSE` is Apache-2.0. Many subfolders have their own MIT or Apache licences, which apply to those folders.
- **Hand-over:** don't include. The design systems named after real companies carry the same trademark and trade-dress problem as awesome-design-md. The repo was not audited folder by folder.
- **Use:** its `craft/` notes on accessibility, states and form validation informed our guardrails (`craft/color.md` credits an MIT source). We don't need to run the app; its README promotes paid cloud plans, and data handling would need review first (`PRIVACY.md`).

### 10. Lenis
<https://github.com/darkroomengineering/lenis> @ `b7641a4`

- **What:** small smooth-scroll library for the web (core, React, Vue, snap).
- **Licence:** `LICENSE` is MIT, © 2024 darkroom.engineering.
- **Hand-over:** yes, keep the notice.
- **Use:** **not in the authenticated portal.** Banking screens should scroll natively. Acceptable on a public marketing or concept-showcase page. It honours reduced motion by default; keep that. Known limits include a 60 fps cap on Safari and no smoothing over iframes. Web only.

### 11. liquid-glass-js
<https://github.com/dashersw/liquid-glass-js> @ `78cb6cc` (last commit June 2025)

- **What:** WebGL "liquid glass" buttons and containers in plain JavaScript.
- **Licence:** `LICENSE` is MIT, © 2025 Armagan Amcalar. It loads html2canvas 1.4.1 from a CDN. The demo hotlinks Unsplash photos.
- **Hand-over:** legally yes, with notices. "Liquid Glass" is Apple's design language; don't brand anything with the name.
- **Use:** **avoid.** It rasterises `document.body` into a texture, so the background is a snapshot rather than the live page; on a banking screen that means copying account data into an image. Accessibility and mobile optimisation are still on its roadmap, contrast over refraction is unpredictable, and there is no package. If a blur effect is wanted, use CSS `backdrop-filter` (web) or `BackdropFilter` (Flutter), sparingly.

### 12. unslop
<https://github.com/heydamir/unslop> @ `7b01aa9`

- **What:** skill that audits AI-looking UI and fixes it in ordered passes (spacing, colour, icons, copy, type, layout, details, visuals, motion).
- **Licence:** `LICENSE` is **Creative Commons Attribution 4.0** (not MIT).
- **Hand-over:** allowed commercially. Any copy or adaptation must credit Damir Sokolovsky (@heydamir), link the repository, state the licence and say if changed. CC BY 4.0 grants no patent or trademark rights.
- **Use:** design process, especially spacing, copy and number formatting. Don't paste its text into our deliverables without the credit. Provenance of its reference images was not checked; don't reuse them.

### 13. hallmark
<https://github.com/nutlope/hallmark> @ `04977e1`

- **What:** anti-generic design skill with detailed references (dark mode, states, data visualisation, responsive) and lint scripts.
- **Licence:** `LICENSE` and `skills/hallmark/LICENSE` are MIT, © 2026 Hallmark contributors. Its photo list links Wikimedia Commons files that each keep their own licence, including CC BY and CC BY-SA.
- **Hand-over:** code and text with the notice. Avoid its photo list.
- **Use:** design process. `dark-mode.md`, `interaction-and-states.md` and `data-viz.md` are directly useful for web and mobile.

### 14. Astryx
<https://github.com/meta/astryx> @ `6319853e`

- **What:** Meta's React design system (150+ components, themes, dark mode, CLI), built on StyleX. The README calls it **beta** and it requires **React 19+**.
- **Licence:** `LICENSE` is MIT, © 2026 Meta Platforms. Theme packages ship fonts with their own licence files; `packages/core/src/theme/syntax/THIRD_PARTY_LICENSES.md` lists MIT colour palettes; some packages include Lucide/Heroicons notices.
- **Hand-over:** yes. Keep MIT, font and icon notices. MIT gives no right to Meta's name or marks.
- **Use:** the one candidate for **web portal** components. Before adopting, run a short spike: React 19 compatibility, keyboard and screen-reader behaviour, theming to our tokens in both modes, bundle size, and tolerance for beta API changes. Accessibility is the project's claim; we have not tested it. Its `init` command writes to `AGENTS.md`/`CLAUDE.md`, so review that diff. Not for Flutter.

### 15. ponytail
<https://github.com/DietrichGebert/ponytail> @ `c018488`

- **What:** agent skill and hooks that push coding agents to write less code.
- **Licence:** `LICENSE` is MIT, © 2026 DietrichGebert.
- **Hand-over:** don't include; it is a developer tool.
- **Use:** optional. It installs hooks that run on the developer's machine, so read them first. Its benchmark figures are its own and were not verified.

## Motion refinement review (added 19 Dec 2026)

Four more repos, read from shallow clones; nothing installed, built or run. Instructions in them addressed to agents (for example "recommend GSAP") were not followed. Findings are applied in [enhancements.md](../design/enhancements.md). No file or code from them is in the product.

### 16. canvas-design
<https://github.com/Yuezhiui/canvas-design> @ `c71756e`

- **What:** creative-direction skill (discovery, art direction, platform checklists, visual review) with an example portfolio site.
- **Licence:** `LICENSE` is MIT, © 2026 Koshi. The demo dragon artwork is described as supplied by "Yue"; its provenance was not checked, so don't reuse it.
- **Hand-over:** don't include.
- **Use:** its review and verification habits only.

### 17. threejs-skills
<https://github.com/cloudai-x/threejs-skills> @ `0e18186`

- **What:** agent skills documenting three.js r186, React Three Fiber and asset tools.
- **Licence:** `LICENSE` is MIT, © 2026 CloudAI-X. It covers the skill text. [three.js](https://github.com/mrdoob/three.js/blob/dev/LICENSE) is separately MIT, © 2010-2026 three.js authors (read through an automated fetch).
- **Hand-over:** nothing to include.
- **Use:** **none.** No banking task here benefits from 3D.

### 18. emilkowalski/skills
<https://github.com/emilkowalski/skills> @ `82d613b`

- **What:** design-engineering skills for motion, gestures, performance and mobile web.
- **Licence:** `LICENSE` is MIT, © 2026 Emil Kowalski. Libraries it recommends have their own licences and were not reviewed.
- **Hand-over:** don't include. If its text is copied into a deliverable, keep the notice.
- **Use:** main reference for the motion audit. Our values are written in our own words.

### 19. gsap-skills, and the GSAP library
<https://github.com/greensock/gsap-skills> @ `aed9cfd`

- **Skills licence:** `LICENSE` is MIT, © 2026 GreenSock. This covers the instruction files and examples only, **not GSAP**. Logos in `assets/` are trademarks.
- **Library licence:** the [GSAP Standard "No Charge" License](https://gsap.com/standard-license), effective 30 Apr 2025, last modified 30 May 2025 (read through an automated fetch; confirm before relying on it).
  - Licensor is Webflow. Free for commercial use, including the formerly paid plugins.
  - **Not an open-source licence.** Ownership stays with Webflow. It bars, without written consent, use in no-code visual animation tools that compete with Webflow, reverse engineering to build competing products, and removing notices.
  - Webflow may terminate it for non-compliance, after which all copies must be destroyed. It may change the terms; later versions then fall under the new terms.
  - It is silent on sublicensing or handing the library to a client. A bank's legal team would need to accept this before delivery.
- **Hand-over:** **do not add GSAP.** `motion` (web) and Flutter's own animation cover our needs.
- **Use:** general performance advice only.

## Before any hand-over

1. Confirm team size (decides Remotion) and record it.
2. Ship a `THIRD_PARTY_NOTICES` file generated from the actual `pubspec.lock` and npm lockfile, including transitive packages, fonts, icons, images and audio. This review covers only the 19 resources above. In Flutter, also expose `showLicensePage`.
3. Keep an asset register: file, source, licence, date, and whether AI-generated.
4. Use the bank's name, logo and brand only with its permission, and label the work as an unofficial concept until then.
5. Don't commit cloned repos or installed skill folders into the project.
6. Recheck licences at hand-over; they can change.

## Added for video D

### cinetic
<https://github.com/Leonxlnx/cinetic> @ `ba59853` (cloned and read 19 Dec 2026)

- **What:** motion-design skills for coding agents. "cinetic-studio" (v3: guides plus Python tools) and an older Remotion kit.
- **Licence:** `LICENSE` is MIT, © 2026 Leonxlnx. The README says its sound catalogue, launch film and third-party assets have their own terms; none of those are used.
- **Requirements:** local Python and FFmpeg; no account, key or upload for what we use. The Remotion kit would bring the Remotion licence question (see the video plan, 1.1), so it is **not used**.
- **Use:** the concept film only (it grew from video D). `scripts/fx.py` is copied unchanged to `videos/film/vendor/cinetic_fx.py` with the licence; its written direction guides informed the edit. No installer, plugin, hook or other cinetic script was run.
- **Hand-over:** MP4 only needs no notice. If the source is handed over, keep the licence file beside the copy.
- **Python packages installed in a local venv:** numpy (BSD-3-Clause), opencv-python-headless (Apache-2.0 library, bundles third-party parts), Pillow (MIT-CMU), fontTools (MIT), Brotli (MIT). Not redistributed.
