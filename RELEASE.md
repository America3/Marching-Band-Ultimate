# Heisman 27 release notes

## 0.26.0

### iPhone performance

- Prepare fewer images at launch and when changing uniforms. Reuse team graphics, player animations and scoreboards.
- Load the field and crowd together. Reuse short sound effects and open footstep recordings during setup.
- Save Dynasty and Career checkpoints in the background. Export, import and reset wait for pending saves.
- Redraw less of the screen during kicks and menu presses. Reduce repeated work while players move on the field.
- Keep the existing controls, graphics, game rules, timing, audio library and save format.

## 0.25.0

### NFL Exhibition audio

- Added 3,944 distinct offline recordings from all 19 M27 archives. NFL Exhibition now has 12,936 recordings. Reconnected 11 alternate touchdown calls and the referee’s touchdown signal.
- Listen for first touches, missed targets, catches on the run, named tacklers, deflections, sacks, interceptions and touchdown scorers. Calls follow the players on the field.
- Added opening matchups, previous drives, late timeouts, quarter changes, extra points, kick distances, score changes, overtime situations and stadium sign-offs.
- Expanded the stadium PA, field chatter, cadence, music and crowd effects. The next snap clears unfinished commentary. Some combinations use a general call or stay quiet.
- Kept the College Exhibition and menu audio unchanged. The new recordings are limited to NFL Exhibition.

## 0.24.0

### NFL Exhibition audio

- Added 8,992 offline recordings for NFL Exhibition. All 32 teams have calls for touchdowns, sacks, first downs and wins.
- Hear the quarterback at the line, the booth call a catch or interception by name, and the PA announce the spot and score. The game uses a general call when a player recording is unavailable.
- Listen for home chants, stadium traditions, field chatter, tackles, crowd swells, wind and rain. The kick meter has new sounds for punts, field goals and extra points.
- Kept the menu playlist and College Exhibition recordings. The speaker button controls the mix. High school, Dynasty, Career, practice and full-game simulations stay silent during gameplay.

## 0.23.0

### College Exhibition audio

- Added 2,974 recordings for interactive College Exhibition. The new calls cover weather, formations, throws, catches, tackles, turnovers, kicks and overtime.
- Fixed the missing big first-down call. A tackle after a 20–39 yard conversion now has three takes and a fallback.
- Hear school-specific introductions for 44 rivalries and results for 54. Calls can now name the exact spot after a return or a sideline run, and give the new down and distance.
- Listen for scoring drive lengths, previous possessions, individual milestones and field reactions. A new snap clears unfinished commentary.
- The eight new compressed banks add about 68 MiB. The menu playlist, speaker setting and app ID are unchanged. Other game modes remain silent during play.

## 0.22.0

### College Exhibition commentary and sound

**Moving from 0.21.0 or earlier?** The bundle ID changed to `com.openbowl.heisman27`. Keep the previous app installed and export each save through **Extras → Saves & Backups**. Import the files in the new app and check each slot before removing the old app.

- The offline audio collection now has 5,322 recordings. Listen for matchup introductions, down and distance, receiver names, pressure, turnovers, kick calls, chants, weather, referee voices and PA announcements.
- A new snap clears the previous commentary. The announcer waits for confirmed points to call a lead change.
- Gameplay sound is limited to interactive College Exhibition. Menu music and button sounds remain available across the menus.
- Sound plays in Silent Mode and follows your media volume. Use the speaker button to mute the game.

## 0.21.0

### Menu music and College Exhibition sound

- Tap to start for a shuffled playlist of 57 songs. Music continues between menu tabs. The speaker button remembers your sound setting.
- Play a College Exhibition to hear the announcer react to catches, interceptions, sacks, turnovers and kicks. Crowd noise builds with Stadium Pulse.
- Score with any of the 138 FBS teams to hear a school touchdown call and a short band performance. Other schools use a general call.
- All playback works offline. The new field recordings are limited to College Exhibition.

## 0.20.0

### Pick an NFL conference or a practice build

- In NFL Exhibition, tap **Change Team** for either side, choose **AFC** or **NFC**, then pick from a centered grid of 16 teams. Use the back arrow to switch conferences.
- Hold **Extras → Export Debug Log** and choose **Build 75.1** to play the 13 drills introduced in v0.18.0. Builds without new drills are gray. A quick tap still opens the log.
- **Credits** on Home and Play opens a single framed John Jailbreak credit.

## 0.19.0

### A new look for the main menu

- Home, Play and Extras use the new Heisman 27 layout, with stepped borders, pixel lettering and a striped field on your save card.
- Online, head-to-head and Mascot Mashup are gray and disabled. Play still has a separate Practice button.
- Tap **Extras → Export Debug Log** to save a log. Hold it for 0.55 seconds to open all 13 practice situations. The gold bar shows the hold time.
- Exhibition keeps its controls and layout. Its background now matches the menu navy.

## 0.18.0

### Practice Field, live kick rush and pass protection

- Hold **Extras → Export Debug Log** for half a second to open 13 one-play drills. Use **Retry** or **Drills** at any time. A short tap still opens debug export.
- Tap anywhere to advance gameplay title cards, including the end of a quarter.
- Tap for power, release to start the rush and tap again to aim a punt, extra point or field goal. Defenders can block a late kick.
- Punt return blockers jam, peel back, engage and recover. A red ring follows you on punt, kickoff and interception returns.
- The running back follows the blue wheel path. Receivers turn through cuts more reliably, corners play tighter on short conversion downs, and the center picks up inside pressure on passes.
- Incompletions bounce after the whistle. A dive gesture deep behind the line as QB or on a kickoff in your own end zone takes a knee.

## 0.17.0

### Team selection, returns and pass coverage

- See all 16 SEC teams in one grid. College and NFL cards show team colors, marks and blue and red star ratings under the away or home heading.
- In NFL, tap the gold AFC or NFC button to switch conferences. The two team logos above the matchup have been removed.
- On kickoff returns, blockers move toward the landing point, then escort the returner and pick up nearby opponents. They can release, recover and block again.
- Corners follow short routes in all five coverages. Underneath defenders adjust to crossing routes before the throw, and safeties react to deep threats.

## 0.16.0

### NFL Exhibition

- Exhibition opens in College. Switch to NFL, then High School, then back to College.
- Play as any of 32 NFL clubs. Choose from 186 uniforms and view 768 players with their opening ratings.
- Play on the original home fields or choose the Super Bowl for a neutral field with both teams’ end zones.
- Follow the score on CBS, ESPN and FOX displays. College and NFL keep separate stadium preferences.

Dynasty, QB Career and existing saves carry forward. NFL play is available in Exhibition.

## 0.15.0

### What changed

- CPU ball carriers look for gaps, slow down on sharp cuts and use the sideline when time is short.
- Defenders read handoffs at different speeds and anticipate where the ball will be within reach.
- Tap the punt announcement to start the snap. Watch the punter reach for the ball and set up the kick. The hold time depends on his skill.
- Punt blockers can turn back to escort the returner. CPU teams account for the clock, score and field position on fourth down.
- The **Caught!** label now sits higher on jumping catches.

The app is still **Heisman 27**. The GitHub repository is now **OpenBowl**. Existing saves carry forward.

## 0.14.0

### What changed

- Fixed a crash when the crowd reacted to a sack. The **SACKED!** strip now leads into the next down.
- Simulated kickoffs before live play show where the return started, how it went and where the drive begins. Tap to advance one card at a time.
- Pass rushers can shed their blocks sooner. Pressure depends on the matchup, difficulty and stadium noise.
- Wide receivers and tight ends keep working after the last cut. Look for a second break, a comeback or a route continuing deep.
- Receivers can catch in stride. A jump now depends on the pass trajectory, the receiver's skill and where they meet the ball.

Existing saves carry forward. Pressure and receiver movement are still being tuned across teams and difficulties.

## 0.13.0

### What changed

- NativePass is now **Heisman 27**. Look for the new pixel-art sideline icon on your Home Screen. Your existing save slots and JSON backups still work.
- Quarterbacks tackled behind the line after a scramble now trigger **SACKED!** and credit the tackler with a sack. Reaching the line still counts as a rush.
- Commentary now keeps the same stepped corners on a short score and a long kickoff announcement.
- The [artwork collection](https://github.com/JohnJailbreak/OpenBowl/tree/main/Sources/inspirational%20assets) includes stadiums, logos, sprites and uniform palettes. These reference files stay out of the IPA.

This is a work in progress. Exhibition, Dynasty and the high school QB demo run offline. Coverage AI, collision timing and parts of the menus still differ from RBC 27.
