"""The intro video to P28, from slot machines to ADPO, one scene per storyboard row.

Each row of the storyboard in video/README.md is a function that plays its part
on any scene, and a scene class of its own, so that one part can be previewed
alone. Intro plays every part in order, which is the whole video. The parts end
on an empty frame, so they chain without seams.
"""

from collections.abc import Callable

from manim import (
    BLACK,
    BLUE_C,
    DOWN,
    GOLD,
    GRAY,
    GRAY_B,
    ITALIC,
    LEFT,
    LIGHT_GRAY,
    PI,
    RED,
    RIGHT,
    UP,
    WHITE,
    Animation,
    AnimationGroup,
    Create,
    Dot,
    FadeIn,
    FadeOut,
    Flash,
    LaggedStart,
    Line,
    MathTex,
    Rectangle,
    Rotate,
    RoundedRectangle,
    Scene,
    Succession,
    SurroundingRectangle,
    Text,
    Transform,
    VGroup,
    Write,
    there_and_back,
)

PAYOUT = GOLD


class Captions:
    """The line of text at the top that tells the story, since the video has no sound."""

    def __init__(self, scene: Scene) -> None:
        self.scene = scene
        self.line: Text | None = None

    def say(self, text: str, hold: float | None = None) -> None:
        """Replace the caption, then hold still for reading, 0.3 s a word unless told."""
        line = Text(text, font_size=32).to_edge(UP, buff=0.5)
        if line.width > 13:
            line.scale_to_fit_width(13)
        if self.line is None:
            self.scene.play(FadeIn(line, shift=0.2 * DOWN), run_time=0.7)
        else:
            self.scene.play(
                FadeOut(self.line, shift=0.2 * UP), FadeIn(line, shift=0.2 * DOWN), run_time=0.7
            )
        self.line = line
        hold = 0.3 * len(text.split()) if hold is None else hold
        if hold > 0:
            self.scene.wait(hold)


class SlotMachine(VGroup):
    """A cabinet with a lever, a window that shows the last payout, and a bar for the average."""

    BAR_WIDTH = 2.0

    def __init__(self, name: str) -> None:
        super().__init__()
        body = RoundedRectangle(
            corner_radius=0.25,
            width=2,
            height=2.6,
            stroke_color=BLUE_C,
            fill_color=BLUE_C,
            fill_opacity=0.15,
        )
        label = Text(name, font_size=40, color=BLUE_C).move_to(body.get_top() + 0.45 * DOWN)
        self.window = Rectangle(
            width=1.5,
            height=0.9,
            stroke_color=WHITE,
            stroke_width=2,
            fill_color=BLACK,
            fill_opacity=1,
        ).move_to(body.get_center() + 0.25 * DOWN)
        self.display = Text("?", font_size=44, color=GRAY).move_to(self.window)
        mount = Rectangle(
            width=0.2, height=0.5, stroke_width=0, fill_color=GRAY, fill_opacity=1
        ).next_to(body, RIGHT, buff=0)
        self.shaft = Line(
            mount.get_center(), mount.get_center() + 1.1 * UP, stroke_width=6, color=LIGHT_GRAY
        )
        self.lever = VGroup(self.shaft, Dot(self.shaft.get_end(), radius=0.14, color=RED))
        self.track = Rectangle(
            width=self.BAR_WIDTH, height=0.28, stroke_color=GRAY, stroke_width=2
        ).next_to(body, DOWN, buff=0.4)
        # Starts as a sliver, since a bar of width 0 cannot be stretched.
        self.bar = (
            Rectangle(width=0.01, height=0.28, stroke_width=0, fill_color=BLUE_C, fill_opacity=0.9)
            .move_to(self.track)
            .align_to(self.track, LEFT)
        )
        self.tally = Text("won 0 of 0", font_size=24).next_to(self.track, DOWN, buff=0.2)
        self.add(body, label, self.window, self.display, mount, self.lever)
        self.add(self.track, self.bar, self.tally)
        self.wins = 0
        self.pulls = 0

    def pull(self, paid: bool, run_time: float = 1.2) -> Animation:
        """Swing the lever, then show the payout and the new average."""
        self.pulls += 1
        self.wins += paid
        swing = Rotate(
            self.lever,
            angle=-0.7 * PI,
            about_point=self.shaft.get_start(),
            rate_func=there_and_back,
            run_time=run_time / 2,
        )
        result = Text("1" if paid else "0", font_size=44, color=PAYOUT if paid else GRAY)
        tally = Text(f"won {self.wins} of {self.pulls}", font_size=24).move_to(self.tally)
        bar = (
            self.bar.copy()
            .stretch_to_fit_width(max(self.BAR_WIDTH * self.wins / self.pulls, 0.01))
            .align_to(self.track, LEFT)
        )
        updates: list[Animation] = [
            Transform(self.display, result.move_to(self.window)),
            Transform(self.tally, tally),
            Transform(self.bar, bar),
        ]
        if paid:
            updates.append(Flash(self.window, color=PAYOUT, flash_radius=0.9, line_length=0.3))
        return Succession(swing, AnimationGroup(*updates, run_time=run_time / 2))

    def reveal(self, p: float) -> Animation:
        """Show the probability the machine pays with, in the window and as a tick on the bar."""
        x = self.track.get_left() + p * self.BAR_WIDTH * RIGHT
        tick = Line(x + 0.25 * UP, x + 0.25 * DOWN, color=PAYOUT, stroke_width=5)
        truth = Text(f"p = {p}", font_size=22, color=PAYOUT).move_to(self.window)
        return AnimationGroup(Transform(self.display, truth), Create(tick))


def title_card(scene: Scene) -> None:
    """The video's title, and the paper it introduces."""
    title = Text("From slot machines to ADPO", font_size=56)
    paper = VGroup(
        Text("Ji, He & Gu (2024)", font_size=28),
        Text(
            "Reinforcement Learning from Human Feedback with Active Queries",
            font_size=28,
            slant=ITALIC,
        ),
    ).arrange(DOWN, buff=0.15)
    paper.set_color(GRAY_B)
    VGroup(title, paper).arrange(DOWN, buff=0.6)
    scene.play(FadeIn(title, shift=0.2 * UP))
    scene.play(FadeIn(paper))
    scene.wait(2.5)
    scene.play(FadeOut(title, paper))


def slot_machines(scene: Scene) -> None:
    """Part 1: three slot machines, and the choice between exploring and exploiting.

    The pulls are scripted, not drawn at random, so that they tell the story:
    A pays on its first pull and looks best, B and C pay nothing once, and a
    greedy player would never touch them again, although C is the best machine.
    """
    title_card(scene)
    captions = Captions(scene)
    a, b, c = SlotMachine("A"), SlotMachine("B"), SlotMachine("C")
    VGroup(a, b, c).arrange(RIGHT, buff=1.4).shift(0.3 * DOWN)
    scene.play(LaggedStart(*(FadeIn(m, shift=0.3 * UP) for m in (a, b, c)), lag_ratio=0.2))
    captions.say("Each machine pays out with its own unknown probability.")

    captions.say("Explore: pull every lever once.", hold=0)
    for machine, paid in ((a, True), (b, False), (c, False)):
        scene.play(machine.pull(paid))
    scene.wait(0.5)

    captions.say("Exploit: keep pulling the lever that looks best.", hold=0)
    for paid in (False, True, False, False):
        scene.play(a.pull(paid, run_time=0.9))
    scene.wait(0.5)

    captions.say("B and C paid nothing once. Bad levers, or bad luck?")
    captions.say("Explore again: give C another chance.", hold=0)
    for _ in range(3):
        scene.play(c.pull(True, run_time=1))
    scene.wait(0.5)

    captions.say("Revealed: the true probabilities.", hold=0)
    scene.play(a.reveal(0.3), b.reveal(0.5), c.reveal(0.7))
    scene.play(Create(SurroundingRectangle(c, color=PAYOUT, buff=0.15)))
    scene.wait(1.5)

    # A was pulled five times and B once, where C pays 0.7 in expectation.
    captions.say("Regret: expected payout lost against the best lever.", hold=0)
    regret = MathTex(
        r"\text{regret} = 5 \cdot (0.7 - 0.3) + 1 \cdot (0.7 - 0.5) = 2.2", font_size=36
    ).to_edge(DOWN, buff=0.5)
    scene.play(Write(regret))
    scene.wait(3)

    captions.say("Bandit algorithms balance exploring and exploiting.")
    scene.play(FadeOut(*scene.mobjects))


PARTS: tuple[Callable[[Scene], None], ...] = (slot_machines,)


class SlotMachines(Scene):
    """Part 1: three slot machines, explore or exploit."""

    def construct(self) -> None:
        slot_machines(self)


class Intro(Scene):
    """The whole video, every part in order."""

    def construct(self) -> None:
        for part in PARTS:
            part(self)
