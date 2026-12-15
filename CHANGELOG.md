## Changelog

### 2026-12-15 (publish script, no change to the app)

#### Files changed
- Publish-ToGitHub.ps1 (new)
- Publish to GitHub.bat (new)
- Pack-ForGitHub.ps1
- Update-Studio.ps1
- README.txt
- CHANGELOG.md

#### What changed
- New Publish-ToGitHub.ps1 and Publish to GitHub.bat: install the newest update zip if there is one, run the checks and tests, show what would change on GitHub (changed, new, and removed files), then commit, upload, and confirm that GitHub has the new commit. It asks before it uploads, and -DryRun shows the changes without uploading. The commit message comes from the newest CHANGELOG entry.
- Publish-ToGitHub.ps1: when Git cannot reach GitHub because it is not signed in, the script now offers to sign in with the GitHub command line tool (gh) and tries again, for the copy, fetch, and upload steps. A new -SignIn option signs in and stops.
- Publish-ToGitHub.ps1: the comparison now lists every file as changed, new, removed, the same as GitHub, or ignored by .gitignore, shows the app's version number on GitHub next to the one being uploaded, and warns when the app is inside a folder on GitHub instead of at the top.
- Pack-ForGitHub.ps1 now includes LICENSE, has a -NoOpen option, and exits with code 3 when a test fails or the version numbers disagree.
- Update-Studio.ps1 now also installs Pack-ForGitHub.ps1, Pack for GitHub.bat, Publish-ToGitHub.ps1, and Publish to GitHub.bat from an update zip.
- README: the files list includes the publish script and its launcher.

### 2026-12-15 (Security blue, five-line stamp area, size controls, and Decorations, version 1.8.0)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- test_charges.js
- test_text_effects.js
- README.txt
- CHANGELOG.md

#### What changed
- Security blue: the NT Security Department header in the charge report and in both bundled Criminal Charges forms (so also Criminal Charges (Alt.)) now uses #2C6682, the darker blue the CDSW form uses, instead of the light #02cfe0. The Color popup keeps the game's exact Security color and gains a "Security blue (CDSW)" swatch.
- Stamp area: every stamp area now has exactly five blank lines under the "Place for Stamps and/or Signatures" label, with nothing after them, so stamps and signatures land directly under the line. The charge report and Criminal Charges (Alt.) had ten and now have five.
- Insert > Stamp area is now one click with no dialog. It adds the divider line, the label, and five blank lines to the end of the document. If the document already ends with a stamp area, that one is replaced, so there is only ever one. The blank-lines-above and blank-lines-below boxes, the label box, and the Signed / Date option are gone. The toolbar button no longer shows a dropdown arrow.
- New from template: the stamp area is the same five-line ending. The stamp space and stamp label boxes are gone; the Signed / Date line and Stamp area checkboxes remain.
- Bundled documents: the 14 that ended directly on the stamp label (the seven CC department communications, both NDA forms, and the five Unapproved forms) now have the five blank lines. The three AI Communication forms already had five lines under the label. CC Communication (Fake) still has two stamp boxes (ten lines) and is the one exception until it is decided which box to keep.
- Size controls: a reset button next to the Width slider (back to 510), a Height slider (150 to 1000, starting at 660), a Fit to text checkbox (on by default, so the window grows to show all the text as before), and a Default size button (510 wide by 660 tall, with Fit to text off). These replace the Game height checkbox. Height and Fit to text are remembered.
- New Insert > Decorations: 35 divider lines and ornaments with a live preview, a width in percent, an optional color, and an optional title in the middle. Classic and Block lines use only characters that the game's own documents contain (the thin, double, dotted, and double-and-thin lines among them). Keyboard lines and ornaments use plain keyboard characters. A Symbols group uses characters that are not in the game's documents and is marked to be tried in game first.
- Tests: version check 1.8.0; the stamp checks now require exactly five blank lines; new checks cover Security blue, the stamp area and Insert > Stamp area, the five-line ending of every bundled document, the size controls, and Decorations. The test sandbox now starts at the Stamp area banner.
- README: the For developers section is now For contributors (shorter, with a before-you-submit list), and the files list includes the GitHub packer.

### 2026-12-14 (plain-language comments, version 1.7.8)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- Sync-BlimpufAssets.ps1
- Update-Studio.ps1
- Sync Game Files.bat
- Update Studio.bat
- test_charges.js
- test_text_effects.js
- CHANGELOG.md

#### What changed
- Comments rewritten and added throughout in plain language, with examples, so someone who is
  not a programmer can follow and edit the code. No behavior changes.
- JavaScript: every function and data list now says what it does, what goes in and comes out,
  and how to add to it (documents, credits, charges, letter shapes, box styles, presets).
  init() starts with a guide to the patterns it uses, and each button's handler is labeled with
  the menu item or button it belongs to.
- CSS: a short guide to reading CSS, what each theme color is for, how to add a theme, and how
  the editor's two-layer coloring, the paper window, and the narrow-window layouts work.
- HTML: how toolbar buttons and menu items are connected, and the id prefix used by each popup.
- PowerShell: a "how to read this script" guide in both scripts, and explanations of the Git
  download options, when files are downloaded again, and how blimpuf-assets.js is built.
- Batch files: what %~dp0, %*, and pause do.
- Version 1.7.8; tests updated to match.

### 2026-12-14 (readable code, download only the needed game files, version 1.7.7)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- test_charges.js
- test_text_effects.js
- Sync-BlimpufAssets.ps1
- Sync Game Files.bat
- game-files.txt (new)
- Update-Studio.ps1 (new)
- Update Studio.bat (new)
- README.txt
- .gitignore
- CHANGELOG.md

#### What changed
- HTML, CSS, and JavaScript reformatted so lines stay under 100 characters, with comments for
  anyone editing by hand. The page lays out identically and behaves the same.
- Bundled documents are now stored one paper line per string; invisible braille blanks are
  written as \u2800. The embedded favicon and logo images are split into 76-character rows.
- Corrupted text: the internal mode name is now corrupt and the Format menu item id is
  corruptBtn.
- Criminal Charges (Fillable): the From line in the header is a signature field.
- Sync script: downloads only the game files listed in game-files.txt from GitHub (Git must be
  installed) instead of reading a local copy of the whole repo. Documents and paper textures are
  found by name, a folder check finds new printer forms next to known ones, and font definitions
  are found by name. Warns about listed files that moved and fonts nothing defines. New options:
  -List, -Refresh, -Branch, -GitHubRepo. -Repo still reads a local copy.
- Sync script: fixed "Argument types do not match" when writing blimpuf-assets.js in Windows
  PowerShell 5.1 (the font list is now created in a way that avoids the bug).
- New Update-Studio.ps1 and Update Studio.bat: apply an update zip (project files only, with
  backups outside the project folder), then rebuild the game data.
- Tests: version check 1.7.7; source checks ignore spacing and line breaks; the bundled documents
  are read by running their definition. Same checks as before, reformatted to be readable.
- .gitignore: also ignores game-source, engine-fonts, and blimpuf-sync-report.txt.
- README: setup now downloads the game files; documents game-files.txt and the update script.

### 2026-12-11 (code comments and developer notes, version 1.7.6)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- test_charges.js
- test_text_effects.js
- Sync-BlimpufAssets.ps1
- Sync Game Files.bat
- README.txt
- CHANGELOG.md

#### What changed
- Comments only; no behavior changed. The application code, CSS, and markup are identical to 1.7.5, apart from the version number.
- HTML: an overview of how the file is laid out, plus a comment for each region of the page and each popup dialog.
- CSS: explained the theme variables, labeled the sections that had been appended over time, and marked the rules that nothing uses any more (the old ribbon, the removed Game files chip, and the old actions group). Nothing was deleted.
- JavaScript: a table of contents at the top of the script, a comment on every function that lacked one, comments on the main constants (including what each PAPER_TYPES key means), and labeled sections inside init().
- Noted that chargeSummaryText is no longer used by the interface and is kept for its tests.
- Updated one stale comment to use the feature's current name, Corrupted.
- Tests: explained what each section checks and how the HTML is loaded, and updated the version check to 1.7.6.
- Sync script and batch file: comments for the helper functions and the less obvious steps.
- README: added a For developers section describing the file layout, where to find things, and how to run the tests.

### 2026-12-11 (Trimmed Unapproved documents, removed Game files status, GitHub prep, version 1.7.5)
#### Files changed
- Blimpuf-Paperwork-Studio.html
- README.txt
- test_charges.js
- test_text_effects.js
- .gitignore (new)
#### What changed
- Unapproved documents reduced from 28 to 5: Wizard Non-Aggression Agreement, Vampire Conduct Agreement, Mining Yield Report, Salvage Report, and General Incident Report. Removed the other Space Wizards Federation, Command, Security, Complaint, Clown, and Mime forms.
- Removed the "Game files" status chip from the top right of the toolbar. Asset loading is unchanged.
- README updated for GitHub: credits list the remaining Unapproved documents, test files listed.
- Added .gitignore so the generated blimpuf-assets.js (game fonts and art) and share\ copy are never committed.
- Tests updated for the removed NT Security headers.

### 2026-12-10 (Corrupted preview contrast fix, version 1.7.4)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md
- test_text_effects.js
- test_charges.js (version assertion only)

#### What changed
- Changed the Corrupted/Text Scrambler preview from a white background with inherited pale text to theme-aware foreground and background colors with a visible border.
- Ensured the Corrupted Light/Medium selector and Text Scrambler percentage slider respect their hidden state, so only the relevant control appears.
- Added regression checks for preview contrast and control visibility.

### 2026-12-10 (Corrupted text light and medium, version 1.7.3)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md
- test_text_effects.js
- test_charges.js (version assertion only)

#### What changed
- Added a Light/Medium selector to the Corrupted dialog. Light retains the original sparse, single-mark behavior; Medium affects more letters and occasionally adds a second combining mark.
- Text Scrambler remains separate and unchanged.
- Updated tests for both corruption levels and version compatibility.

### 2026-12-10 (Corrupted text and text scrambler, version 1.7.2)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md
- test_text_effects.js (new)

#### What changed
- Added Format > Corrupted and Format > Text scrambler, operating on highlighted text only.
- Corrupted (light) adds at most one Unicode combining mark to approximately 35% of Latin letters; no heavy mode.
- Text scrambler replaces 5–60% of Latin letters with a mixture of symbols and Unicode glyphs (default 20%).
- Both offer a rerollable live preview, character-count delta, and a paper-limit guard. SS14 markup tags remain untouched.
- Included automated tests for markup preservation, non-letter preservation, and effect output.

### 2026-12-10 (Suggested Sentencing on Criminal Charges (Alt.), version 1.7.1)
#### Files changed
- Blimpuf-Paperwork-Studio.html
- test_charges.js
#### What changed
- Criminal Charges (Alt.) now shows "Suggested Sentencing:" under the last crime section, above Actions Taken, using the same calculation as the charge report. Applies to both Show modes.
- Test added.

### 2026-12-10 (Readable dropdowns, ordered actions/reductions with Other, Alt. charge details, version 1.7.0)
#### Files changed
- Blimpuf-Paperwork-Studio.html
- test_charges.js
#### What changed
- Show and Report style dropdowns: text uses the normal text color instead of the dim label color, labels are bolder, and the menus have a visible border and hover/focus outline.
- Actions Taken and Time Reductions in the calculator are now vertical lists.
- Actions Taken ordered by escalation: Let go with a warning, Searched, Fined, Non-lethals used, Lethals used, Arrested for Sentencing, Other: [form].
- Time Reductions ordered by when they happen in a case: Turned self in, Cooperated with Security, Pleaded guilty, Good behavior, Other: [form].
- Lady Liliana's original forms: picking Lethals used or Other shows one notice listing what her form has no line for.
- Criminal Charges (Alt.): ticked charge lines end with ": [form]" for the officer to note what happened (both Show modes; unticked lines in All charges are unchanged).
- Calculator result line now reads "Suggested Sentencing" to match the paper.
- Tests updated for the new item order and added for the changes above.

### 2026-12-10 (Show notice for Lady Liliana's original forms, version 1.6.9)
#### Files changed
- Blimpuf-Paperwork-Studio.html
- test_charges.js
#### What changed
- When Report style is one of Lady Liliana's original forms, the Show dropdown is greyed out and a notice appears above the buttons explaining that her originals always list every charge and action, and pointing to Criminal Charges (Alt.) for used-only output. Switching back hides the notice and re-enables Show.
- Test added.

### 2026-12-10 (Used charges only hides unpicked actions and reductions, version 1.6.8)
#### Files changed
- Blimpuf-Paperwork-Studio.html
- test_charges.js
#### What changed
- With Show set to Used charges only, Actions Taken and Time Reductions list only the items picked in the calculator (ticked). If none are picked, that section is left off; Time reduced by only appears when a reduction is picked.
- Applies to Charge report (new), Criminal Charges (Alt.), and Insert summary. All charges still lists every item with picked ones ticked.
- Removed a doubled blank line when both sections are left off.
- Tests added; the 1.6.7 Alt. action test updated for the new behavior.

### 2026-12-10 (Show used or all charges, Lethals used, and signature/stamp area, version 1.6.7)
#### Files changed
- Blimpuf-Paperwork-Studio.html
- test_charges.js
#### What changed
- New "Show" dropdown in the charge calculator: Used charges only or All charges. Applies to Charge report (new) and Criminal Charges (Alt.). The choice is remembered.
- Criminal Charges (Alt.), used: only the charged lines appear in each kept section, re-bulleted so lone child charges are not indented under a missing parent. All: every section and charge, with applied ones ticked.
- Charge report (new), all: lists all 34 charges with applied ones ticked and given a Details field; used behaves as before.
- Actions Taken: "Stunned using non-lethals" is now "Non-lethals used", and "Lethals used" was added (charge report, Alt., and the popup).
- Lady Liliana's original forms still tick "Stunned using non-lethals" for Non-lethals used; picking Lethals used shows a notice since her form has no such line.
- Criminal Charges (Alt.) now ends with Officer Signature, Date, and the "Place for Stamps and/or Signatures" area with 10 blank lines, after her notes.
- Signature/stamp block is shared between the charge report and Alt. form.
- Tests added for all of the above.

### 2026-12-10 (Suggested Sentencing, Actions Taken, and Criminal Charges (Alt.), version 1.6.6)
#### Files changed
- Blimpuf-Paperwork-Studio.html
- test_charges.js
#### What changed
- Charge report: "Minimum - Maximum" is now "Suggested Sentencing" (report and Insert summary).
- Time Reductions are one box per line so the boxes and labels line up on the proportional paper font.
- Added an Actions Taken section to the charge report using Lady Liliana's wording (Searched, Let go with a warning, Fined for [form] Credits, Stunned using non-lethals, Arrested for Sentencing).
- The calculator popup now has Actions Taken and Time Reductions checkboxes. Picked items are pre-ticked with ✔ and the rest stay as clickable [check] boxes. Clear also clears these.
- Actions picked in the popup are also ticked on Lady Liliana's Fillable and printed-box forms.
- New report style, Criminal Charges (Alt.): Lady Liliana's fillable form showing only the crime sections that contain an applied charge, with the charge and picked actions ticked and "From:" as a signature field.
- Tests updated for the new label and added for the popup, pre-ticked items, and the Alt. form.

### 2026-12-10 (charge calculator readability and report styles, version 1.6.5)
#### Files changed
- Blimpuf-Paperwork-Studio.html
- test_charges.js
#### What changed
- Charge calculator readability: larger charge names, codes, and range badges; darker badge fills for contrast; solid row backgrounds; checked charges are highlighted and bolded; wider dialog so fewer names wrap.
- Added a Report style dropdown: Charge report (new), Lady Liliana's Criminal Charges (Fillable), and Lady Liliana's Criminal Charges (printed boxes). The choice is remembered.
- Lady Liliana styles load her form unchanged except for ticking the applied charges (fillable: [check] becomes ✔, printed: \[  ] becomes \[X]). Superseded charges in a linked chain stay unticked, per her form's "use most severe offence" rule.
- Tests cover the dropdown and confirm all 34 charges can be ticked on both of her forms, changing only the charge line.

### 2026-12-10 (charge report fixes and time reductions, version 1.6.4)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- test_charges.js
- CHANGELOG.md

#### What changed
- Minimum - Maximum now gives a real range for every combination. Linked charges collapse first, then unlinked charges stack: numeric ends add together, and Permanent confinement or Execution outranks any number of minutes. Charges with no listed range are named after the range instead of being guessed.
- The calculator popup shows the same Minimum - Maximum line as the report.
- Insert summary no longer says "Sentencing guidance"; it uses Minimum - Maximum and the time reduction section.
- Added a Time Reductions section to the charge report and Insert summary: checkboxes for Good behavior, Turned self in, Cooperated with Security, Pleaded guilty, and Other, plus a "Time reduced by" fill field.
- The four Unapproved NT Security forms (both wanted notices and both incident reports) now use a signature field for "From" in their header, matching the charge report.
- test_charges.js now expects version 1.6.4 and covers the new range logic, the screenshot case (22 min - Execution), reductions, and header signature fields. It replaces test_report.js.

### 2026-12-10 (charge report simplification, version 1.6.3)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md

#### What changed
- Charge report header now uses a signature field for the reporting officer.
- Replaced the lengthy sentencing guidance and explanatory paragraph with a compact Minimum - Maximum line; symbolic or missing ranges still avoid misleading numeric totals.
- Replaced the Incident Details and Evidence section with one Details [form] and one Witnesses [form].
- Preserved per-charge Details fields and the blank space beneath the stamp/signature label.

### 2026-12-10 (compact charge calculator, tooltips, and per-charge details, version 1.6.2)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md
- test_charges.js

#### What changed
- Rebuilt the charge calculator as five compact, color-coded code columns so all 34 charges are visible together on a desktop-sized window without scrolling the charge list.
- Removed the long source and rule paragraphs from the top of the calculator while retaining the compact `W`, `P`, and `E` sentencing legend.
- Removed visible category, lineage, and source badges from each charge row. Their useful context now appears in a hover tooltip along with a brief description or example.
- Added a severity progression to the charge rows and range badges: green (`1-XX`), blue (`2-XX`), red (`3-XX`), pink (`4-XX`), and violet (`5-XX`).
- Added a `Details` fill field after every applied charge in both **Insert summary** and **Create charge report**, giving officers room to record the specific conduct, item, victim, or other case detail.
- Kept all five code columns visible down to compact desktop/tablet widths by switching each charge to a two-line layout; very small phone widths fall back to two or one column and remain scrollable rather than becoming inaccessible.
- Expanded the charge regression tests to cover descriptions, the compact layout, severity colors, the reduced header, and per-charge fill fields.

### 2026-12-10 (verified charge calculator and report layout, version 1.6.1)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md
- test_charges.js

#### What changed
- Rebuilt the charge list from Lady Liliana's Blimpuf Criminal Charges form and preserved all 34 listed charges and ranges exactly, including Warning (`W`), Permanent confinement (`P`), and Execution (`E`) endpoints.
- Organized the calculator by code number (`1-XX` through `5-XX`) while still showing each charge's source category and linked lineage.
- Corrected the non-stacking rule: only charges explicitly drawn as one nested lineage suppress each other, and the most severe selected charge in that lineage applies. Charges that merely share a category remain independent and stack.
- Special sentencing endpoints are no longer converted to zero or added to minute totals. They are reported as exact ranges for separate review.
- Preserved and flagged two source-data issues rather than guessing: code `4-03` is used for both Treason and Corporate Negligence, and `5-04` Terrorism has no listed range.
- Added **Create charge report**. It creates a standard white-paper Security Charge Report with code-sorted applied charges, sentencing guidance, interactive fill fields, signature and date fields, and a stamp/signature area.
- Moved the usable blank stamp space below the words **Place for Stamps and/or Signatures** and increased it to ten blank lines.
- Added regression tests for all 34 charge entries, nested-lineage suppression, independent same-category charges, symbolic ranges, source gaps, code sorting, and generated-report fields and spacing.

### 2026-12-10 (box tool wrapping fix, version 1.5.1)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md

#### What changed
- Box selection now wraps long lines at spaces to fit inside the box on the current paper width, so paragraphs no longer stretch the borders past the paper.
- Formatting that continues across a wrapped line (such as [italic] on a whole paragraph) is closed at the end of each line and reopened on the next.
- Fixed formatting tags being duplicated on each following line when a boxed selection had a tag spanning several lines.

### 2026-12-10 (box tool and insignia fixes, version 1.5.0)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md

#### What changed
- Added Insert > Box selection (also "▢ Box" on the toolbar): draws a frame around the selected lines, like the Syndicate and AI stamps.
  - Frames: double, single, heavy, rounded, or block.
  - Options for frame color, side padding, blank lines inside the box, left or centered text, and monospace.
  - Spaces are measured in the paper font so the right edge lines up; monospace gives exact alignment for plain text.
  - Each boxed line keeps its own formatting, and shared indentation stays in front of the box. Ctrl+Z undoes it.
- Insignia library: stamp boxes that are only named after their document now merge when their art is identical, so the five identical Syndicate stamps appear once as "Stamp box (Syndicate)".
- Insignia library: "Logo only" no longer drops the color after the first line of a stamp box. Tags opened on one line now carry through to the following lines.

### 2026-12-10 (menu bar interface, version 1.4.0)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md

#### What changed
- Replaced the top-bar buttons and the formatting ribbon with a desktop-style menu bar: File, Edit, Insert, Format, Tools, View, and Help. Every earlier command is in a menu, with its shortcut shown beside it.
  - File: New, New from template, Open .txt, Save as .txt, Save as image, Save to My templates, Copy for SS14.
  - Edit: Undo, Redo, Find and replace, Select all, Name and credits.
  - Insert: fields, checkbox, bullet, Insignia, Stamp area, Block text, Fax header, Meta area.
  - Format: bold, italic, bold italic, monospace, dot matrix, all six headings, Color, Center line.
  - Tools: Variables, Charge calculator, Split pages, Markup problems.
  - View: Archive panel (checkmark), Theme (replaces the theme dropdown), Zoom in, Zoom out, Actual size.
  - Help: Tag sampler, Keyboard shortcuts, About.
- Added a slim toolbar under the menus for the most used actions: bold, italic, mono, a heading dropdown, color, bullet, Fill, Sign, Date, checkbox, Insignia, Stamp area, and Center.
- Shrank the header to one compact line with the logo, app name, menus, game file status, and Copy for SS14.
- Menus work like a desktop app: hovering across the bar switches menus while one is open, arrow keys move between items and menus, Alt plus the menu letter opens it, and Esc closes it.
- Popups opened from a menu appear under that menu's title; popups opened from the toolbar appear under the toolbar button.
- New shortcuts: Ctrl+S saves .txt, Ctrl+O opens a file, Alt+N starts a new document, and Ctrl+=, Ctrl+-, and Ctrl+0 zoom the preview.
- Added Help > About with the version and credits.

### 2026-12-08 (shorter forms, complaint, clown, and mime forms, version 1.3.0)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- Sync-BlimpufAssets.ps1
- README.txt
- CHANGELOG.md

#### What changed
- Shortened all 16 Unapproved forms to about half their length: fewer checkboxes, one-line warnings, and no repeated dividers around the title.
- Added five complaint forms under a NanoTrasen Human Resources letterhead: General Grievance, Noise Complaint, Complaint About Cargo, Complaint About Command, and Complaint About This Form.
- Added four Clown forms with a Clown Planet Embassy (HONK) letterhead: Prank Authorization Permit, Banana Peel Incident Report, Honk Pledge, and Formal Complaint About the Clown.
- Added three Mime forms with a Mime Guild letterhead: Vow of Silence, Statement on Behalf of the Mime, and Invisible Wall Incident Report.
- All new forms are by Sarpeadon under Blimpuf Documents > Unapproved. The HR, HONK, and Mime Guild letterheads are in the Insignia library.
- Fixed the sync script opening the wrong folder when finished. The file path is now quoted, so folders with spaces (like OneDrive - Syscon Inc) open correctly.

### 2026-12-08 (Security form names, version 1.2.1)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md

#### What changed
- Renamed the four wizard and vampire Security forms in the Archive to match the department-first naming used by Command and Cargo forms:
  - NT Wanted Notice: Wizard is now Security: Wanted Notice (Wizard)
  - NT Magical Incident Report is now Security: Magical Incident Report
  - NT Wanted Notice: Vampire is now Security: Wanted Notice (Vampire)
  - NT Vampire Incident Report is now Security: Vampire Incident Report
- The forms themselves still carry the NT Security Department header.

### 2026-12-08 (vampire forms, general incident report, SWF, version 1.2.0)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- README.txt
- CHANGELOG.md

#### What changed
- Renamed the Wizard Federation to the Space Wizards Federation in all four of its forms, and changed its letterhead logo to SWF.
- Added four vampire forms, written in plain terms like the NanoTrasen wizard forms:
  - Command: Vampire Conduct Agreement: no feeding without consent, only feeding from Medical's supply or a willing donor with a signed form, no harming crew, no turning others, no using unnatural abilities to influence, control, hide, or escape; signed by the crew member, Captain, Head of Security, and Chief Medical Officer.
  - Command: Blood Donation Consent Form: donor, recipient, method, amount, and Medical witness, with checks that consent was freely given.
  - NT Wanted Notice: Vampire: threat levels, observed behavior, and orders.
  - NT Vampire Incident Report: victim's condition, incident type, witnesses, description, and actions taken.
- Added a General Incident Report with a NanoTrasen letterhead: who, when, where, type of incident, people involved, witnesses, a written statement section, who was notified, and a signed declaration that the statement is true.
- All new forms are by Sarpeadon under Blimpuf Documents > Unapproved. The NanoTrasen letterhead is in the Insignia library.

### 2026-12-08 (NanoTrasen wizard forms in plain terms, version 1.1.1)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md

#### What changed
- Rewrote the five NanoTrasen wizard forms so they describe magic by its effects instead of naming specific spells or artifacts, since Command and Security would not know them:
  - Wizard Non-Aggression Agreement: no fires or explosions, no damage to the station, no harming crew or Command, no changing or controlling anyone's body or mind, no bringing things to life or summoning, no handing out weapons or magic items, no opening locked doors.
  - Wizard Equipment Declaration: the wizard declares what they can do (start fires, move instantly, pass through walls, transform people, and so on) and describes it in their own words; Command writes in what is permitted and forbidden.
  - Wizard Visitation Permit: revocation terms now cover harming crew, fires, station damage, and using magic on crew without consent.
  - NT Wanted Notice: Wizard and NT Magical Incident Report: threat levels and incident types are described by what crew saw.
- Wizard Federation forms still use the real spell and artifact names, since the wizards would know them.

### 2026-12-08 (SS14 wizard content, Command and Cargo forms, version 1.1.0)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- README.txt
- CHANGELOG.md

#### What changed
- Rewrote the wizard documents around SS14's wizard: the Space Wizard Federation, the Spellbook, spells (Fireball, Lightning Bolt, Smite, Forcewall, Knock, Blink, Ethereal Jaunt, Mind Swap, Charge, Summon Guns, Summon Magic), artifacts (Staff of Animation, Staff of Healing, Wand of Fireball, Wand of Polymorph, Wand of Locker, Teleportation Scroll, Wizard Hardsuit), robes and hat, and the Wizard's Den.
- Replaced Familiar Registration with a Polymorph Victim Record, since SS14 wizards polymorph crew rather than keep familiars.
- Added Command forms for wizards to sign, with a new Station Command letterhead:
  - Wizard Non-Aggression Agreement: no station damage, no harming crew, no destructive or crew-targeting spells, only non-damaging equipment, approved areas, escorts, and leaving when asked; signed by the wizard, Captain, and Head of Security.
  - Wizard Equipment Declaration: allowed and forbidden spells, declared artifacts, and equipment surrendered until departure.
  - Wizard Visitation Permit: purpose, valid times, approved areas, escort, and revocation terms.
- Added Cargo forms with a new Cargo Department letterhead:
  - Mining Yield Report: mining site, ore amounts by type, where it was delivered, hazards, and Quartermaster sign-off.
  - Salvage Report: team, source (magnet wreck, asteroid, expedition, derelict), recovered items, distribution by department, threats, casualties, losses, and contraband turned in.
- All eleven are by Sarpeadon under Blimpuf Documents > Unapproved. The Space Wizard Federation, Station Command, and Cargo Department letterheads are in the Insignia library.
- Moved "Other" choices onto their own lines so check lists no longer wrap mid-row on the default paper width.

### 2026-12-08 (tools and wizard documents, version 1.0.0)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- README.txt
- CHANGELOG.md

#### What changed
- Added a Tools group to the ribbon:
  - Fax header: builds the scrambled [meta][dots] Sent / Rcvd lines from a sender, recipient, and timestamp, with options for what to scramble. Inserting again replaces the existing header.
  - Variables: fill {NAME}-style placeholders across the document at once. Values are remembered, and the markup checker notes any unfilled placeholders.
  - Charges: tick charges from the Criminal Charges form and get the recommended sentence. Nested crimes in the same chain do not stack; separate crimes add up; permanent and execution outcomes are flagged. Can insert a charge summary.
  - Find: find and replace with match case (Ctrl+H).
  - Split pages: splits documents over the character limit into pages at line breaks, closing and reopening tags at each break, with optional "Page X of Y" lines. Copy each page or save them all as .txt.
- Added "Save image" to the top bar: saves the paper as a PNG at 2x size, using the game fonts when loaded.
- Added six wizard documents by Sarpeadon under Blimpuf Documents > Unapproved: Spellcasting License, Apprenticeship Contract, Federation Decree, Familiar Registration, NT Wanted Notice: Wizard, and NT Magical Incident Report.
- Added the Wizard Federation letterhead to the Insignia library.
- Insignias with the same art and name are now merged even if a subtitle differs, so the NT Security header appears once.

### 2026-12-08 (creator and editor credits, version 0.9.2)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- README.txt
- CHANGELOG.md

#### What changed
- Replaced the single "Author" field with "Creator" and "Editors" everywhere: the credits line under the document name, the edit popup, your templates, and Archive search.
- Credits now show on their own line under the document name, so long credits no longer get cut off. Click the line to edit.
- Built-in credits:
  - Syndicate Recruitment Offer and Official Syndicate Communication: Creator TrixxedHeart; Editors ItsMaitake, Lady Liliana.
  - Syndicate Operation - Takeover and Did You Know?: Creator TrixxedHeart (format), ItsMaitake (contents); Editors ItsMaitake, Lady Liliana.
  - Syndicate Operation - Borgification: Creator TrixxedHeart (format); Editors ItsMaitake, Lady Liliana; note that ItsMaitake modified the contents from various cyborgification forms.
  - Criminal Charges and Criminal Charges (Fillable): Creator Ruinedbun (original format); Editor Lady Liliana.
  - Lady Liliana's other 13 documents: Creator Lady Liliana.
- The five Syndicate credits come from the synced repo forms and are matched by form name, so they also appear in the shared single-file copy.
- Saved data from earlier versions that used "Author" is read as the creator, so nothing is lost.

### 2026-12-08 (shareable single file, version 0.9.1)

#### Files changed
- Sync-BlimpufAssets.ps1
- README.txt
- CHANGELOG.md

#### What changed
- The sync script now also writes share\Blimpuf-Paperwork-Studio.html: one self-contained file with the game fonts, paper art, documents, and printer forms embedded. Friends only need that file.
- The shared copy only includes the fonts paper uses (default text, bold, italic, mono, and all DotMatrix fonts) plus any font named by [font=...] in the documents. If the default font is not found under its expected name, it includes every font instead.
- Embedded text escapes "<" so documents can never break out of the HTML script tag.
- The sync script reports both file sizes and opens File Explorer on the shared copy.
- README: added a "Sharing with friends" section and a license note in Credits.

### 2026-12-08 (folders, drag and drop, document info, version 0.9.0)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md

#### What changed
- Printer forms now nest under one "Printer" heading with a folder per category, and category names are spaced out (for example "Inquiries and Appeals"). Blimpuf Additions and Blimpuf Emag Additions stay under Blimpuf Documents.
- Archive documents can be dragged onto any folder heading to move them, or onto another document to place them just before it. Moves and order are remembered in this browser.
- Added "+ Folder" to create your own folders (use "Parent > Folder" to nest one). Empty folders you created show a remove button.
- Added a "Reset layout" link that appears once anything has been moved, which puts every document back in its original folder.
- Attribution moved out of the Archive into a banner above the editor showing the current document's name and author. Click it to edit the name, author, and notes:
  - Bundled and synced documents: saved as an override in this browser, with a Reset button to restore the original.
  - Your templates: saved into the template itself.
  - New or imported drafts: saved with the draft and carried into "+ Save".
- "Save .txt" now uses the document name for the file name.
- "+ Save current" renamed to "+ Save" to fit next to "+ Folder".

### 2026-12-08 (Archive grouping, version 0.8.2)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md

#### What changed
- Archive now nests Blimpuf-specific categories under one "Blimpuf Documents" heading: AI Communications, CC Communications, CC Department Communications, NDA Forms, and Security Forms (by Lady Liliana), followed by Blimpuf Additions and Blimpuf Emag Additions from the repo.
- The Archive remembers which headings are open between sessions.
- Searching matches heading names too and opens every matching heading.

### 2026-12-08 (preview fix, version 0.8.1)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md

#### What changed
- Fixed the preview sometimes showing two close buttons and two paper headers. Two paper rebuilds could overlap (for example, loading a template that switches the paper type while another rebuild was still loading art), and both attached a window. Only the newest rebuild is now kept, and each rebuild uses its own elements.

### 2026-12-08 (Blimpuf documents by Lady Liliana, version 0.8.0)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- README.txt
- CHANGELOG.md

#### What changed
- Bundled 15 Blimpuf-specific documents by Lady Liliana into the app, so they appear in the Archive without the game files:
  - Blimpuf: AI Communications (Template, Warning, Appreciation)
  - Blimpuf: CC Communications (Fake)
  - Blimpuf: CC Department Communications (CDAA, CDE, CDGS, CDHM, CDL, CDR, CDSW)
  - Blimpuf: NDA Forms (Corporate, Private)
  - Blimpuf: Security Forms (Criminal Charges, Criminal Charges Fillable)
- Each Blimpuf category shows "by Lady Liliana", and each document's tooltip credits her.
- Spelling corrected: recieving/Recieving/Revieving to receiving/Receiving, vacinity to vicinity, Representive to Representative, ATTOURNEY to ATTORNEY, statue to statute, MAGISTRATES to MAGISTRATE'S, "can not" to "cannot", and a stray space before a period.
- Removed the "#Category" first line from each document, since it is not part of the paper.
- Their letterheads and stamp boxes now appear in the Insignia library (AI Core, CC departments, Magistrate's and Attorney offices, NT Security shield, AI Core and CentComm/Approved stamps).
- Insignias with the same art but different text beside it (the two NDA letterheads) are now kept as separate entries; stamp boxes without text are named "Stamp box (document)".

### 2026-12-08 (insignias and templates, version 0.7.0)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md

#### What changed
- Added Insert > Insignia: a searchable library of block-art insignias found automatically in the synced Blimpuf documents and printer forms (for example the Syndicate and CDSW logos), plus built-in CSD and NanoTrasen Representative insignias. Duplicates across documents are merged.
- Insignias insert as self-contained markup: color tags that were opened earlier in the source document are carried in and closed at the end.
- Insignia options: "Logo only" drops the text beside the logo, "Recolor" swaps every color except transparent ones, and "Center" pads each line with spaces.
- Added Insert > Stamp area: blank lines, a divider, and a centered "Place for Stamps and/or Signatures" label, with an optional Signed / Date line.
- Added Insert > Center line: centers the current line or selected lines with spaces for the current paper width and removes [center] tags, which Blimpuf does not support.
- Added "New from template" in the top bar: presets for NT-CC (NT-CC paper header, organization, blue classification line), CSD, NanoTrasen Representative, and plain documents, with title, dividers, body, and stamp area settings.
- Added "+ Save current" in the Archive panel to save documents as your own templates under "My templates", stored in this browser, with delete buttons.

### 2026-12-08 (full project package, version 0.6.0)

#### Files changed or added
- Blimpuf-Paperwork-Studio.html
- Sync Game Files.bat (new)
- README.txt (new)
- CHANGELOG.md

#### What changed
- Packaged the whole browser project in one zip so it can be unzipped in a single folder.
- Removed a duplicate "Signing as" popup that repeated the Name, Job, Date, and Shift time fields with the same IDs.
- Dots popup "Wrap selection" and the check-mark choices now use the standard themed button style.
- Added "Sync Game Files.bat" to run the sync script with a double-click.
- Added README.txt with setup and update steps.

### 2026-12-07 (wording, version 0.5.3)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md

#### What changed
- Subtitle now reads "SS14 Paperwork Creator, Starlight Forks".
- Removed the "Run Sync-BlimpufAssets.ps1" prompts from the status chip, Archive panel, and preview note.

### 2026-12-07 (block text transparency, version 0.5.2)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md

#### What changed
- Clear gaps now use [color=#0000], the short transparent form used by the "To SS14 Image" tool, instead of [color=#00000000]. Shorter output, same result.

### 2026-12-07 (block text without shading, version 0.5.1)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md

#### What changed
- Block text: new default gap mode "Clear", which fills empty pixels with fully transparent █ blocks. They keep the exact block width, so lines stay aligned with no visible shading.
- Light shade ░ and blank-character modes remain available.

### 2026-12-07 (block text generator, version 0.5.0)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md

#### What changed
- Added a Block text tool (Ink group, "▀▄ Block text") that turns typed text into block-character lettering like the CSD and CDSW logos, and inserts it at the cursor.
- Compact style packs two pixel rows per line with █ ▀ ▄ for 3-line lettering. Tall style uses one pixel per character for 5 lines, with solid or shaded fill.
- Options for gaps, letter spacing, size (via [font size]), and color, with a live preview.
- Warns when the lettering is wider than the selected paper, since the game would wrap it.
- Supports A to Z, 0 to 9, and . , ! ? - / : ' & + # ( ); other characters are listed as skipped.

### 2026-12-07 (themes and Blimpuf logo, version 0.4.0)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md

#### What changed
- Added a Theme picker with five themes: Station (default), Blimpuf, Forms Terminal, Syndicate, and Paper (light). The choice is remembered.
- Replaced the BPS diamond with Blimpuf's Smile sprite, drawn pixel-sharp, and used it as the browser tab icon.
- Toned down the interface: sentence-case labels, one-row formatting ribbon, quieter section headers, and no desk grid except in Forms Terminal.
- Editor tag colors, buttons, popups, and the desk background follow the theme. The paper preview stays game-accurate in every theme.

### 2026-12-07 (new look, version 0.3.0)

#### Files changed
- Blimpuf-Paperwork-Studio.html
- CHANGELOG.md

#### What changed
- New layout: top bar with file actions, grouped formatting ribbon, collapsible Archive panel, paper settings bar above the preview, and a "Signing as" popup.
- Markup editor color-codes tags; markup problems collapse into a status pill.
- Color menu: "hard to read here" renamed to "low contrast", with a note and tooltip.
- [dots] shows a dotted stand-in when the DotMatrix fonts are not loaded.

### 2026-12-07 (browser version 0.2.0)

#### Files added
- Blimpuf-Paperwork-Studio.html
- Sync-BlimpufAssets.ps1
- CHANGELOG.md

#### What changed
- Replaced the Python desktop app with a single HTML file that opens in any browser.
- Preview follows Blimpuf's paper code: 12 px Noto Sans in rgb(25,25,25), headings at 24/17/14 px bold, and style tags that replace the whole font.
- Paper window 510 px wide with 16 px edges (text wraps at 478 px), adjustable width, and 16 paper types from Blimpuf's prototypes.
- Added [dots], [dothead], [meta], [font], [bullet], [scramble], and [datetime]; Fill, Sign, Date/Time, and check buttons at game sizes, clickable to fill; "Stamped" view.
- Exact Blimpuf department colors; removed [center]; 10,000 character limit (12,000 for books).
- Sync-BlimpufAssets.ps1 builds blimpuf-assets.js from a local repo copy: fonts, paper art, documents, and printer forms.

### 2026-12-07 (Python version, retired)

#### What changed
- Python desktop app: startup fix, preview and color palette work, and bundled repository examples. Superseded by the browser version.
