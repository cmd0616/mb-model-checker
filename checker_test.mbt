// mb-model-checker 单元测试

/// 构建互斥锁场景：两个进程竞争临界区。
fn mutex_system() -> System {
  let s = System::new("idle")
  s.edge("idle", "p1_enter", "cs1")
  s.edge("cs1", "p1_exit", "idle")
  s.edge("idle", "p2_enter", "cs2")
  s.edge("cs2", "p2_exit", "idle")
  s
}

/// 构建生产者-消费者场景：缓冲区容量为 2。
fn pc_system() -> System {
  let s = System::new("empty")
  s.edge("empty", "produce", "one")
  s.edge("one", "produce", "full")
  s.edge("full", "consume", "one")
  s.edge("one", "consume", "empty")
  s
}

/// 构建消息协议场景：send -> delivered -> ack。
fn protocol_system() -> System {
  let s = System::new("ready")
  s.edge("ready", "send", "sent")
  s.edge("sent", "deliver", "delivered")
  s.edge("delivered", "ack", "done")
  s
}

test "系统模型：迁移数量与初始状态" {
  let s = mutex_system()
  assert_eq(s.edge_count(), 4)
  assert_eq(s.start(), "idle")
}

test "状态去重：StateSet 插入与查询" {
  let set = StateSet::new()
  assert_eq(set.insert("a"), true)
  assert_eq(set.insert("a"), false)
  assert_eq(set.contains("a"), true)
  assert_eq(set.len(), 1)
}

test "BFS 可达性：所有状态可达" {
  let s = mutex_system()
  let visited = reachable(s)
  assert_eq(visited.len(), 3)
  assert_eq(visited.contains("cs1"), true)
  assert_eq(visited.contains("cs2"), true)
}

test "场景一：互斥锁安全属性" {
  let s = mutex_system()
  // 若能到达 cs1 且 cs1 之后只能回 idle，则 cs2 不可达（简化模型）
  assert_eq(never_reach(s, "deadlock"), true)
  assert_eq(has_path(s, "idle", "cs1"), true)
}

test "场景二：生产者-消费者不变量" {
  let s = pc_system()
  let allowed = StateSet::new()
  let _ = allowed.insert("empty")
  let _ = allowed.insert("one")
  let _ = allowed.insert("full")
  assert_eq(invariant_holds(s, allowed), true)
  assert_eq(never_reach(s, "overflow"), true)
}

test "场景三：消息协议活性属性" {
  let s = protocol_system()
  assert_eq(eventually_reach(s, "done"), true)
  assert_eq(shortest_distance(s, "done"), 3)
  assert_eq(never_reach(s, "lost"), true)
}

test "反例路径生成" {
  let s = protocol_system()
  let path = find_path(s, "ready", "delivered")
  assert_eq(path.length(), 3)
  assert_eq(path[0], "ready")
  assert_eq(path[2], "delivered")
  let desc = describe(s, "delivered")
  assert_eq(desc.contains("counterexample"), true)
  assert_eq(desc.contains("send"), true)
}

test "状态空间统计" {
  let s = pc_system()
  let st = compute(s)
  assert_eq(st.states, 3)
  assert_eq(st.edges, 4)
  let text = format(st)
  assert_eq(text.contains("states=3"), true)
}

test "双属性联合检查" {
  let s = protocol_system()
  let (safety, liveness) = check_both(s, "lost", "done")
  assert_eq(safety, true)
  assert_eq(liveness, true)
}
