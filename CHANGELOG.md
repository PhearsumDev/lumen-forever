# Changelog

## 1.22.2

**A look for every class.** Nine new looks, each with a trail of its own:

- **Warrior:** embers, and a shockwave when you shake the mouse
- **Paladin:** motes of light that drift upward
- **Hunter:** a reticle, and arrowheads that point where you're going
- **Rogue:** a thin ring and a wisp of smoke
- **Priest:** falling feathers
- **Shaman:** crackling lightning
- **Mage:** glittering ice shards
- **Warlock:** fel runes and shadow
- **Druid:** a ring of vines and falling leaves

They're on a card at the top of the **Looks** page, which marks your own
class. Click a colour to try any of the others. The fourteen looks you
already had are underneath.

**Match my class.** Switch it on and each of your characters wears its own
class's look, even when they share a profile. Change one however you like and
Lumen remembers it for that class. Your timers and other settings don't
change, and switching it off brings your own look back. It's off to start
with.

**New styles for anyone.** The Vine ring and eight new trails (Ember, Mote,
Arrow, Smoke, Feather, Shard, Leaf and Lightning) are in the normal pickers
too, and Surprise me can roll them.

**Also in this version:**

- If you're updating, Lumen tells you once about the **Reactions** page,
  where your ring can react to what you hover over and the keys you hold.
  `/lumen news` brings the message back.
- When your ring takes on a colour close to its own, like a red ring over an
  enemy, it flashes white first so you can still tell.
- Two look names fit their buttons again in German.
- Lumen is now only marked for Forever and retail 12.1.5. It was never tested
  on the Classic versions, so they'll show it as out of date.

**When you update:** this adds new files, so fully restart the game rather
than using `/reload`. If you keep a backup in `Settings.lua`, copy it
somewhere first, because the new version comes with a blank one.

## 1.21.0

**Reactions.** A new tab in Lumen's settings, for things your cursor does in
response to you. It's all off to start with, so nothing changes until you
switch it on. Type `/lumen reactions` to go straight there.

**Hovering.** Your ring can grow when it's over something you can click:
people, creatures, herbs, chests, mailboxes. It can also take on a colour for
who it is: red for enemies, yellow for neutral, green for friendly, or any
colours you pick. Set how much it grows, whether the trail changes colour
too, and whether buttons and bags count.

**Key pings.** Hold Shift, Ctrl or Alt and Lumen shows you where your cursor
is. Give each key its own:

- **Ping:** rings close in on your cursor
- **Light:** a soft glow around it
- **Lines:** crosshairs across the whole screen

A ping waits a quarter of a second before it shows, so your keybinds don't
set it off, and you can make that longer or shorter. Typing in chat never
sets one off. If you have Lumen fade out when idle, holding a key brings it
back.

The picture on the new tab acts out each one, so you can see it before you
use it. **Shake to flare** has moved there from Behaviour.

`/lumen report` now says whether the game lets Lumen see who's an enemy and
who's a friend.

**When you update:** this adds a new file, so fully restart the game rather
than using `/reload`. If you keep a backup in `Settings.lua`, copy it
somewhere first, because the new version comes with a blank one.

## 1.20.5

**A new settings screen.** Everything about your cursor is now on one page,
with a live picture of it that stays in view while you change things.

- Click any part of the picture, or its name underneath, and its settings
  appear beside it. The part you're editing lights up and the rest dims.
- Drag the ring in the picture to move it, or nudge it a pixel at a time.
- Every part has its own switch in the list, so you can turn things on and
  off without leaving the page.
- The picture plays what your settings do: a GCD, a cast, a channel and an
  interrupted cast, each kind of swing, and combo points filling up.
- Any colour at all: press + to open the game's colour picker.
- **Looks** shows each look on your own setup as you click it.

The first time you open the settings, Lumen offers a short tour. Say no
thanks and it won't ask again. `/lumen tour` brings it back any time.

Your profiles, looks and share codes all carry over, and every setting is
still there. `/lumen gcd`, `/lumen swing` and `/lumen power` go straight to
that part.

**Surprise me** now colours your timers to go with your ring. The power arc
keeps its own colours: blue for mana, red for rage, yellow for energy.

**Fixes**

- Surprise me no longer resets your timers' colours, thickness, opacity and
  placement, or moves your ring back to the middle.
- The swing timer's Preview button now follows your Melee and Ranged
  switches.

**When you update:** this adds a new file, so fully restart the game rather
than using `/reload`. If you keep a backup in `Settings.lua`, copy it
somewhere first, because the new version comes with a blank one.

## 1.19.1

**Deutsch, Español, Français.** Lumen's settings now come in German, Spanish
and French as well as English. They follow your game's language, or you can
pick one from the small button at the top of any settings page.

**Undo.** One button takes back your last big change: picking a look,
importing one, pressing Surprise me, or resetting to defaults. Try as many
looks as you like in a row and Undo still brings back the one you started
with. It's on the Looks and Behaviour pages, or type `/lumen undo`. It
still works after you log out.

**Easier to read.** Lumen's pages in the game's Options window now have a
dark backing, so player names and the world no longer show through the text.

**Fixes**

- Winter Veil: your own look now always comes back after the event, on every
  profile, even if you swapped between Candy Cane and Fairy Lights. If you
  adjusted the festive look, Lumen asks whether to put yours back or keep it.
- Shake to flare no longer goes off when you simply move the mouse fast. It
  now needs a real back-and-forth shake.
- Picking a look no longer leaves settings behind from the look before.
- Candy Cane, Fairy Lights and Peppermint always show in their own colours,
  including when you pick them on the Ring and Trail pages.
- A slow left click no longer dims your ring.

This update adds new files, so fully restart the game after installing
rather than using `/reload`.

## 1.18.4

**Fixes**

- Dragging the camera with the left mouse button now counts as turning the
  camera, just like right-click. "Hide while turning camera" hides Lumen for
  it, and with that switched off the trail keeps its glow where your cursor
  will come back.

## 1.18.3

**Fixes**

- With "Hide while turning camera" switched off, holding a mouse button to
  turn the camera now keeps a soft glow of your trail on the spot where your
  cursor will come back. Before, players who use only the trail saw nothing
  at all while turning, because the game freezes the cursor and the trail
  only draws when it moves.
- "Fade out when idle" no longer fades Lumen away while you're turning the
  camera.

## 1.18.2

**Snow that falls.** The Snowflake trail now drifts down behind your cursor,
swaying and turning gently as it goes, instead of fading where it was
dropped. Candy Cane's snowflakes linger a little longer so you can see them
fall.

**Shake for snow.** Wearing Candy Cane or Fairy Lights, give the mouse a
shake and a flurry of snowflakes puffs out from your ring, then settles
and drifts away, like a shaken snow globe. You get one when you pick
either look from the Winter Veil greeting, too.

## 1.18.1

**Winter Veil.** Two festive looks for the season:

- **Candy Cane:** a red and white striped ring that turns slowly, with a
  trail of glowing snowflakes.
- **Fairy Lights:** a string of coloured bulbs around your cursor that
  twinkle in turn, trailing little lights in every colour.

The first time you log in during Winter Veil (16 December to 2 January),
Lumen offers you either look. Pick one and wear it for the season. When
Winter Veil ends, your own look comes back by itself, as long as you
haven't changed anything since. Say no thanks and nothing changes. Either
way it only asks once a year, and `/lumen winter` brings the offer back
any time.

Both looks stay on the Looks page all year. The striped and fairy-light
rings join the ring styles, and **Snowflake**, **Peppermint** and **Bulb**
join the trail styles, so you can mix them into any look.

This update adds new files, so fully restart the game after installing
rather than using `/reload`.

## 1.17.4

**Casts on the GCD ring.** Lumen can now show your casts. While you cast,
the GCD ring's spot fills as the cast does. You can't press anything else
mid-cast anyway, so the GCD ring steps aside and nothing new crowds your
cursor. Channelled spells start full and empty as they go, in their own
colour. A cast that lands gives a quick flash, and one that's interrupted
flashes red. With the GCD ring switched off, casts still show in its place,
so your swing timer and power stay exactly where they are.

It's off to start with. Switch it on from the "GCD & casts" row on What's
showing, or on the **GCD & casts** page (`/lumen cast`), which has colours
for casts, channels and interruptions and a Preview a cast button. Shared
look codes carry your cast colours too.

**Sharper rings.** The main ring styles, the Reticle, the power arc and the
combo pips have been redrawn at twice the detail. They look the same at
normal sizes and stay crisp when drawn large, on What's showing or on a 4K
screen.

**Fixes**

- The tabs in Lumen's own window now always fit, instead of running off
  the right-hand edge.
- A faint line no longer shows through the Pick, Class and Rainbow buttons
  on the Ring page.

This update adds a new file, so fully restart the game after installing
rather than using `/reload`.

## 1.16.2

**Share your look.** Press **Share this look...** on the Looks page (or type
`/lumen share`) and Lumen gives you a short code, a little like a talent
string:

`!LUMEN:1!C0VtYmVyIFJpbmchAxoGZg7/E2WQFQciASYHKQE9AUYzVwLVyw`

Paste it in a comment, on Discord or in a whisper. Whoever presses
**Import a look...** (or types `/lumen import`) and pastes it in sees your
look on their cursor straight away, then chooses to keep it, save it as a
new profile, or cancel and go back to what they had.

A code carries how Lumen looks: the ring, trail, Sonar, Fireworks, the
sword, and how the GCD ring, swing timer and power are drawn. It never
switches anyone's timers on, and it leaves behaviour alone (only in combat,
hide while turning, idle fade). Codes made now will keep working in later
versions. A broken or changed code just says so and changes nothing.

**Surprise me.** A new button on the Looks page (or `/lumen surprise`) rolls
a random look built around one colour, with a name to match, like "Velvet
Comet". Keep pressing for more. **Put mine back** returns the look you had
before you started rolling. Your timers and behaviour settings are left as
they are.

The look cards are a touch shorter to make room for the new buttons.

This update adds a new file, so fully restart the game after installing
rather than using `/reload`.

## 1.14.1

**Power.** Lumen can now show your power around the cursor. Rage, energy
or mana fills an arc under your ring from left to right, and combo points
light up as pips across the top for rogues and for druids in cat form.
The pips glow and pulse once when you can't get any more points. Both sit
just outside your other rings, and they show all the time, not just while
your swing timer is running. Switch "Only in combat" on if you'd rather
they hide outside a fight.

It's off to start with. Switch it on from What's showing, or on the new
**Power** page (`/lumen power`). There you can:

- choose the arc, the combo points, or both, and keep mana out if you only
  want rage and energy
- pick thin, medium or bold, and dots, diamonds or bars for the pips
- colour each part By type (red rage, gold energy, blue mana, changing as a
  druid shifts form), to match your ring, or with any of the swatches
- set the opacity, and press Preview to see it without a fight

The game doesn't let addons read your power on Forever, only draw it, so
there's no low-mana warning. Combo points can be read, which is why they
can glow.

**For bug reports.** `/lumen report` now notes what your power looks like to
Lumen, and `/lumen powertest` records whether your power and combo points
can be read, in and out of combat, so the report can include that too.

This update adds new files, so fully restart the game after installing
rather than using `/reload`.

## 1.13.1

**Copy a report.** Having a problem? Type `/lumen report`, or press **Copy a
report...** next to Save to file on the Behaviour page. A box opens with
everything needed to reproduce what you're seeing, already selected: press
Ctrl+C and paste it into a comment or message, along with a line about what
went wrong. It holds your Lumen settings, game version, screen size, cursor
size, class, which spell the GCD ring times from, the swing timer's state,
your other addons, and any recent swing or GCD recordings. It doesn't
include character or realm names.

**Lumen keeps its own errors for the report.** Most players have script
errors switched off, so a Lumen bug can go unseen. Lumen now quietly keeps
the last few errors from its own files (and any blocked-action warnings), so
they show up in the report. Other addons' errors are left alone, and every
error still reaches the game, or BugSack if you use it, as normal. They're
cleared when Lumen updates. If you use BugSack, the report reads Lumen's
errors from there too.

This update adds a new file, so fully restart the game after installing
rather than using `/reload`.

## 1.12.8

**A new first page: What's showing.** Opening Lumen now starts on a live
picture of your setup: your ring, GCD ring, swing timer and trail, drawn to
scale in their real colours and styles. Beside it is a list of those four,
each with a one-line summary, an on/off switch and an Edit link to its page.
Hover a row and its part of the picture lights up; hover a ring and its row
does. Anything switched off is drawn in grey, so you can see what the
switch brings back. Sonar, Fireworks and the Sword sit underneath, showing
whether they're on, and open their pages. The Looks page has moved under
Lumen with the others.

**Your setup at a glance on every page.** The ring in each page's header is
now a tiny live version of your ring and timers. Click it to go back to
What's showing.

**Class colour.** Your ring can take your class's colour, so one profile
shows each character in their own: green on a hunter, blue on a mage, and
so on. Switch it on from What's showing, or choose Pick, Class or Rainbow
under Colour on the Ring page. Anything set to follow your ring (the trail,
GCD ring, Sonar and others) comes along too, while anything you've given its
own colour keeps it. What's showing lists anything that isn't following,
with a Match all link to bring it along.

**Fixes**

- On/off switches that started off could show as a blank white shape in
  the game's Options window. They now always show properly.
- The Sword page no longer splits its `/console` command across two lines.
- Removed an old testing command left over from building the swing timer.

## 1.11.2

Updated for retail patch 12.1.5, so Lumen no longer shows as out of date
there.

## 1.11.0

**Lumen lives in the game's settings now.** Find it under Options > AddOns,
next to your other addons. Clicking Lumen opens the Looks page, and Ring,
Trail, GCD, Swing, Extras, Sword and Behaviour are listed underneath it.
Each page keeps Lumen's own controls (style previews, colour swatches, look
cards, Preview buttons), with the Enabled switch at the top.

`/lumen` opens it there, and `/lumen gcd` and `/lumen swing` go straight to
those pages. Lumen is also in the addon compartment button by the minimap.

The game doesn't allow its settings to open in combat, so in a fight
`/lumen` opens Lumen's own window instead. `/lumen window` opens that window
any time, if you prefer it.

## 1.10.3

**Founder's Laurel.** To celebrate the end of the Forever beta, there's a new
look on the Looks tab: a laurel wreath around your ring, gold and white
confetti behind it, and fireworks when you shake the mouse. Each part works
on its own too:

- **Laurel**, a new ring style (the tenth). Laurel branches climb both sides
  of your ring to a star at the top, tied with a red ribbon. The wreath takes
  your ring colour and stays upright even if the ring spins.
- **Confetti**, a new trail particle. Flecks flutter down, spinning and
  flipping, some paler than others.
- **Fireworks**, a new effect on the Extras tab. A burst of sparks goes off
  when you shake the mouse, or every few seconds if you like. Choose mixed
  colours or your own, set the size, and there's a little show when you level
  up. A Preview button sets one off.

The first time you log in before 1 November, a window thanks everyone who
tested with Lumen through the beta and offers to try the look on. It won't
appear after October. `/lumen thanks` brings it back any time.

**Spotlight is gone.** It dimmed the parts of the game you need to see, and
shake-to-flare already does its job better. Fireworks takes its place on the
Extras tab, and the Lighthouse look, which was built around it, is now
Founder's Laurel. If you had Spotlight on, it's simply switched off; nothing
else changes.

## 1.9.3

**Swing timer.** A new ring around everything else fills as your next
auto-attack comes round. The left half fills for your main hand and the
right half for your off hand, and each one swings when it reaches the top.
With one weapon, or while you're shooting, both halves fill together. It
flashes on each swing, only shows while you're auto-attacking, and sits
just outside your ring, or outside the GCD ring when that's on the outside
too. It's off by default: switch it on from the new **Swing** tab, or type
`/lumen swing` to go straight there.

Ranged covers Auto Shot and wands, and it's exact, because every shot
reports itself. When a mob reaches you and you go into melee, the ring
switches over by itself, and back again when you start shooting.

Forever doesn't let addons read the combat log, so melee is timed from the
hits your target takes. Lumen looks for the steady beat of hits one weapon
swing apart and follows that, so your pet's and other players' hits are
ignored. It locks on within a couple of swings (the fill is faint until it
does), keeps up with haste and new weapons, catches up after you've been
out of range, and brings your next swing forward when you parry. It's spot
on when you're the one hitting the target, and can wobble when a lot of
people are.

You can pick the thickness, the colours for each hand, the opacity and the
flash, and Preview shows two swings with your current weapons.

`/lumen swinglog` records what the swing timer sees, if you ever need to
report a problem with it.

## 1.8.1

**The GCD ring has its own tab.** It used to be tucked away on the Extras
tab, so it now gets a **GCD** tab of its own with the on/off switch, a short
explanation of how it works, a line showing which spell it's timing from,
and all its look settings. A **Preview** button plays one sweep so you can
see the ring without casting anything, even while it's switched off.

`/lumen gcd` opens the tab directly.

The Extras tab now holds just Sonar and Spotlight.

If you're updating, a small window in the middle of the screen tells you
once that the GCD ring has moved, with a **Show me** button that opens the
tab. It waits until you're out of combat, and new installs don't see it.

## 1.7.1

Long profile names fit properly. The profile dropdown now has its own row,
and a name too long to fit ends in "..." instead of wrapping. The New
profile window says **Copy current profile** and spells out which profile
you're copying underneath, and the footer no longer runs into the version
number.

## 1.7.0

**GCD ring.** A new ring on the Extras tab fills clockwise as your global
cooldown runs, then flashes when you're free to cast again. It sits inside
or outside your ring, follows its position and size, and comes in thin,
medium or bold, in your ring's colour or any swatch, at any opacity.

On the Forever beta, cooldown timings are hidden from addons in combat, so
Lumen watches whether an ordinary spell is on the global cooldown and times
it from that. It learns the spell from your first cast of anything without
a cooldown of its own (Frostbolt, for example) and remembers it for that
character. Out of combat it uses the exact timings when the game allows it.

With the Reticle ring style, the brackets can open wide as the GCD starts
and close in on the cursor as it runs, instead of showing a separate ring.
That's on by default.

`/lumen gcdtest` prints each GCD's length in chat, if you ever want to
check the timing.

**Profiles.** Save your setup as a named profile and use it on any
character. The Behaviour tab has a profile dropdown, plus **New…** (start
from a copy of your current profile or from defaults) and **Delete** (click
twice). Characters on the same profile share it, so changes on one show up
on the others. Everyone starts on **Default**, which can't be deleted, and
a character whose profile is deleted goes back to it. The bottom of the
settings window shows which profile you're editing.

Profiles replace the "This character only" switch. Your setups carry over:
your account look becomes Default, and any character with its own look gets
a profile named after it.

**Reticle and Runes are now ring styles.** They're at the end of the Ring
tab's style row, so the ring's colour, size, opacity, breathe and offset all
apply to them. "Match ring colour" on the trail now matches them too. Spin
works on Runes; the Reticle doesn't spin. Hunter's Mark and Arcane Ward use
these styles, and saved settings with the reticle or rune circle switched on
convert automatically.

**The trail follows the ring.** A new **Follow the ring** switch on the
Trail tab, on by default, starts the trail wherever your ring is, offset
included. Switch it off to give the trail its own X and Y offset.

**Extras** now holds Sonar, Spotlight and the GCD ring, all of which sit on
your ring and move with its offset.

## 1.4.2

**Move the ring and trail off the click point.** The Ring and Trail tabs
each have X and Y offset sliders, in screen pixels: positive X moves right,
positive Y moves down. You can sit the ring over the body of the gauntlet
instead of its fingertip, or have the trail come off the back of the hand.

The ring's offset also moves the reticle, rune circle, sonar and
spotlight, so looks like Hunter's Mark and Arcane Ward shift with it. The
ring's halo and dark outline move too, and the shake flare swells around
the new spot.

**Reset to 0, 0** under each pair of sliders puts it back on the click
point. Offsets stay put when you pick a different look, since they're
about lining up with your cursor rather than part of the style.

## 1.3.2

**Did someone say....?** A new Sword tab puts a sword in your cursor's
hand. The game always draws its own cursor on top, so the gauntlet sits
over the sword's grip and looks like it's holding it. A crackling ball of
lightning sits in the hole of the blade, and a jagged lightning bolt
trails behind it as you move, forking and flickering before it fades.

Turning it on switches off your ring, trail and extras. Turning it off
brings back the ones that were on before, and anything you switched on in
the meantime stays on. Picking a look from the Looks tab puts the sword
away.

The lightning ball and trail can each be switched off, and the lightning
can use any of the twelve swatches or match your ring's colour. Sliders
set how far right and down the grip sits, the sword's length and its
angle. There's also an option to hide the sword while the game shows its
attack, loot or talk cursor. The defaults are set for a 32 x 32 cursor.
If yours is larger, `/console cursorSizePreferred 0` sets it to 32 x 32.

`/lumen cursortest` opens a small window with the same controls, so you
can line the sword up while watching your cursor.

**Spinning effects keep their size.** The spinning ring, rune circle and
star particles are now rotated a different way, so turning never changes
how big they draw.

## 1.2.0

**Account-wide or per-character settings.** Every character still shares
one look by default. Switch on **This character only** on the Behaviour
tab and that character gets its own. It starts from a copy of your current
look, so nothing changes until you start tweaking, and your other
characters keep theirs.

Switching it back off returns that character to the shared look without
losing its own, so you can flip between the two. **Copy account look
here** resets a character's look to the shared one.

The bottom of the settings window shows which look you're editing, and the
login message mentions it when a character is using its own. Reset to
defaults and `/lumen reset` only reset the look you're currently editing.

**Saving.** Now that the Forever beta saves addon settings properly, Lumen
no longer warns at login that your changes might be lost. Settings.lua
stays as an optional backup of your account look.

## 1.1.0

**Four new effects, on a new Extras tab.** Each one can run alone or
alongside the ring and trail.

**Reticle.** Four corner brackets frame the cursor like a target lock.
Shake the mouse and they fly outward, then snap back in.

**Rune Circle.** A ring of runes turns slowly around the cursor. Set its
size, colour, and how fast and which way it spins.

**Sonar.** Rings ripple out from the cursor every few seconds, and
whenever you shake the mouse. Set the gap between pings (or zero for
shake-only) and how far they reach.

**Spotlight.** Dims the game world and leaves a pool of light around your
cursor. Your action bars and other UI stay bright. By default it only
appears for a moment after a shake, closing in on the cursor as it lights
up. Switch that off to keep it on all the time. Radius and darkness are
adjustable.

Each effect can use the ring's colour (rainbow included) or one of twelve
swatches.

**Four new looks** show them off: Hunter's Mark (gold reticle), Arcane
Ward (rune circle and drifting stars), Beacon (sonar pings) and
Lighthouse (spotlight on shake). Picking any look now also switches off
extras that look doesn't use, so looks don't stack on top of each other.

**Settings.lua** now includes the new effects when you use Save to file.
If you saved your settings with 1.0.1, those still load. The new effects
start switched off.

## 1.0.1

First public release.

**A ring around your cursor.** Seven styles: Hairline, Classic, Bold, Soft
Glow, Double, Dotted and Dashed. Set any colour with red, green and blue
sliders or pick one of twelve swatches, or let it cycle through the
rainbow. Size, opacity, a gentle breathing pulse and spin are all
adjustable. An optional soft halo makes it glow, and a faint dark outline
keeps it visible over snow, fire and bright spell effects.

**A trail behind it.** Six particle types: Glow, Spark, Star, Bubble,
Diamond and Heart. Length, spacing, size and opacity are adjustable.
The trail can match the ring's colour, take its own, or run as a rainbow
ribbon, and particles can shrink as they fade or drift away like embers.

**Shake to flare.** Lose the cursor in a busy fight, give the mouse a quick
wiggle, and the ring swells up so you can spot it, then settles back.

**Eight ready-made looks** to start from: Frost Wisp, Arcane Sigil, Fel
Ember, Holy Light, Blood Moon, Sweetheart, Prism Comet and Minimal.

**Stays out of the way.** Nothing sits on your screen but the effect. It
can hide while you hold a mouse button to steer the camera, show only in
combat, or fade out when the mouse sits still and come back the moment you
move.

**Settings that survive a restart on the Forever beta.** The beta saves
addon settings at logout but doesn't load them back, so Lumen also reads a
Settings.lua file in its folder. Set things up in `/lumen`, press **Save to
file** on the Behaviour tab, paste the text into Settings.lua, and your
look loads every time. On a client where saving works, the file is simply
ignored in favour of your in-game settings.
