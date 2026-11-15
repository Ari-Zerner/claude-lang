import Std.Tactic.Do
open Std.Do
set_option linter.deprecated.syntax false
set_option linter.unusedSimpArgs false

-- Probe for D35 (night 11, 2026-11-15): how a contract says something about every item of a list.
-- The prelude below is what clc emitted that night (`clc build --emit-lean`); the probe starts at "=====".
-- Run: lean trials/lean/quant.lean   (about 15 s). Expected: the four clSpec_ theorems of part 2 and
-- all_ge_push_1 depend on no axiom of ours; the three controls print CLGAP and depend on clGap.

/-- The process's real stderr (or stdout): `#eval`, which runs the examples, captures `IO.getStderr` and prints it
only when the command finishes, so a message written there just before `exit` would be lost. -/
def clRealOut (path : String) (line : String) : IO Unit := do
  try
    let h ← IO.FS.Handle.mk path .append
    h.putStrLn line
    h.flush
  catch _ => if path == "/dev/stderr" then IO.eprintln line else IO.println line
unsafe def clTrapImpl {α : Type} [Inhabited α] (msg : String) : α :=
  match unsafeIO (do (← IO.getStdout).flush; clRealOut "/dev/stderr" msg; (IO.Process.exit 70 : IO α)) with
  | .ok a => a
  | .error _ => default
/-- What a trap is worth to a proof: some value of its type, and nothing more is known. Not `default`: a
function ends in "if the `ensures` is broken, trap", so with 0 for a trapped Int a proof could show `ensures
result >= 0` from the very trap that reports it broken. (It did, in loop proofs, until night 9.) -/
opaque clTrapVal {α : Type} [Inhabited α] : α
/-- A runtime error (D16): `clTrapVal` as far as the kernel is concerned, so a proof can't use it; at run time
it prints `msg` and exits 70. -/
@[implemented_by clTrapImpl, noinline, never_extract]
def clTrap {α : Type} [Inhabited α] (msg : String) : α := clTrapVal

def clFile : String := "probe.cl"
def clAtImpl (line col : Nat) : String := clFile ++ ":" ++ toString line ++ ":" ++ toString col
/-- A place in the source, `file:line:col`, for a trap's message. To the kernel every place is `""`: a place is
no part of any value (a trap is `clTrapVal` whatever it would print), and to a proof `xs[i]` or a call `f(x)` must
be one value wherever it is written, which `clAt_eq` gives `grind`. It also keeps the file's path out of every
term: with a 100-character path in each place, `grind` ran out of recursion depth comparing them. At run time
it is the real place; `clAt 6 10` is a closed term, so it is computed once, not on each pass of a loop. -/
@[implemented_by clAtImpl] def clAt (line col : Nat) : String := ""
@[grind =] theorem clAt_eq (line col : Nat) : clAt line col = "" := rfl

@[inline] def clDiv (a b : Int) (msg : String) : Int := if b == 0 then clTrap msg else a / b
@[inline] def clMod (a b : Int) (msg : String) : Int := if b == 0 then clTrap msg else a % b
/-- What termination proofs need about `%` (D28): gcd's `b.natAbs` goes down because `a % b` is below `|b|`. -/
theorem clMod_bound (a b : Int) (m : String) (h : b ≠ 0) : 0 ≤ clMod a b m ∧ clMod a b m < b.natAbs := by
  simp only [clMod, beq_iff_eq, h, ite_false]; exact ⟨Int.emod_nonneg a h, Int.emod_lt a h⟩
/-- To a proof `a / b` and `a % b` are Lean's own `/` and `%` when b isn't 0; by 0 they are a trap, of which
nothing is known. Without `clMod_v` a proof knew only `%`'s bounds, not that `m % 10` is `m` below 10 or that
`m` is `10 * (m / 10) + m % 10`. -/
@[grind =] theorem clDiv_v (a b : Int) (m : String) (h : b ≠ 0) : clDiv a b m = a / b := by
  simp only [clDiv, beq_iff_eq, h, ite_false]
@[grind =] theorem clMod_v (a b : Int) (m : String) (h : b ≠ 0) : clMod a b m = a % b := by
  simp only [clMod, beq_iff_eq, h, ite_false]

/-- claude-lang's printed form of a value inside a list or struct: strings quoted with the language's own
escapes, lists as `[1, 2]` (D18, D19). At the top of `print` and `{...}` a String prints as itself. -/
class ClShow (α : Type) where
  fmt : α → String
instance : ClShow Int := ⟨toString⟩
instance : ClShow Bool := ⟨toString⟩
def clQuote (s : String) : String :=
  "\"" ++ String.join (s.toList.map fun c =>
    match c with
    | '"' => "\\\"" | '\\' => "\\\\" | '\n' => "\\n" | '\t' => "\\t" | '{' => "\\{" | '}' => "\\}"
    | c => c.toString) ++ "\""
instance : ClShow String := ⟨clQuote⟩
def clFmtArray {α : Type} (f : α → String) (xs : Array α) : String := "[" ++ ", ".intercalate (xs.toList.map f) ++ "]"
instance {α : Type} [ClShow α] : ClShow (Array α) := ⟨clFmtArray ClShow.fmt⟩

/-- `Result[T, E]` (D7, D24). Not Lean's `Except`, which has no `BEq`; the names match claude-lang's. -/
inductive ClResult (α ε : Type) where
  | ok (value : α)
  | err (error : ε)
deriving BEq, ReflBEq, LawfulBEq, Inhabited
def clFmtOption {α : Type} (f : α → String) : Option α → String
  | some x => "Some(" ++ f x ++ ")"
  | none => "None"
def clFmtResult {α ε : Type} (f : α → String) (g : ε → String) : ClResult α ε → String
  | .ok x => "Ok(" ++ f x ++ ")"
  | .err e => "Err(" ++ g e ++ ")"
instance {α : Type} [ClShow α] : ClShow (Option α) := ⟨clFmtOption ClShow.fmt⟩
instance {α ε : Type} [ClShow α] [ClShow ε] : ClShow (ClResult α ε) := ⟨clFmtResult ClShow.fmt ClShow.fmt⟩

def clIndexMsg (loc : String) (i : Int) (n : Nat) : String :=
  loc ++ ": runtime error: " ++
  if i < 0 then s!"index {i} is out of range: indexes start at 0, and there's no negative indexing (the last item is at length - 1)"
  else if n == 0 then s!"index {i} is out of range: the list is empty"
  else s!"index {i} is out of range for a list of length {n} (the last index is {n - 1})"

/-- `xs[i]`, stopping the program when i is out of range. -/
@[inline] def clGet {α : Type} [Inhabited α] (xs : Array α) (i : Int) (loc : String) : α :=
  if h : 0 ≤ i ∧ i.toNat < xs.size then xs[i.toNat]'h.2 else clTrap (clIndexMsg loc i xs.size)
/-- `xs[i] = v`; in place when xs isn't shared, which is Lean's own refcounting (D19). -/
@[inline] def clSet {α : Type} (xs : Array α) (i : Int) (v : α) (loc : String) : Array α :=
  if h : 0 ≤ i ∧ i.toNat < xs.size then xs.set i.toNat v h.2 else clTrap (clIndexMsg loc i xs.size)
/-- One step of a deeper path, `xs[i]... = v` (D23): `modify` takes the item out first, so it stays unshared. -/
@[inline] def clModify {α : Type} (xs : Array α) (i : Int) (f : α → α) (loc : String) : Array α :=
  if 0 ≤ i ∧ i.toNat < xs.size then xs.modify i.toNat f else clTrap (clIndexMsg loc i xs.size)
@[inline] def clRepeat {α : Type} (x : α) (n : Int) (msg : String) : Array α :=
  if n < 0 then clTrap msg else Array.replicate n.toNat x
/-- What a proof knows about a list's length after these (D33, night 9): `xs[i] = v` and `xs[i]... = v` keep
it when i is in range (out of range they are a trap, of which nothing is known), and `repeat` makes `times`
items. `append` needs nothing: it is Lean's own `push`. -/
@[grind =] theorem clSet_size {α : Type} (xs : Array α) (i : Int) (v : α) (loc : String)
    (h0 : 0 ≤ i) (h1 : i < xs.size) : (clSet xs i v loc).size = xs.size := by
  have h : 0 ≤ i ∧ i.toNat < xs.size := ⟨h0, by omega⟩
  simp [clSet, h]
@[grind =] theorem clModify_size {α : Type} (xs : Array α) (i : Int) (f : α → α) (loc : String)
    (h0 : 0 ≤ i) (h1 : i < xs.size) : (clModify xs i f loc).size = xs.size := by
  have h : 0 ≤ i ∧ i.toNat < xs.size := ⟨h0, by omega⟩
  simp [clModify, h]
@[grind =] theorem clRepeat_size {α : Type} (x : α) (n : Int) (msg : String) (h : 0 ≤ n) :
    (clRepeat x n msg).size = n.toNat := by
  have h' : ¬ n < 0 := by omega
  simp [clRepeat, h']
/-- And about its items (night 10): after `xs[i] = v` with i in range, `xs[j]` is `v` at i and what it was
anywhere else; after `append`, the new item is at the old length and the others stay; every item of a `repeat`
is the item. No condition on j: out of range both sides are the same trap, since a trap's value doesn't depend
on its message. `xs[i].f = v` and `grid[i][j] = v` are `clModify`: the item at i is the old one changed. -/
@[grind =] theorem clGet_push {α : Type} [Inhabited α] (xs : Array α) (v : α) (j : Int) (loc : String) :
    clGet (xs.push v) j loc = if j = xs.size then v else clGet xs j loc := by
  unfold clGet clTrap
  by_cases hj : j = xs.size
  · subst hj; simp
  · rw [ite_eq_right hj]
    by_cases h : 0 ≤ j ∧ j.toNat < xs.size
    · have h' : 0 ≤ j ∧ j.toNat < (xs.push v).size := ⟨h.1, by rw [Array.size_push]; omega⟩
      rw [dite_eq_left h', dite_eq_left h]; exact Array.getElem_push_lt h.2
    · have h' : ¬ (0 ≤ j ∧ j.toNat < (xs.push v).size) := by rw [Array.size_push]; omega
      rw [dite_eq_right h', dite_eq_right h]
@[grind =] theorem clGet_clSet {α : Type} [Inhabited α] (xs : Array α) (i j : Int) (v : α) (loc loc' : String)
    (h0 : 0 ≤ i) (h1 : i < xs.size) :
    clGet (clSet xs i v loc) j loc' = if j = i then v else clGet xs j loc' := by
  have h : 0 ≤ i ∧ i.toNat < xs.size := ⟨h0, by omega⟩
  unfold clGet clTrap
  simp only [clSet, h, and_self, dite_true, Array.size_set]
  by_cases hj : j = i
  · subst hj; simp [h]
  · by_cases hr : 0 ≤ j ∧ j.toNat < xs.size
    · have : i.toNat ≠ j.toNat := by omega
      simp [hj, hr, Array.getElem_set_ne, this]
    · simp [hj, hr]
@[grind =] theorem clGet_clModify {α : Type} [Inhabited α] (xs : Array α) (i j : Int) (f : α → α)
    (loc loc' : String) (h0 : 0 ≤ i) (h1 : i < xs.size) :
    clGet (clModify xs i f loc) j loc' = if j = i then f (clGet xs i loc') else clGet xs j loc' := by
  have h : 0 ≤ i ∧ i.toNat < xs.size := ⟨h0, by omega⟩
  unfold clGet clTrap
  simp only [clModify, h, and_self, ite_true, dite_true, Array.size_modify]
  by_cases hj : j = i
  · subst hj; simp [h, Array.getElem_modify]
  · by_cases hr : 0 ≤ j ∧ j.toNat < xs.size
    · have : i.toNat ≠ j.toNat := by omega
      simp [hj, hr, Array.getElem_modify, this]
    · simp [hj, hr]
@[grind =] theorem clGet_clRepeat {α : Type} [Inhabited α] (x : α) (n j : Int) (msg loc : String)
    (h0 : 0 ≤ j) (h1 : j < n) : clGet (clRepeat x n msg) j loc = x := by
  have h' : ¬ n < 0 := by omega
  unfold clGet clRepeat
  rw [ite_eq_right h']
  have h : 0 ≤ j ∧ j.toNat < (Array.replicate n.toNat x).size := ⟨h0, by rw [Array.size_replicate]; omega⟩
  rw [dite_eq_left h]; exact Array.getElem_replicate ..

def clHex (s : String) : String :=
  if s.isEmpty then "-" else
  String.join (s.toUTF8.toList.map fun b =>
    let d := "0123456789abcdef".toList
    String.ofList [d[(b.toNat / 16)]!, d[(b.toNat % 16)]!])

/-- Examples (D8): `EXRUN i` goes straight out before the example's values are computed (they're thunks), so when
one stops the program, clc knows which. To stderr, where nothing else is written: Lean buffers its own stdout
in blocks, and a line written straight to stdout can land in the middle of one of Lean's (it once split a
`#print axioms` line, and a proved `ensures` was reported unproved). -/
def clExRun (i : Nat) : IO Unit := clRealOut "/dev/stderr" s!"EXRUN {i}"
@[noinline] def clExBool (i : Nat) (ok : Unit → Bool) : IO Unit := do
  clExRun i
  if !ok () then IO.println s!"EXFAIL {i}"
@[noinline] def clExShow {α : Type} [BEq α] (i : Nat) (tag : String) (l r : Unit → α) (fmt : α → String) : IO Unit := do
  clExRun i
  let lv := l ()
  let rv := r ()
  if !(lv == rv) then IO.println s!"{tag} {i} {clHex (fmt lv)} {clHex (fmt rv)}"


-- Proofs about loops (D33): what `grind` needs to know about a `for` over a range, and about `%`.
/-- In a `for` over a range, the item after a prefix is the start plus the prefix's length, and inside the
range. -/
theorem clRco_cur {lo hi cur : Int} {pref suff : List Int} (h : (lo...hi).toList = pref ++ cur :: suff) :
    cur = lo + pref.length ∧ cur < hi := by
  have h1 : (lo...hi).toList[pref.length]? = some cur := by simp [h]
  rw [Int.getElem?_toList_rco_eq_some_iff] at h1
  omega
theorem clRcc_cur {lo hi cur : Int} {pref suff : List Int} (h : (lo...=hi).toList = pref ++ cur :: suff) :
    cur = lo + pref.length ∧ cur ≤ hi := by
  have h1 : (lo...=hi).toList[pref.length]? = some cur := by simp [h]
  rw [Int.getElem?_toList_rcc_eq_some_iff] at h1
  omega
grind_pattern clRco_cur => (lo...hi).toList, pref ++ cur :: suff
grind_pattern clRcc_cur => (lo...=hi).toList, pref ++ cur :: suff
/-- `%` by a positive number, in the form a `decreases y` proof needs (`clMod_bound` speaks of `natAbs`). -/
theorem clMod_pos (a b : Int) (m : String) (h : 0 < b) : 0 ≤ clMod a b m ∧ clMod a b m < b := by
  have hb : b ≠ 0 := by omega
  simp only [clMod, beq_iff_eq, hb, ite_false]; exact ⟨Int.emod_nonneg a hb, Int.emod_lt_of_pos a h⟩
grind_pattern clMod_pos => clMod a b m
/-- Marks line `j` of loop `k`'s invariant in a proof's goals (`j` 0: something clc adds itself), so that a goal
left open can be told apart: the loop's start (the mark is in what's to be shown, not in what's known), a pass
(in both), or after the loop (only in what's known). It means just `p`. Irreducible, so that taking a goal
apart at its `∧`s and `→`s stops at a mark. -/
@[irreducible] def clInv (k j : Nat) (p : Prop) : Prop := p
/-- Marks, for loop `k`, "a value returned inside the loop meets the `ensures`". It means just `p`. -/
@[irreducible] def clRet (k : Nat) (p : Prop) : Prop := p
/-- Marks loop `k`'s `decreases` measure. It means just `n`. -/
def clDec (k : Nat) (n : Nat) : Nat := n


-- ===== probe (iii-f2), approach 2: a bounded quantifier =====
/-- Does `p` hold at `j, j+1, ..., j+k-1`? A loop at run time (the call is in tail position). -/
def clAllFrom (p : Int → Bool) (j : Int) : Nat → Bool
  | 0 => true
  | k + 1 => p j && clAllFrom p (j + 1) k
theorem clAllFrom_iff (p : Int → Bool) (j : Int) (k : Nat) :
    clAllFrom p j k = true ↔ ∀ i : Int, j ≤ i → i < j + k → p i = true := by
  induction k generalizing j with
  | zero => simp [clAllFrom]; intro i h1 h2; omega
  | succ k ih =>
    simp only [clAllFrom, Bool.and_eq_true, ih]
    constructor
    · intro ⟨h0, h⟩ i h1 h2
      by_cases hi : i = j
      · exact hi ▸ h0
      · exact h i (by omega) (by omega)
    · intro h
      exact ⟨h j (by omega) (by omega), fun i h1 h2 => h i (by omega) (by omega)⟩
/-- `all j in lo until hi: p j`. -/
def clAll (lo hi : Int) (p : Int → Bool) : Bool := clAllFrom p lo (hi - lo).toNat
@[grind =] theorem clAll_eq (lo hi : Int) (p : Int → Bool) :
    (clAll lo hi p = true) = ∀ j : Int, lo ≤ j → j < hi → p j = true := by
  apply propext
  unfold clAll
  rw [clAllFrom_iff]
  constructor
  · intro h j h1 h2; exact h j h1 (by omega)
  · intro h j h1 h2; exact h j h1 (by omega)


macro "cl_close " g:ident : tactic => `(tactic| (all_goals first | (mleave; (try simp only [clTrap, clInv, clRet, clDec, List.length_append, List.length_cons, List.length_nil, Int.length_toList_rcc, Int.length_toList_rco] at *) <;> grind [clMod_bound, Bool.and_eq_false_iff]) | ((try mleave); (try (apply Exists.intro; refine And.intro ?_ ?_; exact rfl)); (repeat' (first | refine And.intro ?_ ?_ | intro _)); all_goals first | ((try simp only [clTrap, clInv, clRet, clDec, List.length_append, List.length_cons, List.length_nil, Int.length_toList_rcc, Int.length_toList_rco] at *) <;> grind [clMod_bound, Bool.and_eq_false_iff]) | (trace "CLGAP"; exact $g _))))
axiom clGap (p : Prop) : p

-- 1. clamp every item to >= lo, built by append
def f_clamp_low (v_xs : (Array Int)) (v_lo : Int) : (Array Int) := Id.run do
  let mut v_out : (Array Int) := (#[] : (Array Int))
  for v_i in (0 : Int)...<(Int.ofNat v_xs.size) do
    if (decide ((clGet v_xs v_i (clAt 16 10)) < v_lo)) then
      v_out := (v_out.push v_lo)
    else
      v_out := (v_out.push (clGet v_xs v_i (clAt 19 39)))
  let cl_result : (Array Int) := v_out
  if !((((Int.ofNat cl_result.size) == (Int.ofNat v_xs.size)) && (clAll (0 : Int) (Int.ofNat cl_result.size) fun v_j => decide ((clGet cl_result v_j (clAt 12 60)) >= v_lo)))) then
    return clTrap ("broken")
  return cl_result

theorem clSpec_clamp_low_0 (v_xs : (Array Int)) (v_lo : Int) :
    (((Int.ofNat (f_clamp_low v_xs v_lo).size) == (Int.ofNat v_xs.size)) && (clAll (0 : Int) (Int.ofNat (f_clamp_low v_xs v_lo).size) fun v_j => decide ((clGet (f_clamp_low v_xs v_lo) v_j (clAt 12 60)) >= v_lo))) := by
  generalize cl_h : (f_clamp_low v_xs v_lo) = cl_r
  apply Id.of_wp_run_eq cl_h
  mvcgen
  case inv1 => exact ⇓ cl_x => ⌜clInv 1 1 (let v_i : Int := (0 : Int) + cl_x.1.prefix.length; let v_out : (Array Int) := cl_x.2; ((((Int.ofNat v_out.size) == v_i) && (clAll (0 : Int) v_i fun v_j => decide ((clGet v_out v_j (clAt 15 50)) >= v_lo)))) = true)⌝
  cl_close clGap
#print axioms clSpec_clamp_low_0

-- 2a. reverse, filled in place; the invariant counts from the back: all j in 0 until i: out[n - 1 - j] == xs[j]
def f_rev (v_xs : (Array Int)) : (Array Int) := Id.run do
  let v_n : Int := (Int.ofNat v_xs.size)
  let mut v_out : (Array Int) := (clRepeat (0 : Int) v_n ((clAt 14 13) ++ ": runtime error: `repeat` needs `times` to be 0 or more"))
  for v_i in (0 : Int)...<v_n do
    let cl_v1 := (clGet v_xs v_i (clAt 17 24))
    let cl_i1_0 : Int := ((v_n - (1 : Int)) - v_i)
    v_out := clSet v_out cl_i1_0 cl_v1 (clAt 17 8)
  let cl_result : (Array Int) := v_out
  if !((((Int.ofNat cl_result.size) == (Int.ofNat v_xs.size)) && (clAll (0 : Int) (Int.ofNat v_xs.size) fun v_j => (clGet cl_result v_j (clAt 12 60)) == (clGet v_xs (((Int.ofNat v_xs.size) - (1 : Int)) - v_j) (clAt 12 70))))) then
    return clTrap ("broken")
  return cl_result

theorem clSpec_rev_a (v_xs : (Array Int)) :
    (((Int.ofNat (f_rev v_xs).size) == (Int.ofNat v_xs.size)) && (clAll (0 : Int) (Int.ofNat v_xs.size) fun v_j => (clGet (f_rev v_xs) v_j (clAt 12 60)) == (clGet v_xs (((Int.ofNat v_xs.size) - (1 : Int)) - v_j) (clAt 12 70)))) := by
  generalize cl_h : (f_rev v_xs) = cl_r
  apply Id.of_wp_run_eq cl_h
  mvcgen
  case inv1 => exact ⇓ cl_x => ⌜clInv 1 1 (let v_n : Int := (Int.ofNat v_xs.size); let v_i : Int := (0 : Int) + cl_x.1.prefix.length; let v_out : (Array Int) := cl_x.2; ((((Int.ofNat v_out.size) == v_n) && (clAll (0 : Int) v_i fun v_j => (clGet v_out ((v_n - (1 : Int)) - v_j) (clAt 15 50)) == (clGet v_xs v_j (clAt 15 60))))) = true)⌝
  cl_close clGap
#print axioms clSpec_rev_a

-- 2b. the same loop; the invariant names the filled places: all j in n - i until n: out[j] == xs[n - 1 - j]
theorem clSpec_rev_b (v_xs : (Array Int)) :
    (((Int.ofNat (f_rev v_xs).size) == (Int.ofNat v_xs.size)) && (clAll (0 : Int) (Int.ofNat v_xs.size) fun v_j => (clGet (f_rev v_xs) v_j (clAt 12 60)) == (clGet v_xs (((Int.ofNat v_xs.size) - (1 : Int)) - v_j) (clAt 12 70)))) := by
  generalize cl_h : (f_rev v_xs) = cl_r
  apply Id.of_wp_run_eq cl_h
  mvcgen
  case inv1 => exact ⇓ cl_x => ⌜clInv 1 1 (let v_n : Int := (Int.ofNat v_xs.size); let v_i : Int := (0 : Int) + cl_x.1.prefix.length; let v_out : (Array Int) := cl_x.2; ((((Int.ofNat v_out.size) == v_n) && (clAll (v_n - v_i) v_n fun v_j => (clGet v_out v_j (clAt 15 50)) == (clGet v_xs ((v_n - (1 : Int)) - v_j) (clAt 15 60))))) = true)⌝
  cl_close clGap
#print axioms clSpec_rev_b

-- 3. a running maximum written back in place leaves the list sorted
def f_running_max (v_xs : (Array Int)) : (Array Int) := Id.run do
  let mut v_out : (Array Int) := v_xs
  for v_i in (1 : Int)...<(Int.ofNat v_xs.size) do
    if (decide ((clGet v_out (v_i - (1 : Int)) (clAt 50 11)) > (clGet v_out v_i (clAt 50 24)))) then
      let cl_v4 := (clGet v_out (v_i - (1 : Int)) (clAt 51 19))
      let cl_i4_0 : Int := v_i
      v_out := clSet v_out cl_i4_0 cl_v4 (clAt 51 10)
  let cl_result : (Array Int) := v_out
  if !((((Int.ofNat cl_result.size) == (Int.ofNat v_xs.size)) && (clAll (1 : Int) (Int.ofNat cl_result.size) fun v_j => decide ((clGet cl_result (v_j - (1 : Int)) (clAt 46 60)) <= (clGet cl_result v_j (clAt 46 70)))))) then
    return clTrap ("broken")
  return cl_result

theorem clSpec_running_max_0 (v_xs : (Array Int)) :
    (((Int.ofNat (f_running_max v_xs).size) == (Int.ofNat v_xs.size)) && (clAll (1 : Int) (Int.ofNat (f_running_max v_xs).size) fun v_j => decide ((clGet (f_running_max v_xs) (v_j - (1 : Int)) (clAt 46 60)) <= (clGet (f_running_max v_xs) v_j (clAt 46 70))))) := by
  generalize cl_h : (f_running_max v_xs) = cl_r
  apply Id.of_wp_run_eq cl_h
  mvcgen
  case inv1 => exact ⇓ cl_x => ⌜clInv 1 1 (let v_i : Int := (1 : Int) + cl_x.1.prefix.length; let v_out : (Array Int) := cl_x.2; ((((Int.ofNat v_out.size) == (Int.ofNat v_xs.size)) && (clAll (1 : Int) v_i fun v_j => decide ((clGet v_out (v_j - (1 : Int)) (clAt 49 60)) <= (clGet v_out v_j (clAt 49 70)))))) = true)⌝
  cl_close clGap
#print axioms clSpec_running_max_0

#eval f_clamp_low #[1, 5, 2] 3
#eval f_rev #[1, 2, 3]
#eval f_running_max #[3, 1, 4, 1, 5]

-- ===== controls: wrong loops that must stay open =====
-- control 1: "clamp" that copies; the pass must stay open
def f_c1 (v_xs : (Array Int)) (v_lo : Int) : (Array Int) := Id.run do
  let mut v_out : (Array Int) := (#[] : (Array Int))
  for v_i in (0 : Int)...<(Int.ofNat v_xs.size) do
    v_out := (v_out.push (clGet v_xs v_i (clAt 19 39)))
  let cl_result : (Array Int) := v_out
  if !((((Int.ofNat cl_result.size) == (Int.ofNat v_xs.size)) && (clAll (0 : Int) (Int.ofNat cl_result.size) fun v_j => decide ((clGet cl_result v_j (clAt 12 60)) >= v_lo)))) then
    return clTrap ("broken")
  return cl_result
theorem clSpec_c1 (v_xs : (Array Int)) (v_lo : Int) :
    (((Int.ofNat (f_c1 v_xs v_lo).size) == (Int.ofNat v_xs.size)) && (clAll (0 : Int) (Int.ofNat (f_c1 v_xs v_lo).size) fun v_j => decide ((clGet (f_c1 v_xs v_lo) v_j (clAt 12 60)) >= v_lo))) := by
  generalize cl_h : (f_c1 v_xs v_lo) = cl_r
  apply Id.of_wp_run_eq cl_h
  mvcgen
  case inv1 => exact ⇓ cl_x => ⌜clInv 1 1 (let v_i : Int := (0 : Int) + cl_x.1.prefix.length; let v_out : (Array Int) := cl_x.2; ((((Int.ofNat v_out.size) == v_i) && (clAll (0 : Int) v_i fun v_j => decide ((clGet v_out v_j (clAt 15 50)) >= v_lo)))) = true)⌝
  cl_close clGap
#print axioms clSpec_c1

-- control 2: reverse that writes to n - i (off by one: traps on the first pass)
def f_c2 (v_xs : (Array Int)) : (Array Int) := Id.run do
  let v_n : Int := (Int.ofNat v_xs.size)
  let mut v_out : (Array Int) := (clRepeat (0 : Int) v_n ("m"))
  for v_i in (0 : Int)...<v_n do
    let cl_v1 := (clGet v_xs v_i (clAt 17 24))
    let cl_i1_0 : Int := (v_n - v_i)
    v_out := clSet v_out cl_i1_0 cl_v1 (clAt 17 8)
  let cl_result : (Array Int) := v_out
  if !((((Int.ofNat cl_result.size) == (Int.ofNat v_xs.size)) && (clAll (0 : Int) (Int.ofNat v_xs.size) fun v_j => (clGet cl_result v_j (clAt 12 60)) == (clGet v_xs (((Int.ofNat v_xs.size) - (1 : Int)) - v_j) (clAt 12 70))))) then
    return clTrap ("broken")
  return cl_result
theorem clSpec_c2 (v_xs : (Array Int)) :
    (((Int.ofNat (f_c2 v_xs).size) == (Int.ofNat v_xs.size)) && (clAll (0 : Int) (Int.ofNat v_xs.size) fun v_j => (clGet (f_c2 v_xs) v_j (clAt 12 60)) == (clGet v_xs (((Int.ofNat v_xs.size) - (1 : Int)) - v_j) (clAt 12 70)))) := by
  generalize cl_h : (f_c2 v_xs) = cl_r
  apply Id.of_wp_run_eq cl_h
  mvcgen
  case inv1 => exact ⇓ cl_x => ⌜clInv 1 1 (let v_n : Int := (Int.ofNat v_xs.size); let v_i : Int := (0 : Int) + cl_x.1.prefix.length; let v_out : (Array Int) := cl_x.2; ((((Int.ofNat v_out.size) == v_n) && (clAll (0 : Int) v_i fun v_j => (clGet v_out ((v_n - (1 : Int)) - v_j) (clAt 15 50)) == (clGet v_xs v_j (clAt 15 60))))) = true)⌝
  cl_close clGap
#print axioms clSpec_c2

-- control 3: running "max" that writes the smaller one
def f_c3 (v_xs : (Array Int)) : (Array Int) := Id.run do
  let mut v_out : (Array Int) := v_xs
  for v_i in (1 : Int)...<(Int.ofNat v_xs.size) do
    if (decide ((clGet v_out (v_i - (1 : Int)) (clAt 50 11)) < (clGet v_out v_i (clAt 50 24)))) then
      let cl_v4 := (clGet v_out (v_i - (1 : Int)) (clAt 51 19))
      let cl_i4_0 : Int := v_i
      v_out := clSet v_out cl_i4_0 cl_v4 (clAt 51 10)
  let cl_result : (Array Int) := v_out
  if !((((Int.ofNat cl_result.size) == (Int.ofNat v_xs.size)) && (clAll (1 : Int) (Int.ofNat cl_result.size) fun v_j => decide ((clGet cl_result (v_j - (1 : Int)) (clAt 46 60)) <= (clGet cl_result v_j (clAt 46 70)))))) then
    return clTrap ("broken")
  return cl_result
theorem clSpec_c3 (v_xs : (Array Int)) :
    (((Int.ofNat (f_c3 v_xs).size) == (Int.ofNat v_xs.size)) && (clAll (1 : Int) (Int.ofNat (f_c3 v_xs).size) fun v_j => decide ((clGet (f_c3 v_xs) (v_j - (1 : Int)) (clAt 46 60)) <= (clGet (f_c3 v_xs) v_j (clAt 46 70))))) := by
  generalize cl_h : (f_c3 v_xs) = cl_r
  apply Id.of_wp_run_eq cl_h
  mvcgen
  case inv1 => exact ⇓ cl_x => ⌜clInv 1 1 (let v_i : Int := (1 : Int) + cl_x.1.prefix.length; let v_out : (Array Int) := cl_x.2; ((((Int.ofNat v_out.size) == (Int.ofNat v_xs.size)) && (clAll (1 : Int) v_i fun v_j => decide ((clGet v_out (v_j - (1 : Int)) (clAt 49 60)) <= (clGet v_out v_j (clAt 49 70)))))) = true)⌝
  cl_close clGap
#print axioms clSpec_c3

-- ===== approach 1: the helper over a prefix, and the frame fact it needs =====
def f_all_ge (cl_loc : String) (v_xs : (Array Int)) (v_n : Int) (v_lo : Int) : Bool := Id.run do
  if ((decide (v_n >= (0 : Int))) && (decide (v_n <= (Int.ofNat v_xs.size)))) then
    if (v_n == (0 : Int)) then
      return true
    return ((f_all_ge (clAt 8 10) v_xs (v_n - (1 : Int)) v_lo) && (decide ((clGet v_xs (v_n - (1 : Int)) (clAt 8 49)) >= v_lo)))
  else
    return clTrap (cl_loc ++ "requires")
termination_by v_n.toNat
decreasing_by all_goals ((try simp_wf); first | omega | grind)

-- H1: the plainest statement clc could write for itself, proved the way D30 proves a recursive ensures
theorem all_ge_push_1 (loc loc' : String) (xs : Array Int) (n lo v : Int) (h0 : 0 ≤ n) (h : n ≤ xs.size) :
    f_all_ge loc (xs.push v) n lo = f_all_ge loc' xs n lo := by
  fun_induction f_all_ge loc' xs n lo <;> grind [f_all_ge]
#print axioms all_ge_push_1
