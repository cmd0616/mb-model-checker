// 乘积图 SCC 与接受环检测

/// LTL 反例：前缀 + 循环，覆盖所有接受集合。
#derive(Eq)
pub struct LassoWitness {
  prefix : Array[String]
  cycle : Array[String]
  prefix_labels : Array[String]
  loop_labels : Array[String]
  accepted_sets : Array[Bool]
}

priv struct TarjanState {
  index : Array[Int]
  low : Array[Int]
  on_stack : Array[Bool]
  stack : Array[Int]
  mut stack_len : Int
  scc_id : Array[Int]
  mut counter : Int
  mut comp_count : Int
}

/// 在乘积图中查找覆盖全部接受集合的接受环。
pub fn find_accepting_cycle(graph : ProductGraph) -> LassoWitness? {
  let components = find_scc(graph)
  let total = graph.states.length()
  let scc_of = make_int_array(total, -1)
  let mut comp_index = 0
  while comp_index < components.length() {
    let component = components[comp_index]
    for node in component {
      scc_of[node] = comp_index
    }
    comp_index += 1
  }
  for component in components {
    if is_nontrivial(graph, component) {
      for start in component {
        let on_path = make_bool_array(total, false)
        on_path[start] = true
        let path : Array[Int] = [start]
        let coverage = coverage_at(graph, start)
        let cycle = dfs_cycle(graph, scc_of[start], scc_of, start, path, on_path, coverage)
        match cycle {
          Some(cycle_path) => return Some(build_lasso(graph, cycle_path))
          None => ()
        }
      }
    }
  }
  None
}

fn find_scc(graph : ProductGraph) -> Array[Array[Int]] {
  let total = graph.states.length()
  let state : TarjanState = {
    index: make_int_array(total, -1),
    low: make_int_array(total, -1),
    on_stack: make_bool_array(total, false),
    stack: make_int_array(total, 0),
    stack_len: 0,
    scc_id: make_int_array(total, -1),
    counter: 0,
    comp_count: 0,
  }
  let mut v = 0
  while v < total {
    if state.index[v] == -1 {
      tarjan_visit(graph, state, v)
    }
    v += 1
  }
  let components : Array[Array[Int]] = []
  let mut i = 0
  while i < state.comp_count {
    components.push([])
    i += 1
  }
  let mut i = 0
  while i < total {
    components[state.scc_id[i]].push(i)
    i += 1
  }
  components
}

fn tarjan_visit(graph : ProductGraph, state : TarjanState, v : Int) -> Unit {
  state.index[v] = state.counter
  state.low[v] = state.counter
  state.counter += 1
  state.stack[state.stack_len] = v
  state.stack_len += 1
  state.on_stack[v] = true
  for edge in graph.edges {
    if edge.0 == v {
      let w = edge.1
      if state.index[w] == -1 {
        tarjan_visit(graph, state, w)
        if state.low[w] < state.low[v] {
          state.low[v] = state.low[w]
        }
      } else if state.on_stack[w] && state.index[w] < state.low[v] {
        state.low[v] = state.index[w]
      }
    }
  }
  if state.low[v] == state.index[v] {
    let mut done = false
    while !done {
      let w = state.stack[state.stack_len - 1]
      state.stack_len -= 1
      state.on_stack[w] = false
      state.scc_id[w] = state.comp_count
      if w == v {
        done = true
      }
    }
    state.comp_count += 1
  }
}

fn dfs_cycle(graph : ProductGraph, comp : Int, scc_of : Array[Int], start : Int, path : Array[Int], on_path : Array[Bool], coverage : Array[Bool]) -> Array[Int]? {
  let current = path[path.length() - 1]
  for edge in graph.edges {
    if edge.0 == current {
      let next = edge.1
      if scc_of[next] == comp {
        if next == start {
          if all_covered(coverage) {
            return Some(copy_int_array(path))
          }
        } else if !on_path[next] {
          let next_path = copy_int_array(path)
          next_path.push(next)
          let next_on_path = copy_bool_array(on_path)
          next_on_path[next] = true
          let next_coverage = merge_coverage(coverage, coverage_at(graph, next))
          match dfs_cycle(graph, comp, scc_of, start, next_path, next_on_path, next_coverage) {
            Some(result) => return Some(result)
            None => ()
          }
        }
      }
    }
  }
  None
}

fn build_lasso(graph : ProductGraph, cycle : Array[Int]) -> LassoWitness {
  let prefix_path = find_product_path(graph, 0, cycle[0])
  let prefix_nodes = match prefix_path {
    Some(path) => path
    None => []
  }
  let prefix_states = map_states(graph, prefix_nodes)
  let prefix_labels = map_labels(graph, prefix_nodes)
  let loop_states = map_states(graph, cycle)
  let loop_labels = map_loop_labels(graph, cycle)
  {
    prefix: prefix_states,
    cycle: loop_states,
    prefix_labels: prefix_labels,
    loop_labels: loop_labels,
    accepted_sets: coverage_for_path(graph, cycle),
  }
}

fn find_product_path(graph : ProductGraph, start : Int, target : Int) -> Array[Int]? {
  let total = graph.states.length()
  let parent : Map[Int, Int] = Map([])
  let visited = make_bool_array(total, false)
  let queue : Array[Int] = [start]
  visited[start] = true
  let mut head = 0
  let mut found = false
  while head < queue.length() && !found {
    let current = queue[head]
    head += 1
    if current == target {
      found = true
    } else {
      for edge in graph.edges {
        if edge.0 == current && !visited[edge.1] {
          parent[edge.1] = current
          visited[edge.1] = true
          queue.push(edge.1)
        }
      }
    }
  }
  if !found {
    return None
  }
  let reversed : Array[Int] = [target]
  let mut cursor = target
  while cursor != start {
    let previous = parent.get(cursor).unwrap_or(start)
    reversed.push(previous)
    cursor = previous
  }
  let result : Array[Int] = []
  let mut i = reversed.length() - 1
  while i >= 0 {
    result.push(reversed[i])
    i -= 1
  }
  Some(result)
}

fn is_nontrivial(graph : ProductGraph, component : Array[Int]) -> Bool {
  if component.length() > 1 {
    return true
  }
  if component.length() == 1 {
    let node = component[0]
    for edge in graph.edges {
      if edge.0 == node && edge.1 == node {
        return true
      }
    }
  }
  false
}

fn coverage_at(graph : ProductGraph, node : Int) -> Array[Bool] {
  let coverage = make_bool_array(graph.acceptance.length(), false)
  let mut i = 0
  while i < coverage.length() {
    coverage[i] = contains_int(graph.acceptance[i], node)
    i += 1
  }
  coverage
}

fn coverage_for_path(graph : ProductGraph, path : Array[Int]) -> Array[Bool] {
  let coverage = make_bool_array(graph.acceptance.length(), false)
  for node in path {
    let node_coverage = coverage_at(graph, node)
    let mut i = 0
    while i < coverage.length() {
      coverage[i] = coverage[i] || node_coverage[i]
      i += 1
    }
  }
  coverage
}

fn merge_coverage(a : Array[Bool], b : Array[Bool]) -> Array[Bool] {
  let result = copy_bool_array(a)
  let mut i = 0
  while i < result.length() {
    result[i] = result[i] || b[i]
    i += 1
  }
  result
}

fn all_covered(coverage : Array[Bool]) -> Bool {
  for covered in coverage {
    if !covered {
      return false
    }
  }
  true
}

fn map_states(graph : ProductGraph, nodes : Array[Int]) -> Array[String] {
  let result : Array[String] = []
  for node in nodes {
    result.push(graph.states[node].system_state)
  }
  result
}

fn map_labels(graph : ProductGraph, nodes : Array[Int]) -> Array[String] {
  let result : Array[String] = []
  let mut i = 1
  while i < nodes.length() {
    result.push(find_product_label(graph, nodes[i - 1], nodes[i]))
    i += 1
  }
  result
}

fn map_loop_labels(graph : ProductGraph, nodes : Array[Int]) -> Array[String] {
  let result : Array[String] = []
  if nodes.length() == 0 {
    return result
  }
  let mut i = 1
  while i < nodes.length() {
    result.push(find_product_label(graph, nodes[i - 1], nodes[i]))
    i += 1
  }
  result.push(find_product_label(graph, nodes[nodes.length() - 1], nodes[0]))
  result
}

fn find_product_label(graph : ProductGraph, from : Int, to : Int) -> String {
  let mut i = 0
  while i < graph.edges.length() {
    let edge = graph.edges[i]
    if edge.0 == from && edge.1 == to {
      return graph.edge_labels[i]
    }
    i += 1
  }
  "?"
}

fn make_int_array(size : Int, value : Int) -> Array[Int] {
  let result : Array[Int] = []
  let mut i = 0
  while i < size {
    result.push(value)
    i += 1
  }
  result
}

fn make_bool_array(size : Int, value : Bool) -> Array[Bool] {
  let result : Array[Bool] = []
  let mut i = 0
  while i < size {
    result.push(value)
    i += 1
  }
  result
}

fn copy_int_array(values : Array[Int]) -> Array[Int] {
  let result : Array[Int] = []
  for value in values {
    result.push(value)
  }
  result
}

fn copy_bool_array(values : Array[Bool]) -> Array[Bool] {
  let result : Array[Bool] = []
  for value in values {
    result.push(value)
  }
  result
}

