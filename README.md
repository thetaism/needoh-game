# NeeDoh Game

A modular Roblox collector/simulator codebase built in Luau for a commission, featuring plot management, box opening, progression systems, and live monetization.

## Architecture

Uses a single-script architecture (`ServerModuleLoader` and `ClientModuleLoader`) with a two-phase `Init` / `Start` lifecycle:

- **`sync/ServerStorage/ServerModules`** — Server-side `Services` and `Core` modules handling player data, plots, economy, shops, leaderboards, and receipts.
- **`sync/StarterPlayer/StarterPlayerScripts/ClientModules`** — Client-side `Controllers` and `Core` modules managing UI, animations, effects, audio, and input.
- **`sync/ReplicatedStorage/SharedModules`** — Shared data tables (`NeeDohIndex`, `BoxIndex`, `Constants`, `Types`), classes, and third-party libraries.

## Key Features

- **Plots & Collection:** Plot claiming, NeeDoh equipping/animations, inventory, and an index book.
- **Boxes & RNG:** Box shop with previews, opening flow, luck modifiers, and limited items.
- **Progression & Economy:** Selling, auto-sell, offline income, rebirths, daily rewards, spin wheel, and global leaderboards.
- **Monetization & Social:** Gamepasses/dev products (VIP, gems, server boosts), player gifting, and friend boosts.
- **Onboarding & Polish:** Guided tutorial, loading screen, custom UI animations, and settings.

## Tech Stack & Libraries

- **Language & Tooling:** Luau, [Azul](https://azul-docs.vercel.app/) (Studio sync), Selene (`selene.toml`)
- **State & Data:** `ProfileStore`, `Replica` (`ReplicaServer` / `ReplicaClient`)
- **Networking & Events:** `Net`, `Signal`
- **UI & Utilities:** `Vide`, `Iris`, `EasyVisuals`, `Spring`, `Icon`, `QuickZone`, `Satchel`
