<p align="center">
  <a href="https://cdn.jsdelivr.net/gh/mucorius/crazybite@ac50718/docs/trailer/just-five-minutes.mp4">
    <picture>
      <source media="(prefers-reduced-motion: reduce)" srcset="docs/trailer/cover.webp">
      <img src="docs/trailer/teaser.webp" width="100%" alt="Crazy Bite! Watch Just 5 Minutes, the 33-second gameplay trailer">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://github.com/mucorius/crazybite/releases/latest/download/Crazy-Bite.apk"><img src="docs/android/download.svg" width="306" alt="Download the latest Crazy Bite! APK for Android"></a><br>
  <sub>Android 10+ (ARM64) &nbsp; · &nbsp; <a href="https://github.com/mucorius/crazybite/releases">All releases</a></sub>
</p>

# Crazy Bite!

**How big a fish can you catch with a 20 g bleak?**

At dawn on Lake Svitiaz, you decide to keep your first catch as live bait. Fourteen hours later, you’re on the Dnipro, the bite alarm is ringing and the reel is screaming. So much for “just five minutes.”

Crazy Bite! is a mobile fishing sim set on three Ukrainian waters. Fish a float, work a feeder or rig a heavy rod for catfish. Play in portrait mode in **English** or **Ukrainian**.

## Where would you cast?

| Water | A tip from the field journal |
| :--- | :--- |
| **Lake Svitiaz** | Try sweetcorn on the bottom 12 m out for tench. After dark, fish a worm past the first drop for eel. |
| **Tisza River** | For brown trout, drift a worm at mid-depth where fast water meets slow. Try a maggot below the riffle for grayling. |
| **Dnipro River** | Cast a feeder with Carp mix to the shelf at 26 m. At night, rig the Wels 300 with live bait for catfish in the deep pool at 54 m. |

<p align="center">
  <a href="docs/screenshots/shop-groundbait.png"><img src="docs/screenshots/shop-groundbait.png" width="42%" alt="Choosing groundbait and a mixing bucket in the tackle shop"></a>
  &nbsp;
  <a href="docs/screenshots/gameplay-tisza.png"><img src="docs/screenshots/gameplay-tisza.png" width="42%" alt="Watching the float drift down the Tisza with a worm on the hook"></a>
</p>

Buy a bucket at the tackle shop, mix groundbait with water by hand and throw a few balls over your spot. While the cloud spreads, watch the float.

## When the line goes slack

A sudden slack line can mean a bream has picked up your bait and turned towards you. **Strike.** Watch the rod tip follow the fish. If the tension climbs into the red, ease off the drag and let the fish run. Reel in as it tires, then slide the net under it.

<p align="center">
  <a href="docs/screenshots/gameplay-fight.png"><img src="docs/screenshots/gameplay-fight.png" width="42%" alt="The tension gauge calls for less pressure with 13.3 metres of line out"></a>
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

Once the assets finish importing, press **F5**. On desktop, click and drag to play with the mouse. Ready-to-install builds are currently available for Android only.

<details>
<summary><strong>Inside the simulation</strong></summary>

- [River current](scripts/tisza_current.gd) and [float bites](scripts/float_bites.gd)
- [Line tension](scripts/line_fight.gd), [rod bend](scripts/rod_bend.gd) and [reel audio](scripts/drag_clicks.gd)
- [Species and habitat notes](scripts/fish_catalog.gd) and [depth charts](scripts/depth_chart.gd)

</details>

---

<p align="center">Made by <a href="https://github.com/mucorius">@mucorius</a> &nbsp; · &nbsp; <em>Дурію від прикормки!</em></p>
