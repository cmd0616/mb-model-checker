// LTL 验证引擎：在有限状态系统上验证 LTL 公式

/// 验证结果。
#derive(Eq)
pub struct LtlResult {
  satisfied : Bool
  witness : Array[String]
  checked_states : Int
}

/// 创建验证结果。
pub fn LtlResult::new(satisfied : Bool, witness : Array[String], checked_states : Int) -> LtlResult {
  { satisfied: satisfied, witness: witness, checked_states: checked_states }
}

/// 原子公式在状态上是否成立。
pub fn holds_atom(state : String, atom : String) -> Bool {
  state == atom || state.contains(atom)
}

/// 验证原子命题：所有可达状态都满足则成立。
pub fn check_atom_all(system : System, atom : String) -> Bool {
  let states = reachable(system)
  let mut all_ok = true
  let transitions = system.transitions
  for state in transitions {
    if !holds_atom(state.from, atom) {
      all_ok = false
    }
    if !holds_atom(state.to, atom) {
      all_ok = false
    }
  }
  all_ok && holds_atom(system.initial, atom)
}

/// 验证 Eventually：可达状态中是否存在满足 atom 的状态。
pub fn check_eventually(system : System, atom : String) -> Bool {
  let target = StateSet::new()
  let _ = target.insert(atom)
  let visited = reachable(system)
  let mut found = false
  for t in system.transitions {
    if visited.contains(t.from) && holds_atom(t.to, atom) {
      found = true
    }
  }
  found || holds_atom(system.initial, atom)
}

/// 验证 Next：所有直接后继都满足 atom。
pub fn check_next(system : System, atom : String) -> Bool {
  let mut all_ok = true
  for t in system.transitions {
    if t.from == system.initial && !holds_atom(t.to, atom) {
      all_ok = false
    }
  }
  all_ok
}

/// 验证 Globally（Always）：所有可达状态都满足 atom。
pub fn check_globally(system : System, atom : String) -> Bool {
  let visited = reachable(system)
  let mut all_ok = true
  for t in system.transitions {
    if visited.contains(t.from) && !holds_atom(t.to, atom) {
      all_ok = false
    }
  }
  all_ok && holds_atom(system.initial, atom)
}

/// 兼容层入口：仅支持单原子公式的近似检查。
/// 已弃用：复合公式会退化为首个原子的可达性查询，可能把不成立的属性判为通过。
/// 新代码请使用 `check_full` 或 `check_full_fair`。
pub fn check_simple(system : System, formula : LtlFormula) -> LtlResult {
  let checked = reachable(system).len()
  let mut satisfied = false
  match formula.kind {
    Atom => satisfied = check_atom_all(system, formula.atom)
    Eventually => satisfied = check_eventually(system, formula.atom)
    Next => satisfied = check_next(system, formula.atom)
    Always => satisfied = check_globally(system, formula.atom)
    Not => satisfied = !check_atom_all(system, formula.atom)
    _ => {
      let atoms = formula.atoms()
      if atoms.length() > 0 {
        satisfied = check_eventually(system, atoms[0])
      }
    }
  }
  let witness = if satisfied {
    find_path(system, system.initial, formula.atom)
  } else {
    []
  }
  LtlResult::new(satisfied, witness, checked)
}

/// 验证安全属性：form 的 Always Not 形式。
pub fn check_safety(system : System, bad_atom : String) -> LtlResult {
  let checked = reachable(system).len()
  let satisfied = never_reach(system, bad_atom)
  let witness = if satisfied { [] } else { find_path(system, system.initial, bad_atom) }
  LtlResult::new(satisfied, witness, checked)
}

/// 验证活性属性：form 的 Eventually 形式。
pub fn check_liveness(system : System, target_atom : String) -> LtlResult {
  let checked = reachable(system).len()
  let satisfied = eventually_reach(system, target_atom)
  let witness = if satisfied { find_path(system, system.initial, target_atom) } else { [] }
  LtlResult::new(satisfied, witness, checked)
}

/// 兼容层批量入口：基于已弃用的 `check_simple`，仅用于旧代码兼容。
pub fn check_batch(system : System, atoms : Array[String]) -> Array[LtlResult] {
  let results : Array[LtlResult] = []
  for atom in atoms {
    let formula = LtlFormula::atomic(atom)
    results.push(check_simple(system, formula))
  }
  results
}

/// 批量验证的通过数。
pub fn passed_count(results : Array[LtlResult]) -> Int {
  let mut count = 0
  for r in results {
    if r.satisfied {
      count += 1
    }
  }
  count
}
