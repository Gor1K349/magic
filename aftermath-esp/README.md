# Aftermath 0.5.0 - test candidate

Target: Roblox place 112237800564065. Current integration checks: build 355. Other repository folders, including the existing JJS scripts, are unchanged.

Build: `node aftermath-esp/build.cjs` (Node.js; no npm dependencies). Generated standalone entry: `aftermath-esp/script.luau`. Sources: main, ui, pickers, extras, inventory, targeting, configs, chams, effects. probe-events is a separate bounded diagnostic capture.


## 0.5.0 chams, palette, projectile trails and prediction controls

- Loot uses one shared `Loot radius (m)` (5-5000 m). Category radii were removed; old `Ranges` values and their UI controls are ignored on import. Type/name/quantity/selected-item filters remain. Distance units and player ESP calculations are unchanged.
- Self, weapon and arms have independent color, material, transparency, outline and outline color. Click a color swatch for an HSV palette or enter a hex color. Material opens a scrolling list. Blue Neon, Glass + dark outline and ForceField + dark outline presets are available per group.
- Chams follow the resolved own rig and CurrentWeapon replacements. Named arm ancestors (including first-person Skin children of Left Arm / Right Arm) take precedence over self/weapon styling. Hidden parts remain hidden. Original material, color, transparency, texture IDs and detached SurfaceAppearance instances are restored on disable, replacement and unload. Float properties retain their actual engine readback to avoid losing original transparency.
- Bullet trails observe actual active TracerController models, including the animated Root bone in DefaultBulletBone. Color, width, lifetime, brightness, transparency and range are configurable. Cached models are rechecked after positioning. A click or ammo change does not fabricate a trajectory. Shots without an available client tracer model are outside this observer's coverage.
- Enable prediction is a separate master switch. Below Disable prediction below (m), default 20 m, camera aim and synced trigger use the current body point. Manual lead adds target motion time only; gravity compensation uses actual projectile flight time. An obstructed predicted point still falls back to a currently visible body.
- Hide radiation visuals suppresses explicitly matched radiation/irradiation overlays, post effects, particles and Geiger sounds, with restoration on disable. It preserves status HUD and server-side irradiation damage. The live Nuclear Powerplant effect has not yet been profiled in-zone; a zero match count is reported instead of claiming suppression.

Validation: generated build and live Luau compilation/startup passed on build 355. Engine fixtures verified independent chams, material/blue presets, arm precedence, rig replacement, texture detachment/restoration, outlines, transparency restoration and the Glass/ForceField presets. Palette open/close handlers were exercised. Projectile-bone tracking/retirement and a named radiation-effect fixture (while retaining an unrelated blur) passed. Shared loot radius, legacy-cap removal, distance labels and category filters passed. Prediction tests cover the master switch, near-range body alignment, unchanged gravity when manual latency changes, and synced aim/trigger points.

Obstacle climbing was deferred at the user's request and is omitted from this release. An actual controller test rose roughly 20 studs before the server corrected the movement; it is not a completed movement feature.

Earlier sections describe earlier versions and their validation limits.
## 0.4.9 trigger modes and aim target retention

Triggerbot / Mode cycles between Under crosshair, Fire on FOV entry and Sync with aimbot. Under crosshair requires an actual body hit. FOV entry fires when any visible body part's projected bounds enter its independent circle, without moving the aim. Sync requires enabled/held aim, the same target and alignment to the shared predicted aim point within Sync alignment (px). Sync accepts a valid lead point even when the current body is no longer under the center ray. Each mode retains trigger's independent hold binding, ammunition, reload, timing and pause checks. Legacy configs default to Under crosshair.

Aim retains its selected model while that model remains visible, in range and inside the aim FOV. Nearby candidates no longer repeatedly restart the reaction delay by replacing a still-valid target. Position, target part, identity, distance and occlusion are revalidated every render.

An actual mouse-input test using a temporary AntiClipGroup target and the unmodified game camera measured approximately 66 to 38 px residual error on gain 1 versus approximately 66 to 1 px on gain 5 after 1.2 seconds in that session. User settings were restored; gain 5 remains appropriate for that tested setup. This is a local stationary-target observation, not a moving-player combat pass. Isolated tests cover all trigger modes, limb FOV entry, sync lead alignment, wall rejection, invalid modes and target retention/switching.

## 0.4.8 character-ray collision profile and obstructed-lead fallback

Root cause measured on build 355: visible character parts use AntiClipGroup, which does not collide with the Default ray group. Thus CanQuery=true did not make them hittable by the old trigger ray. The temporary Default-group target could be hit while actual character meshes were skipped. Both visibility and trigger rays now use BulletGroup; startup validates its compatibility with AntiClipGroup and Default world geometry, pausing automation with a clear error if that profile is unavailable. An actual physics regression reproduced the Default miss, confirmed the BulletGroup body hit, and confirmed that a Default-group wall still blocks the corrected ray.

A visible current target remains eligible when its predicted lead point is blocked: aim falls back to the visible current position and hides the invalid lead marker. Regression coverage includes an obstructed lead with an unobstructed current position. Trigger diagnostics now expose the exact center-ray object and hit distance when it fails to resolve a body.

During the actual build 355 client check, a temporary local target triggered 10 real MouseButton1 InputBegan events and 10 InputEnded events; the user confirmed the resulting fist attacks. The temporary target was removed. The user also confirmed camera tracking on an actual player. Weapon firing against a live player remains unverified because the user had only Fists during this check. These observations supersede earlier isolated input-counter tests; they do not prove every target or weapon works.

## 0.4.7 independent automatic / hold activation

Aim and trigger use their own binding: no binding means automatic while enabled; an assigned keyboard or mouse binding must be held. Releasing it pauses that feature and releases a pending trigger press. Clearing a bind switches it back to automatic mode. The shared Require hold bind toggle was removed; old configs importing RequireHold no longer affect activation. Master toggles and menu/focus/cursor/death pauses remain in effect. Startup still requires explicitly enabling aim/trigger.

## 0.4.6 full-body trigger and visibility indicator

Trigger resolves any ray-hit descendant of a character model, independently of the aimbot Target part. Diagnostics include TriggerPart. All 15 visible body parts of the sampled live build 355 rig had CanQuery enabled; the hidden HumanoidRootPart and attached equipment did not.

Visibility text is enabled by default. Its candidate search covers the screen and uses ESP range, independently of the target-card Info radius and aim range. It displays VISIBLE / NOT VISIBLE for the body closest to the crosshair, or NO TARGET when there is no candidate, so an enabled indicator never silently disappears. Visibility describes the selected aim point on that body; it does not guarantee a hit on every limb.

## 0.4.5 input and tracer fixes (build 355)

- Relative mouse input is the default aim adapter when mousemoverel is available. Mouse input gain is configurable; camera rotation remains an optional adapter. Camera smoothing starts from the current game camera each frame. Neither runtime adapter replaces CurrentCamera, CameraType or CameraSubject. Real-player behavior of the new mouse adapter is not yet verified.
- Trigger selects the body hit by the center ray directly. A different model nearer the screen center, or a head outside the FOV while its torso is under the crosshair, no longer rejects that hit. The FOV circles remain selection guides; the trigger requires an actual center-ray body hit.
- Press/release input stays down for at least 35 ms until a subsequent render update. Pause, disable, import and unload release a pending press. Failed input calls appear in the status.
- Exactly one tracer is rendered: closest to the crosshair by default, or closest in world distance using Visuals / Tracers / Nearest by distance. Off-screen models cannot consume the tracer slot. Old multi-tracer count settings are ignored.
- Aim/trigger status remains visible with the menu closed.

Built with `node aftermath-esp/build.cjs`, without npm dependencies. On a live build 355 client, an isolated local-model test converged camera aim to 0 px and verified torso selection, mocked press/hold/release timing and disable behavior. That test overrode the death check only within its isolated module and replaced mouse calls with counters; it did not fire a weapon. Integration checks passed for the single tracer, FOV, intercept math and config serialization. Real-player tracking under the game's camera controller and actual weapon shots remain unverified. Earlier validation below describes older versions only.
## Controls

RightShift opens/hides the menu. Opening releases the cursor using a visible modal GUI element and MouseBehavior enforcement, without opening inventory. Hold RMB to regain camera control. Config / Input has a bindable free-cursor toggle for outside the menu. Minimizing explicitly disables modal cursor capture and releases text focus/capture state; hiding also resets free cursor. Aim/trigger pause while dead, in the expanded menu, outside-window focus, active text fields or free cursor. Each script reload starts aim, trigger and free cursor disabled; presentation settings are retained.

Aim/trigger activate automatically when enabled by default. Each assigned aim/trigger bind independently requires holding; [none] runs that enabled feature automatically. Esc clears a selected bind. The old RequireHold setting is ignored when importing older configs. All feature binds start empty except reserved RightShift. Aim selects visible on-screen bodies inside shared FOV and configured range. Trigger can use shared/separate FOV; firing additionally requires the central ray to intersect the visible body and passes ammunition/reload checks. A body elsewhere in the FOV is not a center-shot hit.

Automatic prediction reads active GunData through measured BulletModule getters. If prediction is unavailable, camera aim follows the current target position with an explicit status; no lead marker is invented. No remote firing, shot replacement, hidden-table enumeration or interception is used.

## Presentation

- Body ESP radius 5-5000 m; Box/Corners, fill, outline, optional health, Arial distance labels without outline, pixel offsets and text sizes.
- Crosshair lines to nearest marked bodies, adjustable count/color.
- Custom #RRGGBB theme, player chams, weapon chams, FOV and line colors, saved in configs.
- Drag title; resize width/height independently with bottom-right grip; width 420-2200, height 300-1600 logical pixels plus UI scale. Groups reflow into 1/2/3 columns; tabs wrap and pages scroll.
- Selecting loot immediately enables selected-only filtering. Public catalog includes types before spawning and refreshes automatically on the Loot page. Unselected types are rejected before spatial/label work. Existing category/name/quantity/color/range filters remain.
- Leaves, bushes, zoom, time lock and Fullbright retained. NoFog controls FogStart/FogEnd and Atmosphere Density/Haze, restoring original values on disable/unload.
- Local JSON configs under zero_aftermath/configs/, named save/load and presets. No preset promises ban probability.

## Identity and available data

Player.Character is empty; anonymous visual models are separate from simulated entities. Public CustomCharacter.PlayerList resolves each player's ServerCollider, falling back to TouchPart when the server collider disappears at death; the local camera ReplicationPart_<UserId> is another measured local fallback. A visual is associated only with a unique nearby part: horizontal <=2.5 studs, vertical <=5, ambiguity margin >0.75. This is a positional association, not a permanent identity ID. Overlapping ambiguous models remain unresolved. Self exclusion applies to labels/chams, skeletons, selection and visibility rays, with the last resolved body reference retained across owned-GUI reloads. Anonymous models can include NPCs/corpses and are not guaranteed enemies.

Target card shows resolved identity, active weapon, replicated magazine/reserve counts and equipped gear. Item scanner reads replicated GunInventory/Equipment and filters actual base-item rarity from Item.Items/RarityUtility. Unknown definitions remain Unknown. Hidden backpack inventory is not fetched; skin rarity is not inferred. Item reads cache for 0.5 s; scanner updates every 0.75 s.

Hit feed mirrors real Hitmarker.Visible transitions/existing feed text. Death notice requires Dead changing to true and LastDamager pointing at the local player; labelled death/last damage rather than an invented kill award. Generic hitmarker does not expose victim/body part/shot distance; those fields are not fabricated. Staff banner uses public roles/manual IDs and hides without matches.

## Validation and limits

0.4.4 fixes minimized-menu cursor capture/text focus and adds death-time self association through TouchPart/local ReplicationPart. These fallbacks were observed in the live dead entity after ServerCollider disappeared. Aim, trigger and external free cursor now start disabled on each script load. The build and eight Lua syntax checks pass. Fresh-session movement, minimization and respawn regression still need a manual check after reconnecting; the previous game session reported Dead=true and required rejoining. The live feature checks below were performed on 0.4.3 and do not establish a complete 0.4.4 runtime pass.

Lua 5.3-compatible syntax parsing is not a Roblox typecheck. Live startup, user-confirmed free cursor/buttons, FOV inside/outside/behind tests, intercept math and config JSON round-trip checked on build 353. Local third-person visual observed 1.202 studs below own ServerCollider; own mark excluded while a separate local test model was marked. Automatic camera tracking on a temporary local model converged from 50 px to approximately 0.24 px with Head selected; an outside-FOV model was excluded. A 640x420 window and NoFog enable/disable were checked. Scanner resolved base rarity for 263 replicated other-player items in that session. Actual trigger shots, real hit/death transitions and full graphical regression remain manual checks. No undetected claim.

Studs-per-meter remains configurable; actual game-unit calibration is unestablished. Client streaming limits available targets independently of radius. Missing health, hidden inventory and ambiguous identity remain unavailable. Do not publish reports, configs, identifiers or session data to this repository.
