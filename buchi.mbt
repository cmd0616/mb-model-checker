// GPV tableau 构造广义 Büchi 自动机

/// Büchi 自动机节点：当前必须成立的公式集合。
pub struct BuchiNode {
  id : Int
  formulas : Array[LtlFormula]
}

/// Büchi 自动机边：边上的命题要求。
pub struct BuchiEdge {
  from : Int
  to : Int
  labels : Array[String]
}

/// 广义 Büchi 自动机。
pub struct BuchiAutomaton {
  nodes : Array[BuchiNode]
  edges : Array[BuchiEdge]
  start : Int
  accepting : Array[Array[Int]]
}

priv struct Expansion {
  current : Array[LtlFormula]
  next : Array[LtlFormula]
  processed : Array[String]
}

/// 把 LTL 公式转换为广义 Büchi 自动机。
pub fn build_buchi(formula : LtlFormula) -> BuchiAutomaton {
  let normalized = normalize(formula)
  let automaton : BuchiAutomaton = {
    nodes: [],
    edges: [],
    start: 0,
    accepting: [],
  }
  let node_ids : Map[String, Int] = Map([])
  let queue : Array[Int] = []
  let _ = get_or_create_node(automaton, node_ids, [normalized], queue)
  let mut head = 0
  while head < queue.length() {
    let node_id = queue[head]
    head += 1
    let formulas = copy_formulas(automaton.nodes[node_id].formulas)
    let expansions = expand_node(formulas)
    for expansion in expansions {
      let labels = edge_labels(expansion.current)
      let next_id = get_or_create_node(automaton, node_ids, expansion.next, queue)
      add_unique_edge(automaton, node_id, next_id, labels)
    }
  }
  build_acceptance_sets(automaton)
  automaton
}

fn get_or_create_node(automaton : BuchiAutomaton, node_ids : Map[String, Int], formulas : Array[LtlFormula], queue : Array[Int]) -> Int {
  let key = formula_set_key(formulas)
  match node_ids.get(key) {
    Some(id) => id
    None => {
      let id = automaton.nodes.length()
      node_ids[key] = id
      automaton.nodes.push({ id: id, formulas: copy_formulas(formulas) })
      queue.push(id)
      id
    }
  }
}

fn expand_node(formulas : Array[LtlFormula]) -> Array[Expansion] {
  let mut results : Array[Expansion] = [{ current: copy_formulas(formulas), next: [], processed: [] }]
  let mut changed = true
  while changed {
    changed = false
    let next_results : Array[Expansion] = []
    for result in results {
      match find_complex(result) {
        Some(f) => {
          let branches = expand_one(result, f)
          for branch in branches {
            if consistent(branch.current) {
              add_unique_expansion(next_results, branch)
            }
          }
          changed = true
        }
        None => add_unique_expansion(next_results, result)
      }
    }
    results = next_results
  }
  results
}

fn find_complex(expansion : Expansion) -> LtlFormula? {
  for f in expansion.current {
    let complex = f.kind == And || f.kind == Or || f.kind == Next || f.kind == Until || f.kind == Release
    if complex && !contains_string(expansion.processed, f.key()) {
      return Some(f)
    }
  }
  None
}

fn expand_one(expansion : Expansion, f : LtlFormula) -> Array[Expansion] {
  let processed = copy_strings(expansion.processed)
  processed.push(f.key())
  match f.kind {
    And => {
      let current = remove_formula(expansion.current, f.key())
      add_unique_formula(current, f.left_or_true())
      add_unique_formula(current, f.right_or_true())
      [{ current: current, next: copy_formulas(expansion.next), processed: processed }]
    }
    Or => {
      let left_current = remove_formula(expansion.current, f.key())
      add_unique_formula(left_current, f.left_or_true())
      let right_current = remove_formula(expansion.current, f.key())
      add_unique_formula(right_current, f.right_or_true())
      [
        { current: left_current, next: copy_formulas(expansion.next), processed: copy_strings(processed) },
        { current: right_current, next: copy_formulas(expansion.next), processed: processed },
      ]
    }
    Next => {
      let next = copy_formulas(expansion.next)
      add_unique_formula(next, f.left_or_true())
      [{ current: copy_formulas(expansion.current), next: next, processed: processed }]
    }
    Until => {
      let satisfied = copy_formulas(expansion.current)
      add_unique_formula(satisfied, f.right_or_true())
      let pending = copy_formulas(expansion.current)
      add_unique_formula(pending, f.left_or_true())
      let pending_next = copy_formulas(expansion.next)
      add_unique_formula(pending_next, f)
      [
        { current: satisfied, next: copy_formulas(expansion.next), processed: copy_strings(processed) },
        { current: pending, next: pending_next, processed: processed },
      ]
    }
    Release => {
      let released = copy_formulas(expansion.current)
      add_unique_formula(released, f.right_or_true())
      add_unique_formula(released, f.left_or_true())
      let pending = copy_formulas(expansion.current)
      add_unique_formula(pending, f.right_or_true())
      let pending_next = copy_formulas(expansion.next)
      add_unique_formula(pending_next, f)
      [
        { current: released, next: copy_formulas(expansion.next), processed: copy_strings(processed) },
        { current: pending, next: pending_next, processed: processed },
      ]
    }
    _ => [{ current: copy_formulas(expansion.current), next: copy_formulas(expansion.next), processed: processed }]
  }
}

fn consistent(formulas : Array[LtlFormula]) -> Bool {
  for f in formulas {
    if f.kind == False {
      return false
    }
    if f.kind == Atom {
      let negated = LtlFormula::not_(LtlFormula::atomic(f.atom)).key()
      if contains_formula_key(formulas, negated) {
        return false
      }
    }
  }
  true
}

fn edge_labels(formulas : Array[LtlFormula]) -> Array[String] {
  let labels : Array[String] = []
  let seen = StateSet::new()
  for f in formulas {
    if f.kind == Atom {
      let _ = seen.insert(f.atom)
      labels.push(f.atom)
    }
    if is_negative_atom(f) {
      let name = negative_atom_name(f)
      let label = "!" + name
      if seen.insert(label) {
        labels.push(label)
      }
    }
  }
  labels
}

fn add_unique_edge(automaton : BuchiAutomaton, from : Int, to : Int, labels : Array[String]) -> Unit {
  for edge in automaton.edges {
    if edge.from == from && edge.to == to && string_array_key(edge.labels) == string_array_key(labels) {
      return
    }
  }
  automaton.edges.push({ from: from, to: to, labels: labels })
}

fn build_acceptance_sets(automaton : BuchiAutomaton) -> Unit {
  let until_formulas = collect_until_formulas(automaton)
  for formula in until_formulas {
    let accepting : Array[Int] = []
    for node in automaton.nodes {
      if !contains_formula_key(node.formulas, formula.key()) || formula_holds(node, formula.right_or_true()) {
        accepting.push(node.id)
      }
    }
    automaton.accepting.push(accepting)
  }
}

fn collect_until_formulas(automaton : BuchiAutomaton) -> Array[LtlFormula] {
  let result : Array[LtlFormula] = []
  let seen = StateSet::new()
  for node in automaton.nodes {
    for formula in node.formulas {
      collect_until(formula, seen, result)
    }
  }
  result
}

fn collect_until(f : LtlFormula, seen : StateSet, result : Array[LtlFormula]) -> Unit {
  if f.kind == Until && seen.insert(f.key()) {
    result.push(f)
  }
  match f.left {
    Some(child) => collect_until(child, seen, result)
    None => ()
  }
  match f.right {
    Some(child) => collect_until(child, seen, result)
    None => ()
  }
}

fn formula_holds(node : BuchiNode, formula : LtlFormula) -> Bool {
  match formula.kind {
    And => formula_holds(node, formula.left_or_true()) && formula_holds(node, formula.right_or_true())
    Or => formula_holds(node, formula.left_or_true()) || formula_holds(node, formula.right_or_true())
    _ => contains_formula_key(node.formulas, formula.key())
  }
}

fn formula_set_key(formulas : Array[LtlFormula]) -> String {
  string_array_key(sorted_formula_keys(formulas))
}

fn sorted_formula_keys(formulas : Array[LtlFormula]) -> Array[String] {
  let keys : Array[String] = []
  for f in formulas {
    keys.push(f.key())
  }
  sort_strings(keys)
  keys
}

fn sort_strings(keys : Array[String]) -> Unit {
  let mut i = 1
  while i < keys.length() {
    let mut j = i
    while j > 0 && keys[j] < keys[j - 1] {
      let temp = keys[j]
      keys[j] = keys[j - 1]
      keys[j - 1] = temp
      j -= 1
    }
    i += 1
  }
}

fn string_array_key(values : Array[String]) -> String {
  let mut out = ""
  for value in values {
    out = out + value + ";"
  }
  out
}

fn contains_formula_key(formulas : Array[LtlFormula], key : String) -> Bool {
  for f in formulas {
    if f.key() == key {
      return true
    }
  }
  false
}

fn add_unique_formula(formulas : Array[LtlFormula], f : LtlFormula) -> Unit {
  if !contains_formula_key(formulas, f.key()) {
    formulas.push(f)
  }
}

fn copy_formulas(formulas : Array[LtlFormula]) -> Array[LtlFormula] {
  let result : Array[LtlFormula] = []
  for f in formulas {
    result.push(f)
  }
  result
}

fn remove_formula(formulas : Array[LtlFormula], key : String) -> Array[LtlFormula] {
  let result : Array[LtlFormula] = []
  for f in formulas {
    if f.key() != key {
      result.push(f)
    }
  }
  result
}

fn contains_string(values : Array[String], value : String) -> Bool {
  for item in values {
    if item == value {
      return true
    }
  }
  false
}

fn copy_strings(values : Array[String]) -> Array[String] {
  let result : Array[String] = []
  for value in values {
    result.push(value)
  }
  result
}

fn expansion_key(expansion : Expansion) -> String {
  formula_set_key(expansion.current) + "|" + formula_set_key(expansion.next)
}

fn add_unique_expansion(results : Array[Expansion], expansion : Expansion) -> Unit {
  let key = expansion_key(expansion)
  for result in results {
    if expansion_key(result) == key {
      return
    }
  }
  results.push(expansion)
}
