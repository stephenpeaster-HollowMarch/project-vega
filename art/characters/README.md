# Bullet Belles character bible

## Character art: always start from the sheet

Stephen's rule, December 29, 2026. No exceptions, for stills, video, mockups and UI art.

1. **Attach the sheet to every request** that shows a character: [Vega](../../art/characters/vega/sheet.jpg), [Nyx](../../art/characters/nyx/sheet.jpg). An earlier painting is never a substitute, because its mistakes get copied. If you also send a painting for the pose, send the sheet with it.
2. **Paste the character's lock text** from [the locks](../../art/characters/LOCKS.md) into the prompt.
3. **Weapons are held naturally.** The weapon points where she faces. Facing us, the muzzle comes toward the viewer in perspective. Facing away, it points away. Copy the weapon's design from the sheet, never its angle. Muzzle away from her body and never on the ground. One hand on the grip, one supporting. At rest the stock is down and the muzzle is up. The stock end and muzzle end must be the right way round.
4. **Compare the result with the sheet at full size before anyone sees it**: jacket, top, skirt or shorts, legs, boots, gloves, hair, weapon shape, weapon direction, hands. If anything differs, fix it first.
5. **Run the whole [art check](../../docs/art-check.md)**, including the second look by a fresh reviewer. Three failed tries: put it on hold and tell Stephen.
6. Stephen approves new character art before it goes in the game.

Stephen approves character direction and each primary animation. Codex maintains the master references. Metatron can compare drafts and flag discrepancies. A menu mockup, generated frame or appealing accident never changes the master.

## One folder per commander

Copy the record below into a character folder. Keep the approved files together in a versioned folder such as v01. Never overwrite the approved set. Record which revision each shot uses so a costume change does not silently invalidate a whole batch.

| Record | Contents |
| --- | --- |
| Identity | Name, age, proportions in head units, silhouette, asymmetric details by character left/right |
| Master references | Approved image paths, face close-up, same-scale front, side, back and three-quarter views on neutral backgrounds |
| Material and color | Sampled swatches in neutral light, opacity, trim, skin and hair shadows |
| Equipment | Weapon side views, grip and hand placement, scale against body, carry side, muzzle and effect origins |
| Gameplay | Actual rear camera angle and screen size, idle and firing poses, normal and ability states |
| Approval | Revision, date, Stephen's decision, locked traits, unresolved items, superseded files |

## Before scaling up

1. Present several rough options for a single neutral hero pose. Approve one face and silhouette. Derive the other angles from it and align eyes, shoulders, hips, knees and soles. Check asymmetric features across views.
2. Attach the approved identity and relevant view to every generation. Separate permanent traits from shot-specific pose, camera and lighting. Keep a clean character layer, environment and UI separate where possible. Reuse approved layers or a rig across shots.
3. Stress test a face close-up, an over-shoulder firing pose with both hands and a rear gameplay pose among allies. Compare side by side with the master at full size and phone size. Fix the reference if the same mistake repeats. Correct local defects in isolation.
4. For motion, approve the key pose first. Generate a short low-resolution video for timing, extract contact, recoil and recovery frames, and check silhouette, grip and proportions against the master. Show Stephen a loop at game speed before cleanup or batch export.
5. Save the following receipt beside each source. Keep keys, account details and private URLs out of receipts.

```
Asset / revision / status
Master revision and reference files
Generator / model version / settings / seed if available
Prompt / pose or motion reference / camera
Manual edits and source layers
Face / silhouette / costume / weapon / scale / continuity checks
Stephen's approval or requested fixes
Runtime files derived from this source
```
