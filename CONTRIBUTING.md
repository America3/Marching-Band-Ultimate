# Contributing to OpenBowl

You can help with Heisman 27 even if you have never opened Xcode. A clear description of a single play can be enough to find a bug.

| What you want to do | Where to start |
| --- | --- |
| Get help with installation or controls | [Q&A](https://github.com/JohnJailbreak/OpenBowl/discussions/categories/q-a) |
| Suggest a feature or a gameplay change | [Ideas](https://github.com/JohnJailbreak/OpenBowl/discussions/categories/ideas) |
| Share a fork, tool, uniform or field design | [Show and tell](https://github.com/JohnJailbreak/OpenBowl/discussions/categories/show-and-tell) |
| Report a bug or correct a team detail | [Issues](https://github.com/JohnJailbreak/OpenBowl/issues/new/choose) |
| Report a security problem | [Private reporting instructions](SECURITY.md) |

## Describe a play

Include the release build, device and iOS version if you know them. For a gameplay issue, name the teams, mode, difficulty and direction of play. Describe what you did and what you expected.

To reproduce a play quickly, hold **Extras → Export Debug Log** for half a second. Choose a practice drill and use **Retry**. A useful example is “In 4th & 2, playing toward the right, the upper corner drops past the first-down line as soon as I hold the throw.”

Screenshots and short clips are optional. Crop notifications and personal details. Keep raw logs, network captures, saves, signing files and device backups out of public posts.

## Propose a change

1. Fork the repository and make a branch from `main` in your fork. Use **Use this template** instead if you want an independent project.
2. Read [AGENTS.md](AGENTS.md) and [PORTING.md](PORTING.md) for game changes. Keep the game native and playable offline.
3. Make one focused change. Include only material you can share under the [project license](LICENSE). Note any existing source credits or separate terms.
4. In your fork, enable Actions if necessary. Choose **Actions → Heisman 27 iOS → Run workflow** and select your branch. The [workflow](.github/workflows/ios.yml) runs Swift checks, simulations and an iOS build. On branches other than `main` it also runs simulator checks. A successful run on `main` can publish an unsigned release in your fork.
5. Open a pull request against [OpenBowl’s main branch](https://github.com/JohnJailbreak/OpenBowl/compare). Explain what changed and how you checked it. If you could only inspect the code or test on a simulator, say so. A physical iPhone is optional.

Only [@JohnJailbreak](https://github.com/JohnJailbreak) can update this repository’s branches or merge a proposal. Your own copies are yours to change. You can [reuse the project](README.md#reuse) without sending changes back.

## Find the right file

| Area | Starting point |
| --- | --- |
| Routes, tackles and coverage | [PassingDrill.swift](Sources/PassingDrill.swift) |
| Scoring, drives, kicks and returns | [Match.swift](Sources/Match.swift) |
| Field animation and touch controls | [FieldScene.swift](Sources/FieldScene.swift) |
| Practice Field, scoreboard and menus | [GameUI.swift](Sources/GameUI.swift) and [Menus.swift](Sources/Menus.swift) |
| Automated checks | [Tests](Tests) |

Please follow the [code of conduct](CODE_OF_CONDUCT.md) in issues, discussions and reviews.
