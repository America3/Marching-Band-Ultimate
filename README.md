<p align="center">
  <img src="Sources/AppAssets.xcassets/AppIcon.appiconset/AppIcon.png" width="136" alt="Heisman 27 sideline icon">
</p>

<h1 align="center">Heisman 27</h1>
<p align="center"><strong>OpenBowl by <a href="https://github.com/JohnJailbreak">@JohnJailbreak</a></strong></p>
<p align="center"><strong>College football in pixels. Play both sides of the ball, offline.</strong><br>
OpenBowl is the home of Heisman 27, an unofficial Swift adaptation of RBC 27 for iPhone and iPad. In active development.</p>

<p align="center">
  <a href="https://github.com/JohnJailbreak/OpenBowl/releases/latest"><img alt="Download the most recent unsigned build" src="https://img.shields.io/github/v/release/JohnJailbreak/OpenBowl?label=unsigned%20IPA&amp;color=217650"></a>
  <a href="https://github.com/JohnJailbreak/OpenBowl/actions/workflows/ios.yml"><img alt="iOS build and tests" src="https://github.com/JohnJailbreak/OpenBowl/actions/workflows/ios.yml/badge.svg?branch=main"></a>
  <a href="LICENSE"><img alt="BSD Zero Clause License" src="https://img.shields.io/badge/license-0BSD-176b54"></a>
  <img alt="iOS 16 and later" src="https://img.shields.io/badge/iOS-16%2B-25364b">
</p>

<p align="center"><a href="https://github.com/JohnJailbreak/OpenBowl/releases/latest"><b>Download for iOS</b></a> · <a href="#playing">Controls</a> · <a href="Sources/inspirational%20assets">Art gallery</a> · <a href="PORTING.md">Port status</a> · <a href="RELEASE.md">What's new</a></p>

<p align="center">
  <a href="Docs/Defense.png"><img src="Docs/Defense.png" alt="Texas at Florida State, with Cover 1 selected at midfield" width="49%"></a>
  <a href="Docs/Kickoff.png"><img src="Docs/Kickoff.png" alt="Florida at Florida State, kicking off in the snow" width="49%"></a>
</p>

<p align="center"><a href="#reuse">Reuse the project</a> · <a href="https://github.com/JohnJailbreak/OpenBowl/discussions">Discussions</a> · <a href="https://github.com/JohnJailbreak/OpenBowl/issues/new/choose">Report a bug</a> · <a href="CONTRIBUTING.md">Contribute</a></p>

## Pick a game

| Mode | Where to start |
| --- | --- |
| **Exhibition** | Choose College, NFL or High School, pick uniforms and set the weather. Call plays, throw, return kicks and switch defenders. |
| **Dynasty** | Recruit, edit the depth chart and play or simulate a season in FBS, FCS or Division II. |
| **QB Career demo** | Take a high school senior through Signing Day. |

Heisman 27 runs natively in landscape with UIKit and SpriteKit. The fields, rosters and game logic live on the device. Player movement, coverage, contact, audio and some screens still differ from RBC 27. Online head-to-head is outside the project scope.

## Install or update

1. Download the **unsigned IPA** from the [latest release](https://github.com/JohnJailbreak/OpenBowl/releases/latest). The source ZIP contains the project files.
2. Sign the IPA for your device with your usual sideloading tool, then install on iOS 16 or newer.
3. **Moving from 0.21.0 or earlier?** Starting with 0.22.0 the bundle ID is `com.openbowl.heisman27`. Keep the old app installed. Export each active slot under **Extras → Saves & Backups**, import the files into the new app and verify the saves before removing the old copy.

## Explore the artwork

[![Florida State home field, one of 427 college venues](Sources/inspirational%20assets/Fields/FBS/ACC/Florida%20State.png)](Sources/inspirational%20assets/Fields)

Browse [427 home fields](Sources/inspirational%20assets/Fields), [school marks](Sources/inspirational%20assets/Logos), [uniform colors and previews](Sources/inspirational%20assets/Uniforms) and [individual sprite frames](Sources/inspirational%20assets/Sprites). The [gallery guide](Sources/inspirational%20assets) explains pixel checks and credits. The college gallery stays outside the app bundle.

The [NFL gallery](Sources/inspirational%20assets%20%28nfl%29) includes the 32 NFL home fields, club marks, 186 uniform previews and broadcast examples.

## Playing

The app includes 427 home fields across FBS, FCS and Division II, plus neutral venues, rivalry fields and rain and snow overlays. Stadium art loads from the app, so switching schools does not need an internet connection. Most high schools still share a field design. An afternoon kickoff starts in daylight and moves toward sunset during the game. An evening kickoff starts at dusk and reaches full night by halftime.

1. Open **Play → Exhibition** to start in College. Tap **Switch to NFL**, **Switch to High School**, then **Switch to College** to cycle. Use **Change Team** to see up to 16 teams per conference. Blue stars show offense and red stars show defense. In College, tap the gold conference name to return to the list. In NFL, tap **AFC** or **NFC**, then pick one of the 16 teams. Each row is a division. Use the back arrow to pick a different conference. Pick uniforms and use **Stadium** to select a home field or the neutral Super Bowl. College and NFL remember separate stadium choices. **Home team** restores the stadium of player two. The exhibition wrench sets weather, drive direction, kickoff returns, quarter length and time of day. The main menu wrench still has the full settings list. Use **Play → Practice** for a repeatable passing drill.
2. Tap **Kick Off** to simulate the opposing return or **Receive** to field a kick. Tap anywhere to dismiss a quarter, possession or commentary card. With kick returns enabled, the returner tracks the ball automatically. After the catch, let the runner advance automatically or flick up or down to cut. Flick horizontally while still in your own end zone to take a touchback at the 25. The other team receives after halftime. Open **Roster** and tap the **KR** tag at the top left of an eligible RB, WR, DB or safety profile to handle both kickoffs and punts. This enables kick returns. Tap again to restore automatic selection. Dynasty saves the choice with the player. Exhibition uses the current roster only.
3. Pull back against the direction of play and release to throw. When attacking left, drag down and right to lead an upper receiver. When attacking right, drag down and left. Tap with a second finger while aiming to change pass type. Lead a receiver to catch in stride. If the first window closes, watch for a second break or a deep route continuing upfield. The pocket can collapse before the next opening. Slide back to the starting point and release to run with the quarterback. Tap the circled running back for a handoff. A forward dive gesture while the QB is more than 1½ yards behind the line and more than five yards from scoring takes a knee.
4. Runners advance automatically. Flick up or down to juke, back to stutter or toward the goal to dive. A forward flick into a single defender can start a truck. Direction follows the drive, so a left swipe dives when attacking left and slows you down when attacking right. With **Drag to run** on, keep a flick under 160 ms. Hold and drag to steer. On defense, choose **Call** and an optional disguise, tap a blue ring to snap, then drag to run. A released swipe keeps steering for about 0.62 seconds. Aim toward a ball carrier less than 9.25 yards away to track him for about 0.78 seconds. Tap **Switch** with another finger to cycle defenders. Double-tap to jump at a pass or dive at the ball carrier. Missed dives leave the defender on the ground. Tap a replay to skip it.
5. On fourth down, stay on offense or take the offered kick. **Punts, extra points and field goals** use the same two taps. Tap in the green for power. Release to start the rush. Tap again to lock direction before a defender reaches the ball. Red power skips manual aim. After punting, tap a coverage player and drag to pursue. On a **punt return**, tap the notice to start the snap. Watch the returner track the ball, then use the red ring to follow your player and cut behind a block.
6. In **Dynasty**, play or simulate weeks, train players, upgrade facilities and recruit. The **QB Career** demo follows a high school senior through Signing Day.
7. Tap the pause bars above the field. Use **Cam Zoom** to change the camera and **Replays** to cycle through Off, Dynamic and Every Play. The three controller rows are inactive on touch. Tap the white triangle to resume or **Game Paused** to open the box score and other match options.

### Practice a single play

In **Extras**, hold **Export Debug Log** for just over half a second, then choose **Build 75.1** to see all 13 drills. Builds with no new drills are gray. A short tap still opens the log. **Retry** restarts the same setup and **Drills** takes you back to the list. From there, the back arrow returns to build selection, then to Extras. Practice leaves your saves and exhibition teams alone.

| Choose | What to try |
| --- | --- |
| RB Wheel or 4th & 2 | Hold a pass. Follow the blue route out to the sideline and upfield, or check the outside coverage at the line to gain. |
| Protection or Rush the QB | Hold the ball against a blitz, then try rushing the middle yourself. |
| Pick Return or Punt Return | Follow the red ring and cut upfield. The punt notice waits for a tap. |
| Extra Point, Field Goal or Punt | Try a quick second tap, then wait on the next attempt to see a block. |
| QB Kneel or Kick Kneel | Flick forward before reaching the line or leaving your own end zone. |
| Incomplete or Quarter Card | Watch the ball bounce after the whistle, or tap near the edge to dismiss the card. |

### Music and Exhibition audio

Use the speaker button on Home, Play or Extras to mute or resume sound. Sound works in Silent Mode and follows the device media volume. The title has its own loop. The 57-track menu playlist keeps playing as you change tabs and select teams.

Play a **College Exhibition** to hear matchup introductions, down and distance, live calls, field voices, school chants, crowd swells and stadium announcements. Listen for rivalry and weather introductions, route-specific catches, drive recaps, individual milestones, fourth-down stops and overtime decisions. Quick snaps interrupt the previous call. Lead changes follow the confirmed score. School-specific calls and bands cover all 138 FBS teams. Other schools get general calls.

Pick **NFL Exhibition** for its own set of 12,936 offline recordings. All 32 clubs have touchdown, sack, first-down and win calls. The booth can name the runner, intended receiver, tackler, pass rusher or scorer when a recording matches the active player. Listen for an opening matchup, a previous-drive recap, weather, crowd reactions, individual cadence, return spots, the PA reading a tied score and the final sign-off. Stadium music and team traditions depend on the venue. Quick snaps clear queued commentary.

High school, Dynasty, Career, practice and full-game simulations stay silent during gameplay.

See the [audio guide](AudioArchive) to search the full recording index or rebuild the offline selection.

### Stadium Pulse

The home crowd gets louder on visiting third and fourth downs, after a sack and during a visiting field goal. **CROWD** appears above 60. **LOUD** marks a pressure situation before the snap. The meter can stay visible as the roar subsides because the game remembers how loud it was at the snap. An experienced quarterback can soften the effects on accuracy and catching. Crowd pressure can also speed up the kick meter.

**Options → Stadium Pulse** turns the feature on or off for the next game. The Exhibition wrench still contains the five game setup controls. iOS Reduce Motion suppresses camera shake and route movement. Audio and vibration follow their respective settings.

### Reading the defense

Watch the runner’s first cut. CPU runners compare openings ahead and on both sides. They can head for the sideline when they need to stop the clock or stay inside to protect a lead.

On defense, mix up your calls. After three snaps in the same situation, the opposing quarterback’s team favors routes that beat the coverage you’ve been using. Showing blitz can draw a quick throw into coverage. A quarterback who sees pressure still needs a passing lane. A faster quarterback can keep the ball or take off when a lane opens.

In the last minute of either half, an opponent with the lead favors runs. A tied or trailing opponent favors passes. A team down by nine or more can hurry up with 2:30 remaining.

When a defender dives into a runner from behind, the defender finishes the dive while the runner falls. Both slide in the direction of the hit. The referee spots the ball at contact. The same visual sequence can occur when an offensive player brings down an interception returner.

### After a pass

Watch the ball after a tip. It can stay in play for another catch or interception. On defense, switch toward the landing point and double-tap to jump as the ball comes down. To make a diving tackle, line up with the runner across the field. Upright tackles can take several frames to finish.

An incomplete pass bounces after the whistle. The down is already over.

**Interceptions are live.** When your defense catches the ball, the red ring follows your player toward the opposite end zone. Swipe toward that goal to dive, back to hesitate, or across the field to cut. If you throw a pick, drag to pursue with the selected player, tap **Switch** to change tacklers and double-tap to dive. The red **INTERCEPTION!** message clears while the play continues. Either team can score on the return.

After a tackle, tap the field to move on or let the players get up. **Stop Clock** appears once an offensive runner has the ball and your team has a timeout. Tap it once to spend a timeout immediately. The play stays live. The button disappears, “Time Out!” appears on the field and the clock stops at the whistle. A call after an in-bounds tackle returns the seconds that ran off since the whistle. One- and two-minute quarters give each team two timeouts per half. Three-minute quarters give each team three.

After a touchdown, choose **1 PT** to kick or **2 PT** to run another play. A successful two-point try shows **SCORED!!!** and the scorer’s name. When the opponent receives the kick, the game announces their field position and continues to defense. With replays enabled, tap to skip a replay.

## Roster and depth chart

Open **Roster** for a human team in Exhibition or from the season hub. Use the arrows to page through ten cards at a time. Blue cards show offense, red cards show defense and orange cards show specialists. Tap a card for the full name, condition, eligibility and current and potential attributes. The arrows on the profile move through the same card order.

**Bench** gives the next eligible teammate at that position the spot. Tap **Benched** to reverse it. **Swap** lets you choose a teammate at the same position. A missing starter gets a generic backup. The active lineup drives both team ratings and the individual movement, pursuit and blocking calculations. In Dynasty, active players earn XP from their game stats, training intensity and facilities. Season receiving totals follow individual players through swaps. Earlier saves retain anonymous receiving totals in Other / Prior. Spend 25 XP with **+** to improve a bar up to its limit.

**Extras → Saves & Backups** exports JSON compatible with NativePass saves. Import into an empty slot of the same mode. The website uses a different save format.

## Troubleshooting

<details>
<summary>Export a debug log and read a play timeline</summary>


Open **Extras → Export Debug Log → Save to Files**. Choose a location in Files. The app writes a timestamped text report you can read on Windows. The Credits button is still on Home and Play.

For a short report, use **Clear Log** before reproducing the problem. Confirming clears the local history and restarts the counters. Existing exports and game saves stay intact. Play until you see the issue, then export. If the app closed unexpectedly, reopen it and export before playing again. The last few events may be missing after a sudden exit.

The four counters cover this session. Plays counts field setups, including practice and pre-snap changes. Gaps counts field updates more than 50 ms apart. The file also includes recent sessions. Look for the quarter, clock and score near the incident, then follow the same play number through the timeline.

| Question | Search the text file for |
| --- | --- |
| Why did a swipe, throw or defender switch behave that way? | `INPUT`, `STICK`, `PASS` and the following `STATE` samples |
| What happened at the tackle or interception? | `LUNGE`, `CONTACT`, `WHISTLE` and `RESOLVE` |
| Was the crowd affecting the play? | `PULSE` for display, shake and pressure, and `STATE` for the effective value |
| Why did the clock run or the picture stutter? | `CLOCK`, `TIMEOUT`, `PERF`, `FRAME_GAP`, `THERMAL` and `MEMORY_WARNING` |
| How long did field setup or a checkpoint take? | `PREP` for `stadiumMs` and `SAVE` for `writeMs` |
| Did a save or import fail? | `SAVE` and `ERROR` for the operation and numeric code |

Recording runs locally in release builds. Three rotating files retain up to 1.5 MiB on disk. If writing fails, the latest events stay in memory until you clear the log or close the app. Reports include timestamps, device display and OS details, settings, team IDs, match events and relative game gestures. They omit player and coach names, typed text, file paths, device identifiers and save contents. Nothing uploads automatically. Review the report before sharing it.

</details>

## Building from Windows

Use **Fork** to propose changes or **Use this template** to start an independent project. Commit changes in your own copy and enable Actions there if needed. The [iOS workflow](.github/workflows/ios.yml) uses GitHub-hosted macOS runners for the Swift tests, Xcode build and IPA packaging. A successful main build publishes the unsigned IPA to Releases. Sign it for your iPhone using your usual sideloading method. A local Mac is optional.

The project targets landscape iOS 16 or newer. See [PORTING.md](PORTING.md) for the current limitations and how to test changes.

## Reuse

You can copy a single file, build a commercial game, change the code, or redistribute your own version. The [BSD Zero Clause license](LICENSE) requires no payment, attribution, license notice, permission request or publication of your changes.

This permission covers OpenBowl’s code, documentation, data and assets to the full extent that JohnJailbreak can license them. GitHub and others may use the public code to train, evaluate and improve AI models. Separate third-party terms and trademark rights still apply where relevant. The project is unofficial.

Optional credit for a release page or a game’s credits screen is **[OpenBowl by @JohnJailbreak](https://github.com/JohnJailbreak/OpenBowl)**. GitHub’s **Cite this repository** option uses [CITATION.cff](CITATION.cff).

## Community

Ask a [question](https://github.com/JohnJailbreak/OpenBowl/discussions/categories/q-a), suggest an [idea](https://github.com/JohnJailbreak/OpenBowl/discussions/categories/ideas), or [show what you made](https://github.com/JohnJailbreak/OpenBowl/discussions/categories/show-and-tell). For an issue in the game, [report a bug or a data correction](https://github.com/JohnJailbreak/OpenBowl/issues/new/choose). Please [report security problems privately](SECURITY.md).

Anyone can propose a change from a fork. [@JohnJailbreak](https://github.com/JohnJailbreak) reviews proposals and is the only person who can change branches or merge code in this repository. See [how to contribute](CONTRIBUTING.md) and the [code of conduct](CODE_OF_CONDUCT.md).

## Credits

**OpenBowl and the Heisman 27 Swift adaptation** are maintained by [@JohnJailbreak](https://github.com/JohnJailbreak).

RBC 27 by Owen C (TFM), Kee Whi and the field, scoreboard and community roster contributors. Retro Bowl College by New Star Games and Five Aces Publishing, with original code and design by Simon Read and artwork by @pixelnfl. The game assets, school marks and typefaces belong to their respective owners.
