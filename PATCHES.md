# Patches

Upstream: https://github.com/alberttheprince/rpemotes-reborn (master)

Fork of rpemotes-reborn for the core of Heritage-RP/PRODUCTION-SERVER (branch `hrp`). Every patch is generic: a server
sets its own values through convars or other resources (Heritage-RP/PRODUCTION-SERVER docs/dev/forks.md).

| Patch | Kind | Upstream | Files |
|---|---|---|---|
| Pointing on Y instead of B: B opens the portable device of the core (hrp-ip), one key per action (PRODUCTION-SERVER#414). Its key mapping is the command `+pointing`, so that the players who had kept B get Y, and the chat command is `/point`: no command is named `pointing` any more, since the B a player had for it stays in their fivem.cfg (`rbind`) and runs any command of that name while the resource is started (PRODUCTION-SERVER#1030) | generic | no | `config.lua`, `client/Pointing.lua`, `tests/lua/keys_spec.lua` |
| The cancel key (X, `emotecancel`) also gets the player up from crouching and crawling, in the middle of a move too (going prone, turning over: up once it is over): `StopCrouchAndProne` (PRODUCTION-SERVER#1030) | generic | candidate | `client/Crouch.lua`, `client/Keybinds.lua`, `tests/lua/keys_spec.lua` |
| Another resource's emote menu: exports `GetEmoteCatalog`, `Execute` (upstream commit 556d98f, same names and shapes: an update drops them), `GetEmoteBinds`, `SetEmoteBind`; convar `rpemotes:externalMenu` (0 by default: the menu of this resource) fires `rpemotes:client:openExternalMenu` instead of opening the menu (PRODUCTION-SERVER#998) | generic | candidate | `client/External.lua`, `client/EmoteMenu.lua`, `fxmanifest.lua`, `tests/**` |
| `/mood <name>` sets the expression instead of clearing it, the saved expression comes back at spawn, `/mood` alone is refused without an error (PRODUCTION-SERVER#1016) | generic | no | `client/Expressions.lua`, `tests/lua/expressions_spec.lua` |
| Convar `rpemotes:emojis` (1 by default, as upstream): 0 turns the emojis off, no emoji menu, none in `GetEmoteCatalog`, none shown over a head (PRODUCTION-SERVER#1028) | generic | candidate | `config.lua`, `client/External.lua`, `server/emojis.lua`, `tests/lua/external_spec.lua` |
| Documentation of the fork | generic | no | `PATCHES.md` |
