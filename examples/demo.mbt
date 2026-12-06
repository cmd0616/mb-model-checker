// mb-model-checker 使用示例
// 注意：本文件仅作演示，不被 moon check 编译（examples 目录不属于当前包）

fn demo_mutex() -> Unit {
  let s = @mb-model-checker.System::new("idle")
  s.edge("idle", "enter1", "cs1")
  s.edge("cs1", "exit1", "idle")
  s.edge("idle", "enter2", "cs2")
  s.edge("cs2", "exit2", "idle")
  println("Safety holds: " + @mb-model-checker.never_reach(s, "deadlock").to_string())
}

fn demo_protocol() -> Unit {
  let s = @mb-model-checker.System::new("ready")
  s.edge("ready", "send", "sent")
  s.edge("sent", "deliver", "delivered")
  s.edge("delivered", "ack", "done")
  println("Liveness holds: " + @mb-model-checker.eventually_reach(s, "done").to_string())
  println("Shortest distance: " + @mb-model-checker.shortest_distance(s, "done").to_string())
  println(@mb-model-checker.describe(s, "delivered"))
}

fn demo_stats() -> Unit {
  let s = @mb-model-checker.System::new("a")
  s.edge("a", "go", "b")
  s.edge("b", "back", "a")
  let st = @mb-model-checker.stats.compute(s)
  println(@mb-model-checker.stats.format(st))
}

fn demo_full_ltl() -> Unit {
  let s = @mb-model-checker.System::new("ready")
  s.edge("ready", "send", "sent")
  s.edge("sent", "deliver", "delivered")
  s.edge("delivered", "ack", "done")
  match @mb-model-checker.parse_ltl("F done") {
    Some(property) => {
      let result = @mb-model-checker.check_full(s, property)
      println("Full LTL satisfied: " + result.satisfied.to_string())
    }
    None => println("Invalid LTL formula")
  }
}
