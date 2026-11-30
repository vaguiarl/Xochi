/-!
Run `lean --run tests/physics/Perspective.lean` from xochi-ios. The kernel
checks the rules for a manual camera cut. The executable then compares the
phase table with Godot and checks cuts during a two-helmet delivery.

The world type includes Xochi's movement, jump budget and held gesture,
the fate of boats and foes, the order, clock, score and live music playback.
A cut preserves the current world. Subsequent physics ticks use the chosen
control and collision layout. Godot checks actual touch, contacts and audio.
-/
namespace Xochi.Perspective

inductive View | canal | side deriving DecidableEq
inductive Phase | ready | playing | paused | splash | result | leaving | unsupported

def other : View → View | .canal => .side | .side => .canal

def maySwitch : Phase → Bool
  | .ready | .playing => true
  | _ => false

structure State (α : Type) where
  view : View
  manual : Bool
  world : α

def tap (phase : Phase) (s : State α) : State α :=
  if maySwitch phase then { s with view := other s.view, manual := true } else s

-- A captured button gesture belongs to its finger until release. A
-- successful release feeds exactly one camera event to the level.
def release (owner : Option Nat) (finger : Nat) (inside canceled : Bool) :
    Option Nat × Bool :=
  if owner == some finger then (none, inside && !canceled) else (owner, false)

theorem different_finger (other finger : Nat) (h : other ≠ finger) (i c : Bool) :
    release (some other) finger i c = (some other, false) := by
  simp [release, h]

theorem cancel_or_outside (finger : Nat) (inside canceled : Bool)
    (h : canceled = true ∨ inside = false) :
    release (some finger) finger inside canceled = (none, false) := by
  rcases h with h | h <;> simp [release, h]

theorem one_event_per_release (finger : Nat) :
    release (some finger) finger true false = (none, true) ∧
    release none finger true false = (none, false) := by simp [release]

def suggest (v : View) (s : State α) : State α :=
  if s.manual then s else { s with view := v }

theorem blocked (s : State α) (h : maySwitch p = false) : tap p s = s := by
  simp [tap, h]

theorem two_taps (s : State α) (h : maySwitch p = true) :
    tap p (tap p s) = { s with manual := true } := by
  cases s with
  | mk v m w => cases v <;> simp [tap, h, other]

theorem chosen_view_survives_cue (s : State α) (h : maySwitch p = true) (v : View) :
    suggest v (tap p s) = tap p s := by simp [suggest, tap, h]

-- A cut never spends a jump, moves a rider, restarts a song or advances time.
theorem tap_world (p : Phase) (s : State α) : (tap p s).world = s.world := by
  unfold tap
  split <;> rfl

-- Physics takes the active view as well as the world. In particular, a
-- post-cut landing may succeed when the old view required a lateral steer.
def tick (advance : View → α → α) (s : State α) : State α :=
  { s with world := advance s.view s.world }

theorem tick_after_cut (advance : View → α → α) (p : Phase) (s : State α)
    (h : maySwitch p = true) :
    (tick advance (tap p s)).world = advance (other s.view) s.world := by
  simp [tick, tap, h]

def table : String := Id.run do
  let phases := [Phase.ready, .playing, .paused, .splash, .result, .leaving]
  let views := [View.canal, .side]
  let label (v : View) := match v with | .canal => "canal" | .side => "side"
  let both := phases.flatMap fun p => views.map fun v => label (tap p ⟨v, false, ()⟩).view
  return "[ViewTable] " ++ String.intercalate " " (both ++ [label (tap .unsupported ⟨.side, false, ()⟩).view])

end Xochi.Perspective

def main : IO Unit := do
  let result ← IO.Process.output { cmd := "godot", args := #["--headless", "--fixed-fps", "60",
    "--path", ".", "--script", "res://tests/camera_switch_spec.gd"] }
  let lines := result.stdout.splitOn "\n"
  unless result.exitCode == 0 && lines.contains Xochi.Perspective.table &&
      lines.any (·.startsWith "[SwitchReplay] PASS") do
    throw (IO.userError s!"Perspective rules disagree with the running game.\n{result.stdout}\n{result.stderr}")
  IO.println Xochi.Perspective.table
  IO.println "Lean phase table and live camera cuts agree."
