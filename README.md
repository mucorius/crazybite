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
  <sub>Android 10+ (ARM64) &nbsp; · &nbsp; Google Play closed beta</sub>
</p>

# Crazy Bite!

**How big a fish can you catch with a 20 g bleak?**

At dawn on Lake Svitiaz, you decide to keep your first catch as live bait. Fourteen hours later, you’re on the Dnipro, the bite alarm is ringing and the reel is screaming. So much for “just five minutes.”

Crazy Bite! is a mobile fishing sim set on three Ukrainian waters. Fish a float, work a feeder or rig a heavy rod for catfish. Play in portrait mode in **English** or **Ukrainian**.

## New in Android 0.58

**Keep a little line in reserve.** A few metres from the bank, a carp’s back can break the surface as it makes one last run. A wels digs in on the bottom between pulls. A tired bream rolls onto its side. When a trout leaps, the float lifts with the line and splashes back down. All 15 catchable species have their own rhythm, and even two fish of the same size can fight differently.

Watch for bubbles over the groundbait, a ring of ripples or a few fry skipping ahead of a predator. Wait for the float to dip or the rod tip to move before you strike.

Already in the beta? [Update through Google Play](https://play.google.com/store/apps/details?id=org.fireflyteam.crazybite).

## On the water

Tap the trophy on the [map](docs/screenshots/map.png) to see [12 achievements](docs/screenshots/achievements.png) and claim pearls. Try **Trophy hat** by landing three fish within 8 m of the shore at Lake Svitiaz.

The whip bends more as a fish pulls. Your float can land a little to either side of the mark while the chosen distance and depth stay the same. Miss a strike and the fish may take your bait. If you see **Bait eaten!**, bring the empty hook back and cast again.

Map dragging is smoother, and water and rain take less time to render. To check performance on your phone, turn on **Settings → Show FPS**.

## Three waters, three moods

| Water | Character & inhabitants |
| :--- | :--- |
| **Lake Svitiaz** | Still, clear lake stepping down from calm nearshore shallows into deep drop-offs. Bleak, roach, crucian carp and tench keep to quiet water, perch patrol the ledges by day, bream graze the deeper slopes, and brown bullhead and secretive eel come alive along the bottom after dark. |
| **Tisza River** | Fast mountain river of stony riffles, gravel bars and a swift main current. Built for current-loving fish: brown trout ambush along the seam between fast and slow water, grayling take drifting food below the riffles, chub lurk on the edge of the flow, nase hug stony shallows, and powerful barbel feed tight to the bed in the deepest runs. |
| **Dnipro River** | Broad lowland river with steep drops, wide feeding shelves and deep channel pools. Surface and nearshore waters hold bleak, roach, crucian carp and perch; heavy common carp and bream roam the deeper shelves and slopes; and after nightfall, massive Wels catfish prowl the deep holes. |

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
