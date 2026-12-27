---
name: manim
description: Make mathematical and explanatory animations in Python with Manim Community - equations, graphs, geometry, diagrams, algorithm walkthroughs - rendered to MP4 or transparent video for overlay. Use for maths, science or data explainers in the 3Blue1Brown style.
---

# Manim Community

Source: https://github.com/ManimCommunity/manim. If `manim` is missing, run `bash scripts/setup-video-tools.sh manim` (on Windows: `powershell -ExecutionPolicy Bypass -File scripts/setup-video-tools.ps1 -Only manim`).

This is Manim **Community**: `from manim import *`. Do not use ManimGL syntax (`from manimlib import *`, `ShowCreation`, `TextMobject`).

```python
from manim import *

class Demo(Scene):
    def construct(self):
        eq = MathTex(r"a^2 + b^2 = c^2")
        self.play(Write(eq))
        self.play(eq.animate.to_edge(UP))
        axes = Axes(x_range=[-3, 3], y_range=[0, 9, 3], x_length=6, y_length=4)
        self.play(Create(axes), Create(axes.plot(lambda x: x**2, color=YELLOW)))
        self.wait()
```

```bash
manim -ql scene.py Demo              # draft, 480p15
manim -qh scene.py Demo              # final, 1080p60
manim -ql -s scene.py Demo           # last frame only, to check layout
manim -qh -t --format mov scene.py Demo   # transparent, to overlay on footage
manim -qh -r 1080,1920 scene.py Demo      # vertical pixels
```

- Output goes to `media/videos/<file>/<quality>/`.
- Draft and check stills before the final render.
- `Text` for ordinary words, `MathTex` for formulas (needs LaTeX). Use raw strings.
- For vertical video also set `config.frame_width = 4.5; config.frame_height = 8` at the top of the file, or shapes are stretched or cropped.
- Use `Transform` / `ReplacementTransform` for morphs, `VGroup(...).arrange()` for layout, `ValueTracker` with `always_redraw` for continuous motion, and `ThreeDScene` for 3D.
