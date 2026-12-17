<p align="center">
  <img src="docs/images/zack-icon.png" width="128" height="128" alt="Zack app icon: a wave-shaped Z">
</p>

<h1 align="center">Zack</h1>

<p align="center">
  <strong>Local push-to-talk dictation for macOS.</strong><br>
  Hold a key, speak, release: the text appears at the cursor. Recognition and cleanup run on your Mac, no cloud.
</p>

<p align="center">
  <a href="https://github.com/netclusive/zack/releases/latest"><img src="https://img.shields.io/badge/download-latest_release-0b65ae" alt="Download the latest release"></a>
  <img src="https://img.shields.io/badge/macOS-26%2B_%C2%B7_Apple_Silicon-494c53" alt="macOS 26 or later on Apple Silicon">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache_2.0-494c53" alt="License: Apache 2.0"></a>
</p>

## Highlights

- **On your Mac:** speech recognition with Parakeet Ultra, optional AI cleanup with Apple's on-device model and an
  optional term check with Whisper. Audio and text stay in memory.
- **German or English:** one dictation language per user. The interface is in German or English and follows the
  macOS language; other languages get English.
- **Self-corrections smoothed:** with AI cleanup on, Apple's on-device model smooths a dictation such as "Tuesday,
  no, Wednesday".
- **Your words:** a dictionary for terms and spellings, and text snippets you insert by name.
- **Code mode:** in editors and terminals, spoken file names such as "readme dot md" and case commands become code.
- **Careful with your data:** no dictation into password fields, the clipboard is restored after inserting, and
  logs hold no dictated text.

## Install

Zack needs macOS 26 or later on Apple Silicon; AI cleanup needs Apple Intelligence turned on.

1. Download the latest `Zack-<version>.zip` from the [releases page](https://github.com/netclusive/zack/releases).
2. Open the ZIP and move `Zack.app` to the Applications folder, then start it.
3. Allow Microphone and Accessibility when asked.
4. "Settings › Setup" offers the speech model for download (about 600 MB, see [Privacy](#privacy)).

## Using Zack

Zack lives in the menu bar. Hold fn (or the right Option key), speak, release, and the text is inserted into the
active window.

### Dictation

- Hold the key ("Settings › General › Dictation key"), speak, release: Zack recognizes the speech, applies its text
  rules (dictionary, snippets) and inserts the result at the cursor. A short tap is ignored, and pressing another
  key while holding cancels, so shortcuts such as fn + arrow keep working.
- Language ("Settings › General › Dictation language"): Deutsch or English. On first start Zack follows the macOS
  language; an existing installation stays German. The text rules, AI cleanup, code mode and snippets follow the
  language, and a change applies from the next dictation.
- AI cleanup ("Settings › General › AI cleanup of self-corrections"): if a dictation contains a
  self-correction such as "Montag, nein, Dienstag" or "Tuesday, no, Wednesday", Apple's on-device model smooths
  the sentence.
- Double-check terms ("Settings › General › Double-check terms", off by default): when Zack is unsure about a word,
  Whisper listens to the recording again with the terms from your dictionary and replaces only that word; the pill
  shows "Cleaning Up…" meanwhile. It checks prose dictations up to 30 seconds without a self-correction or snippet,
  and only while the dictionary has terms. Turning it on downloads a second model once (about 650 MB, see
  [Privacy](#privacy)) and loads it; the first load can take up to two minutes, until then dictations run unchecked.
- Pause playback ("Settings › General › Pause playback while dictating", on by default): if Spotify is playing when
  the pill appears, Zack pauses it and resumes it when the recording ends. Zack cannot tell a paused Spotify from a
  playing one directly, so after a dictation Spotify may also start if you paused it yourself up to about 2 seconds
  before. Other players, including YouTube in a browser, keep playing.
- Password fields: Zack does not dictate into them and shows a hint instead. While another app holds Secure Input,
  the menu shows "Secure Input Active"; dictation works, only canceling with another key does not.
- Changed field: if you click into another field or app while the pill shows "Recognizing…" or "Cleaning Up…",
  Zack does not insert there and shows "Field Changed · ⌃⌥V Inserts"; ⌃⌥V then inserts the text at the new place.
  This needs Accessibility and an app that reports its focused field; where an app reports none or answers too
  slowly, Zack inserts as before.
- Numbers, times and units (German): numbers from 13 are written in digits ("246", "5000", from five digits with
  dots: "12.500"), one to twelve stay words, and decimals become digits ("3,5"). A time with hours and minutes is
  written as "16:45 Uhr", whether you say "sechzehn Uhr fünfundvierzig" or the recognition writes "16.45 Uhr"; a
  range becomes "14:30 bis 15:40 Uhr". After a number, units become symbols ("5 m", "2 TB", "600 W",
  "100 Mbit/s", "3000 kWh", "13,5 %"), and a number before a unit is always written in digits ("zwei Terabyte"
  becomes "2 TB"). Times without minutes, "halb acht", ordinals, compounds such as "zwanzigjährig", phrases such as
  "Tausend Dank", units of time, "Euro" and "Grad" stay as spoken; "Grad Celsius" becomes "°C".

### Keyboard shortcuts

| Shortcut | Action |
|---|---|
| Hold fn or the right ⌥ (Option) key | Dictate (change the key in "Settings › General › Dictation key") |
| Esc | While the pill shows "Recognizing…" or "Cleaning Up…": cancel; nothing is inserted, the result is kept as the last dictation |
| ⌃⌥V | Insert the last dictation again at the cursor |
| ⌃⌥O | Replace the AI-cleaned or term-checked dictation just inserted with the rule text; after 10 seconds or once the text has changed, the rule text is copied instead |

The menu section "Last Dictation" has the same actions ("Insert", "Insert Without AI Cleanup"), plus "Copy" and,
after a failed recognition, "Try Again". A shortcut another app already holds is marked "(Shortcut in Use)".

### Settings and permissions

- The settings window ("Settings…" in the menu, ⌘,) has the panes General (language, key, microphone
  readiness, launch at login, AI cleanup, double-check terms), Dictionary, Snippets, Code Apps, Updates and
  Setup. If a permission or the speech model is missing, Zack opens it in Setup.
- Permissions: Microphone, and Accessibility for inserting with Cmd+V, for reading the text before the cursor and
  for canceling with another key. The key itself works without Accessibility; the text then stays on the
  clipboard.
- Model: Parakeet Ultra in `~/Library/Application Support/Zack/Models`. "Settings › Setup" moves a copy from
  zack-bench (`~/Library/Application Support/FluidAudio/Models`) or downloads it on click (about 600 MB). The app
  never downloads on its own.
- Term check model: Whisper large-v3 turbo in the same folder, under `models/argmaxinc/whisperkit-coreml` and
  `models/openai/whisper-large-v3`. Zack checks every file against the tested version before loading and deletes a
  copy that differs. Turning the switch off unloads the model and keeps the files; to remove them, turn the switch
  off, quit Zack and delete both folders.

### Microphone

- Readiness ("Settings › General › Keep microphone ready"): by default the microphone stays open for two minutes
  after a dictation, so the first words are not cut off; "Always" keeps it open, "Off" closes it after each
  dictation.
- Choice (menu "Microphone: <device>"): "Same as macOS" follows the system input; picking a device applies to Zack only
  and leaves the macOS default untouched. If the chosen device is not connected, Zack uses the macOS default and
  switches back as soon as the device returns.

### Files

`vocabulary.txt`, `snippets.txt` and `code-apps.txt` live in `~/Library/Application Support/Zack` and are created
with examples in the dictation language; existing files stay as they are when the language changes. Lines
starting with `#` are ignored. Edit them in "Settings › Dictionary / Snippets / Code Apps" or in any text
editor: Zack changes only the lines you edit, keeps comments and lines it cannot read, and reloads a file changed
elsewhere.

- `vocabulary.txt`: one term per line, which Zack writes exactly as given and passes to the recognition as a hint;
  it also recognizes a term written apart, with a hyphen or in other case, and, when dictating in German, a
  similar-sounding word the macOS spell checker does not know; `wrong => right` replaces a spelling.
- `snippets.txt`: one snippet per line as `Name => Text`, `\n` for a line break and `\\` for a backslash
  (a single backslash before any other character stays as written); dictating "Baustein <Name>" (English:
  "snippet <name>") inserts the text. Known limit: spaces at the start and end of a field are dropped.
- `code-apps.txt`: the apps for code mode (bundle IDs, or prefixes ending in `*`). In these apps spoken file names
  ("readme punkt md", English "readme dot md") and case commands become code, and short commands get no trailing
  period. The menu switches the current app on or off, "Settings › Code Apps" adds apps; the file is read again
  for every dictation.

## Privacy

- **Audio and text** stay in memory, the clipboard entry is marked transient and restored afterwards, and logs
  contain durations, engines and error types only. AI cleanup uses Apple's on-device model only; the term check
  runs Whisper on your Mac and gives it only the recording and your dictionary terms.
- **Text before the cursor** (needs Accessibility): Zack reads it to add a space and adapt capitalization, at most
  the 500 characters before the cursor, or the field text up to 100,000 characters if the app offers nothing
  narrower, and keeps only the current line of it. It stays in memory only, is never logged and is dropped when
  the dictation ends. Where an app does not expose it, Zack falls back to its last own dictation until the next key
  press, the next click or an app switch.
- **Microphone readiness:** while the microphone is open between dictations, Zack keeps the last half second in
  memory, continuously overwritten and never stored. When you press the dictation key, that half second becomes
  the start of the recording and is recognized with it, so words spoken just before the key press can appear in
  the text. macOS shows the orange microphone indicator.
- **Playback pause:** to see whether Spotify is playing, Zack asks macOS which apps are sending audio right now
  (app identifiers only, no titles). It pauses and resumes Spotify through MediaRemote, a non-public macOS
  interface. The app identifiers are neither stored nor logged; the log only notes that Zack paused and resumed. A
  macOS update may stop the feature without notice; dictation is not affected.
- **Network:** Zack goes online only for these things.
  - The model download you start in "Settings › Setup", from Hugging Face (USA). The request carries your IP
    address, the app and macOS version and your preferred languages. If `HF_TOKEN`, `HUGGING_FACE_HUB_TOKEN` or
    `HUGGINGFACEHUB_API_TOKEN` is set, it is also sent to Hugging Face as a token.
  - The term check model download, started when you turn on "Double-check terms", also from Hugging Face (USA),
    with the same data as the speech model download. No dictation is sent.
  - In official builds, the update check you allow. Feed and downloads come from GitHub (GitHub Inc., USA). A
    request carries your IP address, your preferred languages and the user agent `Zack/<version> Sparkle/<version>`;
    Sparkle sends no system profile.

## Updates

Official builds update themselves through [Sparkle](https://sparkle-project.org). On the second launch Zack asks
whether it may check for updates; the prompt has a checkbox for automatic installing. After you agree, it checks
once a day. The switches are in "Settings › Updates", "Check for Updates…" is in the menu:

- "Check for Updates…" (menu) and "Check Now" (settings) check right away.
- "Automatically check for updates" turns the daily check on or off.
- "Automatically install updates" downloads in the background and installs when Zack quits.
- "Update to <version>…" appears when an update waits (with automatic installing off); a click shows the update
  and its changes.

What a check sends is listed under [Privacy](#privacy).

## Development

Building from source, the quality gate, releases and the benchmark tool `zack-bench`, which compares recognition and
cleanup engines on a test corpus, are described in [docs/development.md](docs/development.md).

## License

Apache License 2.0, see [LICENSE](LICENSE). The Zack name and logo and the netclusive name and brand are not
licensed under it.

## Publisher

netclusive GmbH. [Imprint](https://www.netclusive.de/impressum),
[privacy policy](https://www.netclusive.de/datenschutz). No guaranteed support.
