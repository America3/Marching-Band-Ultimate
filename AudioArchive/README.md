# Heisman 27 audio

The game plays offline. Xcode copies [CollegeAudio](../Sources/CollegeAudio) and [NFLAudio](../Sources/NFLAudio) as independent resource folders. This directory contains the recording index and build tools and stays outside the app.

- **CFB27_Search.csv.gz** contains all 106,967 source rows. Each clip ID points to a ZIP and a member path. Use event, team, active channel and situation fields together. Automatic transcripts can mishear team names and numbers.
- **archives.json** identifies the 19 original ZIPs by size, clip count and SHA-256. The project owner keeps those ZIPs separately.
- **selection.json** lists each active group and its source IDs. School selectors use Heisman team IDs. Other suffixes identify counts, scores, yards or downs. The school mappings use the archive's team labels and the band selections for `Touchdown_First`. Two schools share a band clip.
- **import_audio.py** searches the index with Python 3. It accepts the canonical ZIP names and the supplied filenames ending in `(1).zip`. Rebuilding requires FFmpeg with Opus input and AAC output. The checked-in app resources are ready for a normal Xcode build.

## NFL Exhibition

The supplied M27 search table lists 269,369 recordings across 19 archives. [nfl-archives.json](nfl-archives.json) records ZIP fingerprints. [nfl-selection.json](nfl-selection.json) lists the original 9,209 source IDs. [nfl-expansion.json](nfl-expansion.json) adds 4,138 source IDs against the same 19 ZIPs. The two passes yield 12,936 distinct recordings in 5,508 shuffle groups across 19 banks. The importer compares encoded bytes against earlier banks and removes repeated takes from each group. Keep the original ZIPs and full search table outside the repository.

Rebuild from the ZIPs with Python 3.11 or newer and FFmpeg. The importer accepts filenames ending in M27_01.zip through M27_19.zip, including upload prefixes and duplicate downloads ending in `(1).zip`.

```sh
python3 AudioArchive/import_nfl.py --archives "$M27_DIR" --verify --output /tmp/nfl-audio
```

For an incremental build, copy the unmodified 0.24.0 NFLAudio folder to a fresh output directory. Add `--extend-existing` to the command above with that directory as `--output`. This preserves the original 12 banks. Keep the original selection and expansion in their respective files to reproduce the same ordering.

The importer checks each selected member against its ZIP's `clips.csv` SHA-256. The optional `--verify` flag also verifies all 19 ZIPs. Use a fresh output directory, then replace `Sources/NFLAudio` together. A normal Xcode build needs only the checked-in banks and catalog. Each bank holds up to 10 MiB of individually playable AAC files. Speech and field sounds use 24 kHz mono at 36 kb/s. Stereo beds, music and chants use 32 kHz at 72 kb/s. Only non-dialogue is shortened. Use the same FFmpeg version and settings for byte comparisons.

The NFL scene uses only MDN IDs. It has no title music or shared school fallback. The catalog uses Heisman club IDs 900000 through 900031. Player keys use the letters of the active athlete's lowercased name. Separate groups cover quarterback voices at the line, named plays, team calls, the PA and local stadium sounds. A club without its own song can use a stadium effect or a chant at home. Neutral venues skip the host's celebration. A voice or yardage call can be omitted when the data doesn't establish a match. The collection also includes unselected material such as other game modes, licensed playlists, penalties, historical milestones, calibration tracks and incomplete phrases.

## Find college recordings

Run these commands at the repository root. The search matches every term, ignoring case, and requires only the compressed index.

```sh
python3 AudioArchive/import_audio.py search "Florida State" "Touchdown"
python3 AudioArchive/import_audio.py search "EA Trax selection"
python3 AudioArchive/import_audio.py search CFB024952
```

## Audition and rebuild

Set the directory to the local folder holding the source ZIPs. Verify them before rebuilding. Extract only the individual originals you want to hear.

```sh
AUDIO_DIR="/path/to/recordings"
python3 AudioArchive/import_audio.py verify --archives "$AUDIO_DIR"
python3 AudioArchive/import_audio.py extract CFB024952 --archives "$AUDIO_DIR" --output /tmp/heisman-audition
python3 AudioArchive/import_audio.py build --archives "$AUDIO_DIR" --output /tmp/heisman-audio
```

Edit the selection after checking the audio and its context. Build into a clean folder, then replace the contents of `Sources/CollegeAudio` together. Add a matching Swift trigger for any new group. Keep the simulator coverage checks in sync if changing team or playlist counts. Avoid committing the ZIPs, scratch files or unselected originals.

## Playback

The title loops until Tap to Start. The menu shuffles 57 full songs and uses a recorded button sound. The speaker button controls the mix. The iOS playback category allows sound in Silent Mode and leaves output volume to the device. The field mix starts only for interactive College or NFL Exhibition. Muting, pausing and exiting stop field audio. Replays skip live triggers.

The 8,296 college and menu recordings occupy about 214 MiB, including songs. Long tracks stream independently. Each short cue is a complete AAC M4A file inside one of 24 banks. Look up the bank, byte offset and length in `catalog.json`. Each bank is at most 10 MiB. The builder selects active channels, folds crowd and chant channels into stereo, mixes isolated analyst microphones, trims quiet lead-ins and fades excerpts. The original booth uses 24 kHz AAC at 40 kb/s. PA and additional dialogue use 24 kHz AAC at 36 kb/s. The four `extra` banks contain situational cues and the three takes for `call.bigFirst`. The four `spot` banks add yard lines, down and distance, sideline calls, fumbles and rivalry winners. This keeps the other banks unchanged. Music uses stereo AAC at 112 kb/s.

## How college calls are selected

[CollegeAudio.swift](../Sources/CollegeAudio.swift) implements the applicable situations from *CFB 27 – Commentary and Play Calls*. Its 333 examples are suggestions. A call needs a matching recording and an event the game can verify. For example, the game has no penalty or replay-review decision to announce. The source index includes alternate takes and fragments, so playing every file in a category could announce an incorrect result.

| Game event | Recording or rule |
| --- | --- |
| Opening and halftime | Match a rivalry by both school IDs, live weather, home venue, the visitor and host, or a shared conference and light setting. Fall back to an opening call. |
| Lineup | Check possession, down, exact distance, goal line, clock, lead, overtime and home crowd. Use the previous snap and formation. Wait for the fourth-down decision. |
| Live play | Use runner, pressure, throw depth, catch location, deflection, escape, turnover and kick transitions. A snap cancels old speech and pending analysis. |
| Whistle | Distinguish touchdowns, conversions, sacks, fourth-down stops, incompletions and recoveries. Leave space for analysis when the player waits. |
| School and stadium | Each of the 138 FBS schools has a touchdown call and band excerpt. Other schools get a general call. Chants, surname calls and stadium PA use available matches only. |
| Spots and downs | Choose the correct side of midfield before matching a yard line. For the next down, the spoken pickup and the distance left must agree with the play. Fall back to a general call if the combination is absent. |
| First downs | A tackle on a 20–39 yard conversion uses `call.bigFirst` with `call.first` as fallback. A 40-yard gain, an out-of-bounds play and a gain short of the sticks follow separate paths. |
| Drives | Count only resolved scrimmage snaps. Choose exact play count and yardage when a recording matches, then use an available single stat or a play description. Drop the drive summary after a skipped CPU segment. |
| Statistics | Use the current game’s credited passing, receiving and rushing totals. Gate each milestone by its recorded situation, such as period, gain or daylight. |
| Special teams | Match out-of-bounds punt spots to their recorded range. Separate PATs, missed field goals, post hits, returns and overtime kicks. |
| Score and final | Wait for the model to apply points. Announce a lead change only when a trailing team moves ahead. Assemble a score only if every team and number is present. Match both schools and the actual winner for 54 rivalries. There are 44 school-specific rivalry introductions. |

The simulator opens every selected ID in AVFoundation, checks sound routing, first-down boundaries, a 75-yard scoring drive, punt spots, formations, overtime try situations and a fourth-quarter 14–18 comeback. When changing the selection, update counts in `checkBundle()` and audition the new cues on a device. Check both slow play and quick taps through cards.
