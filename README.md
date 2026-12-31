<p align="center">
  <a href="https://www.youtube.com/watch?v=LVH6I98z--8">
    <picture>
      <source media="(prefers-reduced-motion: reduce)" srcset="docs/trailer/cover.webp">
      <img src="docs/trailer/teaser.webp" width="100%" alt="Crazy Bite! Watch Just 5 Minutes, the 33-second gameplay trailer">
    </picture>
  </a>
</p>

<p align="center">
  <strong>Android closed beta · Sign-ups are open</strong><br>
  <a href="https://docs.google.com/forms/d/e/1FAIpQLSdITccxfLG71fAkkfXonlB09ydoZGm-xTe9U0ecgZO_WetdPw/viewform"><img src="docs/android/beta.svg" width="306" alt="Request beta access"></a><br>
  Enter the email you use for Google Play. FireFly Team adds testers manually.<br>
  <a href="https://docs.google.com/forms/d/e/1FAIpQLSdITccxfLG71fAkkfXonlB09ydoZGm-xTe9U0ecgZO_WetdPw/viewform">Подати заявку на бета-тест</a> · <a href="docs/privacy.md">Privacy</a>
</p>

<p align="center">
  <sub>Android 10+ (ARM64) &nbsp; · &nbsp; Already in the beta? <a href="https://play.google.com/store/apps/details?id=org.fireflyteam.crazybite">Open in Google Play</a></sub>
</p>

# Crazy Bite!

**How big a fish can you catch with a 20 g bleak?**

At dawn on the Dnipro you save a tiny bleak for live bait. Fourteen hours later you’re still on the same bank, the bite alarm is ringing and the reel is screaming. So much for “just five minutes.”

Crazy Bite! is a mobile fishing sim set on three Ukrainian waters. Fish a float, work a feeder or rig a heavy rod for catfish. Play in portrait mode in **English**, **Ukrainian** or **German**.

**Auf Deutsch spielen** · Wähle auf dem Startbildschirm oder auf der Karte unter [Einstellungen → Sprache](docs/screenshots/settings-de.png) **Deutsch** aus. Öffne im Fangbuch den [Angelguide](docs/screenshots/guide-de.png). In 34 bebilderten Lektionen lernst du, wie du mit Pose oder Futterkorb angelst.

## On the water

Open **Journal → Fishing guide** for a walkthrough of your first rig. Start on the **Dnipro** with your [whip pole](docs/screenshots/shop-rods.png) and [white stick float](docs/screenshots/shop-floats.png) already [rigged](docs/screenshots/tackle.png). Cast 7 m and set the drop to 0.4 m to try for bleak. [Bread](docs/screenshots/shop-bait.png) is first under **Shop → Gear → Bait** and comes in packs of 10 for 0 gold. Each cast uses one piece. Try it for small roach and bleak. Under **Shop → Gear → Hooks**, you can [refill your size 16 hooks](docs/screenshots/shop-hooks.png) to 14 for 0 gold.

Watch the [whip pole bend](docs/screenshots/whip.png) as a crucian carp pulls. A 350 g fish will flex the tip, while a kilo fish brings much more of the rod into play. Miss a strike and the fish may take your bait. If you see **Bait eaten!**, retrieve and cast again.

Release a fish straight away or from the keepnet for **10% extra catch XP** (rounded, at least 1 XP). Your [journal](docs/screenshots/journal.png) remembers the heaviest fish of each species even if you let it go. A gold star means you’ve landed a trophy of that species.

Tap the trophy on the [map](docs/screenshots/map.png) to see [12 achievements](docs/screenshots/achievements.png) and claim pearls. Try **Trophy hat** by landing three fish within 8 m of shore on Lake Svitiaz.

## Three waters, three moods

| Water | Opens at | Character & inhabitants |
| :--- | :--- | :--- |
| **Dnipro River** | Level 1 | Bleak and roach feed in the shallows of this broad lowland river. Look for carp and bream on the shelves and slopes. After dark, try the deep channel for Wels catfish. |
| **Lake Svitiaz** | Level 7 | Clear shallows give way to steep drop-offs. Crucian carp and tench favour the quiet margins. Perch patrol the ledges by day, while brown bullhead and eel feed on the bottom at night. |
| **Tisza River** | Level 14 | A fast mountain river with gravel bars and stony riffles. Trout and chub wait where currents meet, grayling feed below the riffles, nase hug the shallows and barbel hold deep in the current. |

<p align="center">
  <a href="docs/screenshots/shop-accessories.png"><img src="docs/screenshots/shop-accessories.png" width="42%" alt="The mixing bucket in the Accessories section of the tackle shop"></a>
  &nbsp;
  <a href="docs/screenshots/gameplay-tisza.png"><img src="docs/screenshots/gameplay-tisza.png" width="42%" alt="The float on the Tisza and a timer showing how long the school will keep feeding"></a>
</p>

Pick up a bucket under **Shop → Gear → Accessories**. Mix groundbait with water and start with a small helping. The little fish tend to arrive first. Leave the spot to settle and bigger fish are more likely to move in. A small top-up keeps the school feeding. Throw in too much and the bite slows down.

The same applies when you fish a feeder. If a fish weighing at least 1 kg gets away, the school scatters for up to 18 seconds. When the caption turns orange, the timer shows how long to wait before the spot recovers.

## When the line goes slack

A sudden slack line can mean a bream has picked up your bait and turned towards you. **Strike.** Watch the rod tip follow the fish. If the tension climbs into the red, ease off the drag and let the fish run. Reel in as it tires, then slide the net under it.

<p align="center">
  <a href="docs/screenshots/gameplay-fight.png"><img src="docs/screenshots/gameplay-fight.png" width="42%" alt="A brown trout clears the Tisza, pulling the float into the air on a taut line"></a>
  &nbsp;
  <a href="docs/screenshots/gameplay-catch.png"><img src="docs/screenshots/gameplay-catch.png" width="42%" alt="A 13.587 kg Wels catfish enters the journal as a trophy"></a>
</p>

**Listen to the drag.** Each click was recorded from a real fishing reel. When a fish runs, the clicks get closer together without going up in pitch.

## Run the game

Use [Godot 4.8](https://godotengine.org/download/) with the Mobile renderer.

```sh
git clone https://github.com/mucorius/crazybite.git
godot --editor --path crazybite
```

Once the assets finish importing, press **F5**. On desktop, click and drag to play with the mouse. Ready-to-install Android builds are available through the [Google Play closed beta](https://docs.google.com/forms/d/e/1FAIpQLSdITccxfLG71fAkkfXonlB09ydoZGm-xTe9U0ecgZO_WetdPw/viewform).

<details>
<summary><strong>Inside the simulation</strong></summary>

- [River current](scripts/tisza_current.gd) and [float bites](scripts/float_bites.gd)
- [Line tension](scripts/line_fight.gd), [rod bend](scripts/rod_bend.gd) and [reel audio](scripts/drag_clicks.gd)
- [Species and habitat notes](scripts/fish_catalog.gd) and [depth charts](scripts/depth_chart.gd)

</details>

---

<p align="center">Made by <a href="https://github.com/mucorius">@mucorius</a> &nbsp; · &nbsp; <em>Дурію від прикормки!</em></p>
