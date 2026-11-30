import Std

/-!
From xochi-ios run `lean --run tests/physics/SideRows.lean`.
Lane increases from the front bank to the back bank. These exact rational
formulas describe the side projection. The executable compares their
samples to the live renderer. A single thumb crosses real decks, switches
in flight and jumps short of the quay.
The physics engine supplies support contacts, steering and jump impulses.
-/
namespace Xochi.SideRows

def scale (lane : Rat) : Rat := 1 - lane / 760

def screenY (feet lane : Rat) : Rat :=
  548 + (feet - 548) * scale lane - 14 / 25 * lane

theorem farther_is_smaller {near far : Rat} (h : near < far) :
    scale far < scale near := by unfold scale; grind

theorem scale_positive {lane : Rat} (h : lane ≤ 235) : 0 < scale lane := by
  unfold scale
  grind

-- For a given lane, the entire airborne arc keeps its vertical order.
theorem jump_stays_above_deck {feet deck lane : Rat} (h : feet < deck) (bank : lane ≤ 235) :
    screenY feet lane < screenY deck lane := by
  have hs : feet - 548 < deck - 548 := by grind
  have hm := Rat.mul_lt_mul_of_pos_right hs (scale_positive bank)
  unfold screenY
  grind

-- At deck height, ground and water always sit higher in the far row.
-- The precise lower bound also covers jumps below the vanishing point.
theorem farther_is_higher {feet near far : Rat} (zone : 123 ≤ feet) (h : near < far) :
    screenY feet far < screenY feet near := by
  have coeff : 0 < (feet - 548) / 760 + 14 / 25 := by grind
  have hm := Rat.mul_lt_mul_of_pos_right h coeff
  unfold screenY scale
  grind

-- At a fixed deck elevation, the projected strip exactly represents the
-- visual row interval. The side physics below admits every row.
theorem between_edges_iff_on_lane (height left rider right : Rat) (deck : 123 ≤ height) :
    (screenY height right ≤ screenY height rider ∧ screenY height rider ≤ screenY height left) ↔
    (left ≤ rider ∧ rider ≤ right) := by
  have reflect (a b : Rat) : screenY height b ≤ screenY height a ↔ a ≤ b := by
    constructor
    · intro projected
      by_cases h : a ≤ b
      · exact h
      · have h' : b < a := by grind
        have rev := farther_is_higher deck h'
        grind
    · intro h
      by_cases eq : a = b
      · subst b; exact Rat.le_refl
      · have h' : a < b := by grind
        have rev := farther_is_higher deck h'
        grind
  rw [reflect, reflect]
  exact and_comm

-- The game checks the physical longitudinal span and contact height. The
-- rear view also checks the painted row of the deck/roof. Take those common
-- contact checks as a premise so this rule does not promise distant catches.
def acceptsContact (rear contact onRow : Bool) : Bool :=
  contact && (!rear || onRow)

theorem side_contact_independent_of_row (contact onRow : Bool) :
    acceptsContact false contact onRow = contact := by simp [acceptsContact]

theorem rear_contact_requires_row (contact onRow : Bool) :
    acceptsContact true contact onRow = (contact && onRow) := by simp [acceptsContact]

theorem side_cannot_bridge_open_water (onRow : Bool) :
    acceptsContact false false onRow = false := rfl

def sample (lane : Rat) : String :=
  let units (x : Rat) := x.floor
  String.intercalate "," [toString (units (scale lane * 1000)),
    toString (units (screenY 348 lane * 100)), toString (units (screenY 548 lane * 100))]

def table : String :=
  "[SideProjection] " ++ String.intercalate " " (([-152, -76, 0, 76, 152] : List Rat).map sample)

end Xochi.SideRows

def main : IO Unit := do
  let result ← IO.Process.output { cmd := "godot", args := #["--headless", "--fixed-fps", "60",
    "--path", ".", "--script", "res://tests/side_rows_spec.gd"] }
  let lines := result.stdout.splitOn "\n"
  unless result.exitCode == 0 && lines.contains Xochi.SideRows.table &&
      lines.any (·.startsWith "[SideRows] PASS") do
    throw (IO.userError s!"Expected {Xochi.SideRows.table}\n{result.stdout}\n{result.stderr}")
  IO.println Xochi.SideRows.table
  IO.println "Depth projection agrees with Godot on the two sampled elevations and five lanes."
