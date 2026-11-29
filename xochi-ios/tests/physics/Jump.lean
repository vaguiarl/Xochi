/- From xochi-ios: lean --run tests/physics/Jump.lean (Lean 4.35.0, Godot 4.7).
   The kernel checks the discrete rule. Running the file also checks the decision table
   against the actual Godot player. Godot supplies floor contacts, time and impulses. -/
namespace Xochi

-- These are all the operations that wrote coyote time or the former "jumped" flag.
inductive GroundEvent | reset | land | takeoff | graceExpires | unchanged

def legacyAfter : List GroundEvent → Bool × Bool
  | [] => (false, false)
  | event :: prior =>
    match event with
    | .reset => (false, false)
    | .land => (true, false)
    | .takeoff => (false, true)
    | .graceExpires => (false, (legacyAfter prior).2)
    | .unchanged => legacyAfter prior

theorem old_guard_eq_grace (events : List GroundEvent) :
    ((legacyAfter events).1 && !(legacyAfter events).2) = (legacyAfter events).1 := by
  induction events with
  | nil => rfl
  | cons event prior ih => cases event <;> first | rfl | exact ih

structure Flight where
  grace : Bool
  airKick : Bool

inductive Lift | wait | ground | air

def press (s : Flight) (buffered airborne : Bool) : Lift :=
  if !buffered then .wait
  else if s.grace then .ground
  else if s.airKick && airborne then .air
  else .wait

def after (s : Flight) : Lift → Flight
  | .wait => s
  | .ground => ⟨false, s.airKick⟩
  | .air => ⟨false, false⟩

def remaining (s : Flight) : Nat := s.grace.toNat + s.airKick.toNat

def used : Lift → Nat | .wait => 0 | .ground | .air => 1

theorem conserve (s : Flight) (buffered airborne : Bool) :
    used (press s buffered airborne) + remaining (after s (press s buffered airborne)) =
      remaining s := by
  rcases s with ⟨g, a⟩
  cases g <;> cases a <;> cases buffered <;> cases airborne <;> decide

-- Expiring grace and an accepted hyper both close the ground window and preserve the kick.
inductive FlightEvent | normal (buffered airborne : Bool) | closeGrace

def launches (s : Flight) : List FlightEvent → Nat
  | [] => 0
  | .closeGrace :: later => launches ⟨false, s.airKick⟩ later
  | .normal buffered airborne :: later =>
    let lift := press s buffered airborne
    used lift + launches (after s lift) later

theorem launches_le_remaining (s : Flight) (inputs : List FlightEvent) :
    launches s inputs ≤ remaining s := by
  induction inputs generalizing s with
  | nil => exact Nat.zero_le _
  | cons input later ih =>
    cases input with
    | closeGrace =>
      apply Nat.le_trans (ih ⟨false, s.airKick⟩)
      rcases s with ⟨g, a⟩
      cases g <;> cases a <;> decide
    | normal b a =>
      rw [← conserve s b a]
      exact Nat.add_le_add_left (ih _) _

-- An epoch starts on landing. A kite spring may replenish the kick and starts a new epoch.
theorem two_from_deck (inputs : List FlightEvent) : launches ⟨true, true⟩ inputs ≤ 2 :=
  launches_le_remaining _ _

theorem air_kick_once (inputs : List FlightEvent) : launches ⟨false, true⟩ inputs ≤ 1 :=
  launches_le_remaining _ _

theorem coyote_then_air :
    launches ⟨true, true⟩ [.normal true true, .normal true true, .normal true true] = 2 := rfl

def observation (buffered grace kick airborne : Bool) : String := Id.run do
  let state : Flight := ⟨grace, kick⟩
  let lift := press state buffered airborne
  let word := match lift with | .wait => "wait" | .ground => "ground" | .air => "air"
  let next := after state lift
  return s!"{word}{next.grace.toNat}{next.airKick.toNat}"

end Xochi

def main : IO Unit := do
  let bits := [false, true]
  let table := bits.flatMap fun b => bits.flatMap fun g =>
    bits.flatMap fun k => bits.map fun a => Xochi.observation b g k a
  let expected := "[JumpTable] " ++ String.intercalate " " table
  let game ← IO.Process.output { cmd := "godot", args := #["--headless", "--fixed-fps", "60",
    "--path", ".", "--script", "res://tests/player_spec.gd"] }
  unless game.exitCode == 0 && (game.stdout.splitOn "\n").contains expected do
    throw (IO.userError s!"Player or jump table check failed.\n{game.stdout}\n{game.stderr}")
  IO.println "All 16 Godot jump decisions and next states match the Lean model."
