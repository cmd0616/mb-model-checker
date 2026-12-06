// 系统自动机乘积图构造

/// 乘积状态：(系统状态, Büchi 节点)。
pub struct ProductState {
  system_state : String
  buchi_node : Int
}

/// 乘积图。
pub struct ProductGraph {
  states : Array[ProductState]
  edges : Array[(Int, Int)]
  edge_labels : Array[String]
  acceptance : Array[Array[Int]]
}

/// 带上限保护的乘积图构造结果。
pub struct ProductBuildResult {
  graph : ProductGraph
  mut limit_exceeded : Bool
}

/// 使用默认状态上限 10000 构造乘积图。
pub fn build_product(system : System, automaton : BuchiAutomaton) -> ProductGraph {
  build_product_limited(system, automaton, 10000).graph
}

/// 构造乘积图，超过状态上限时停止扩展并记录保护标志。
pub fn build_product_limited(system : System, automaton : BuchiAutomaton, limit : Int) -> ProductBuildResult {
  let graph : ProductGraph = {
    states: [],
    edges: [],
    edge_labels: [],
    acceptance: [],
  }
  let build : ProductBuildResult = { graph: graph, limit_exceeded: false }
  let state_ids : Map[String, Int] = Map([])
  let queue : Array[Int] = []
  let _ = get_or_create_state(build, queue, state_ids, system.initial, automaton.start, limit)
  let mut head = 0
  while head < queue.length() && !build.limit_exceeded {
    let current_id = queue[head]
    head += 1
    let current = graph.states[current_id]
    let outgoing = outgoing_count(system, current.system_state)
    if outgoing == 0 {
      add_product_edge(build, current_id, current_id, "")
    } else {
      for transition in system.transitions {
        if transition.from == current.system_state {
          for edge in automaton.edges {
            if edge.from == current.buchi_node && satisfies_labels(transition.to, transition.label, edge.labels) {
              let next_id = get_or_create_state(build, queue, state_ids, transition.to, edge.to, limit)
              if next_id >= 0 {
                add_product_edge(build, current_id, next_id, transition.label)
              }
            }
          }
        }
      }
    }
  }
  build_acceptance(graph, automaton)
  build
}

fn get_or_create_state(build : ProductBuildResult, queue : Array[Int], state_ids : Map[String, Int], state : String, node : Int, limit : Int) -> Int {
  let key = product_key(state, node)
  match state_ids.get(key) {
    Some(id) => id
    None =>
      if build.graph.states.length() >= limit {
        build.limit_exceeded = true
        -1
      } else {
        let id = build.graph.states.length()
        state_ids[key] = id
        build.graph.states.push({ system_state: state, buchi_node: node })
        queue.push(id)
        id
      }
  }
}

fn add_product_edge(build : ProductBuildResult, from : Int, to : Int, label : String) -> Unit {
  let graph = build.graph
  let mut i = 0
  while i < graph.edges.length() {
    let edge = graph.edges[i]
    if edge.0 == from && edge.1 == to && graph.edge_labels[i] == label {
      return
    }
    i += 1
  }
  graph.edges.push((from, to))
  graph.edge_labels.push(label)
}

fn build_acceptance(graph : ProductGraph, automaton : BuchiAutomaton) -> Unit {
  for node_set in automaton.accepting {
    let accepted : Array[Int] = []
    let mut i = 0
    while i < graph.states.length() {
      if contains_int(node_set, graph.states[i].buchi_node) {
        accepted.push(i)
      }
      i += 1
    }
    graph.acceptance.push(accepted)
  }
}

fn outgoing_count(system : System, state : String) -> Int {
  let mut count = 0
  for transition in system.transitions {
    if transition.from == state {
      count += 1
    }
  }
  count
}

fn satisfies_labels(next_state : String, action : String, labels : Array[String]) -> Bool {
  for label in labels {
    match strip_bang(label) {
      Some(atom) =>
        if atom_holds(next_state, action, atom) {
          return false
        }
      None =>
        if !atom_holds(next_state, action, label) {
          return false
        }
    }
  }
  true
}

fn atom_holds(next_state : String, action : String, atom : String) -> Bool {
  action == atom || next_state == atom || next_state.contains(atom)
}

fn strip_bang(value : String) -> String? {
  let mut out = ""
  let mut i = 0
  for ch in value {
    if i == 0 {
      if ch != '!' {
        return None
      }
    } else {
      out = out + ch.to_string()
    }
    i += 1
  }
  if i == 0 { None } else { Some(out) }
}

fn product_key(state : String, node : Int) -> String {
  state + "|" + node.to_string()
}

fn contains_int(values : Array[Int], value : Int) -> Bool {
  for item in values {
    if item == value {
      return true
    }
  }
  false
}
