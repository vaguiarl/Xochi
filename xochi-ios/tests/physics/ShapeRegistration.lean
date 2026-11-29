/-!
Godot 4.7 (5b4e0cb0), 2D BVH shape registration.

This is a model of the control decisions in godot_broad_phase_2d_bvh.{h,cpp},
core/math/bvh_public.inc (item_set_tree), and core/math/bvh.h (create, set_tree).
The payload can contain the leaf, bounds, pair queue and previous history. Insertion
supplies this payload with its tight leaf and expanded pair bounds already set.
The callbacks stand for tree reinsertion and an immediate full pair check.
The C++ implementation and floating-point geometry are outside this proof.
-/
namespace Xochi.ShapeRegistration

structure Filter where
  tree : Nat
  mask : Nat
  deriving DecidableEq, BEq

-- Tree IDs are 0 (static) and 1 (dynamic). Their flag bits are 1 and 2.
def filterFor (isStatic : Bool) : Filter :=
  if isStatic then ⟨0, 1 <<< 1⟩ else ⟨1, (1 <<< 0) ||| (1 <<< 1)⟩

structure Item (α : Type) where
  filter : Filter
  active : Bool
  payload : α

-- BVH::create inserts an active item and performs the initial full pair check.
def create (isStatic : Bool) (inserted : α) (checkPairs : α → α) : Item α :=
  ⟨filterFor isStatic, true, checkPairs inserted⟩

def itemSetTree (s : Item α) (target : Filter) (reinsert : α → α) : Item α × Bool :=
  let changed := s.filter.tree != target.tree || s.filter.mask != target.mask
  (⟨target, s.active, if s.active && changed then reinsert s.payload else s.payload⟩, changed)

-- GodotPhysics2D enables BVH pair tracking. set_static passes forceCheck = false.
def setTree (s : Item α) (target : Filter) (forceCheck : Bool)
    (reinsert checkPairs : α → α) : Item α × Bool :=
  let (updated, changed) := itemSetTree s target reinsert
  let check := (forceCheck || changed) && updated.active
  ({ updated with payload := if check then checkPairs updated.payload else updated.payload }, check)

def setStatic (s : Item α) (isStatic : Bool) (reinsert checkPairs : α → α) :=
  setTree s (filterFor isStatic) false reinsert checkPairs

theorem setter_after_create (mode : Bool) (inserted : α) (reinsert checkPairs : α → α) :
    setStatic (create mode inserted checkPairs) mode reinsert checkPairs =
      (create mode inserted checkPairs, false) := by
  cases mode <;> rfl

-- Both registration paths still call move on this insertion. Its fat-bound and
-- pairing behavior may depend on the entire payload and the supplied geometry.
theorem same_after_move (mode : Bool) (inserted : α) (reinsert checkPairs : α → α)
    (move : Item α → β) :
    move (setStatic (create mode inserted checkPairs) mode reinsert checkPairs).1 =
      move (create mode inserted checkPairs) := by
  rw [setter_after_create]

-- On a later static → kinematic change, skipping the setter would leave (0, 2)
-- instead of (1, 3) and miss both reinsertion and the additional pair check.
theorem later_mode_switch (inserted : α) (reinsert checkPairs : α → α) :
    setStatic (create true inserted checkPairs) false reinsert checkPairs =
      (⟨⟨1, 3⟩, true, checkPairs (reinsert (checkPairs inserted))⟩, true) ∧
    (create true inserted checkPairs).filter ≠ ⟨1, 3⟩ := by
  refine ⟨rfl, ?_⟩
  change (⟨0, 2⟩ : Filter) ≠ ⟨1, 3⟩
  decide

end Xochi.ShapeRegistration
