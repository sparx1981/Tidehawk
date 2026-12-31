# Tidehawk Atoll rendering checks

Run on each revision with Godot 4.7.2 and the mobile renderer. Use a writable output prefix outside the project.

```sh
godot --audio-driver Dummy --resolution 1560x720 --fixed-fps 60 -s tools/altitude_check.gd -- /tmp/atoll-
```

Compare the **1** frames between builds. The **0** frames simulate the older 140 m limit to catch the grey-band regression. Camera positions and speed are fixed. The water shader continues animating.

| Tactical view | Calls 43 | Calls 44 | Primitives 43 | Primitives 44 |
|---|---:|---:|---:|---:|
| High hover | 1035 | 797 | 863750 | 868126 |
| 64 m/s | 1054 | 866 | 996650 | 1004010 |
| Low hover | 747 | 530 | 698438 | 758702 |

These are single-frame Godot rendering counters on desktop Vulkan llvmpipe. They include secondary passes. Grouping rocks by shape per island reduces submissions but can draw offscreen rocks when another member is visible. Check low hover over HQ and the climb north at full speed on physical Android before drawing conclusions about frame times. The Grove Survey measures a separate scene.
