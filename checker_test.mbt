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

test "LTL 公式：构造与文本表示" {
  let a = LtlFormula::atomic("done")
  assert_eq(a.to_text(), "done")
  assert_eq(a.size(), 1)
  let not_a = LtlFormula::not_(a)
  assert_eq(not_a.to_text(), "!done")
  let g = LtlFormula::always(LtlFormula::atomic("safe"))
  assert_eq(g.to_text(), "G safe")
  let f = LtlFormula::eventually(LtlFormula::atomic("done"))
  assert_eq(f.to_text(), "F done")
  let and_f = LtlFormula::and_(a, LtlFormula::atomic("safe"))
  assert_eq(and_f.to_text(), "done & safe")
  assert_eq(and_f.size(), 3)
}

test "LTL 公式：原子命题提取" {
  let f = LtlFormula::until(LtlFormula::atomic("a"), LtlFormula::atomic("b"))
  let atoms = f.atoms()
  assert_eq(atoms.length(), 2)
  assert_eq(eval_atom("a", "a"), true)
  assert_eq(eval_atom("b", "a"), false)
}

test "公平性约束：构造与集合管理" {
  let fair = FairnessConstraint::weak("consume", "buffer > 0")
  assert_eq(fair.describe().contains("weak"), true)
  assert_eq(fair.describe().contains("consume"), true)
  let strong = FairnessConstraint::strong("send", "ready")
  assert_eq(strong.kind == FairnessKind::strong(), true)
  let set = FairnessSet::new()
  set.add(fair)
  set.add(strong)
  assert_eq(set.len(), 2)
  assert_eq(set.has_action("send"), true)
  assert_eq(set.for_action("consume").length(), 1)
  assert_eq(set.format_all().contains("fairness"), true)
}

test "反例最小化：路径分析与去重" {
  let path = ["a", "b", "b", "c", "b"]
  let info = analyze_path(path)
  assert_eq(info.length, 5)
  assert_eq(info.has_loop, true)
  let dedup = dedupe_adjacent(path)
  assert_eq(dedup.length(), 4)
  let simple = remove_loops(path)
  assert_eq(simple.length(), 4)
  assert_eq(path_contains(path, "c"), true)
  assert_eq(count_occurrences(path, "b"), 3)
  assert_eq(take_prefix(path, 2).length(), 2)
  assert_eq(take_suffix(path, 2).length(), 2)
}

test "路径拼接：连接处去重" {
  let a = ["a", "b", "c"]
  let b = ["c", "d", "e"]
  let joined = concat_path(a, b)
  assert_eq(joined.length(), 5)
  assert_eq(joined[3], "d")
}

test "模型构建器：链式 API" {
  let builder = ModelBuilder::start("a")
  let _ = builder.link("a", "b")
  let _ = builder.link("b", "c")
  assert_eq(builder.edge_count(), 2)
  assert_eq(builder.validate(), true)
  let system = builder.build()
  assert_eq(system.edge_count(), 2)
  assert_eq(eventually_reach(system, "c"), true)
}

test "模型构建器：快速构建链与星" {
  let chain = build_chain(["a", "b", "c"])
  assert_eq(chain.edge_count(), 2)
  assert_eq(shortest_distance(chain, "c"), 2)
  let star = build_star("hub", ["l1", "l2", "l3"])
  assert_eq(star.edge_count(), 6)
  let clone = ModelBuilder::start("x")
  let _ = clone.self_loop("x", "tick")
  assert_eq(clone.edge_count(), 1)
}

test "覆盖度分析：可达与不可达状态" {
  let s = protocol_system()
  let report = compute_coverage(s)
  assert_eq(report.is_complete(), true)
  assert_eq(report.state_ratio(), 100)
  assert_eq(report.edge_ratio(), 100)
  assert_eq(unreachable_states(s).length(), 0)
  assert_eq(is_connected(s), true)
  assert_eq(report.describe().contains("states"), true)
}

test "系统变换：反转与过滤" {
  let s = protocol_system()
  let rev = reverse(s)
  assert_eq(rev.edge_count(), 3)
  assert_eq(has_path(rev, "done", "ready"), true)
  let filtered = filter_by_label(s, "send")
  assert_eq(filtered.edge_count(), 1)
  let no_loops = without_self_loops(s)
  assert_eq(no_loops.edge_count(), 3)
  let sub = reachable_subgraph(s, "sent")
  assert_eq(sub.edge_count(), 2)
}

test "系统变换：合并与状态重标记" {
  let a = protocol_system()
  let b = mutex_system()
  let merged = union(a, b)
  assert_eq(merged.edge_count(), 7)
  let mapping : Map[String, String] = Map([])
  mapping["ready"] = "init"
  let renamed = relabel(a, mapping)
  assert_eq(renamed.start(), "init")
  assert_eq(is_empty(a), false)
  assert_eq(is_single_state(a), false)
}

test "LTL 验证：安全与活性" {
  let s = protocol_system()
  let atom = LtlFormula::atomic("done")
  let result = check_simple(s, atom)
  assert_eq(result.checked_states, 4)
  let safe = check_safety(s, "lost")
  assert_eq(safe.satisfied, true)
  let live = check_liveness(s, "done")
  assert_eq(live.satisfied, true)
  assert_eq(live.witness.length(), 4)
  let later = check_eventually(s, "done")
  assert_eq(later, true)
  let glob = check_globally(s, "lost")
  assert_eq(glob, false)
  let nxt = check_next(s, "sent")
  assert_eq(nxt, true)
}

test "LTL 批量验证" {
  let s = protocol_system()
  let atoms = ["done", "delivered", "lost"]
  let results = check_batch(s, atoms)
  assert_eq(results.length(), 3)
  assert_eq(passed_count(results), 0)
  assert_eq(results[0].satisfied, false)
}

test "轨迹分析：路径枚举与模拟" {
  let s = protocol_system()
  let config = PathConfig::default()
  let paths = enumerate_paths(s, "ready", config)
  assert_eq(paths.length() > 0, true)
  let final_state = simulate(s, ["send", "deliver", "ack"])
  assert_eq(final_state, "done")
  assert_eq(simulate_reaches(s, ["send", "deliver", "ack"], "done"), true)
  assert_eq(outgoing_labels(s, "ready").length(), 1)
  assert_eq(incoming_states(s, "done").length(), 1)
  assert_eq(is_terminal(s, "done"), true)
  assert_eq(terminal_states(s).length(), 1)
}

test "公平性验证：动作启用与执行" {
  let s = protocol_system()
  assert_eq(is_enabled(s, "send"), true)
  assert_eq(is_enabled(s, "unknown"), false)
  assert_eq(enabled_count(s, "send"), 1)
  assert_eq(executed_reaching(s, "done", "send"), true)
  assert_eq(all_actions(s).length(), 3)
  let fair = FairnessConstraint::weak("send", "done")
  let result = check_fairness(s, fair)
  assert_eq(result.satisfied, true)
  assert_eq(result.enabled, true)
  let strong = FairnessConstraint::strong("send", "done")
  let result2 = check_strong(s, strong)
  assert_eq(result2.satisfied, true)
}

test "公平性批量验证" {
  let s = protocol_system()
  let set = FairnessSet::new()
  let _ = set.add(FairnessConstraint::weak("send", "done"))
  let _ = set.add(FairnessConstraint::weak("deliver", "done"))
  let results = check_all(s, set)
  assert_eq(results.length(), 2)
  assert_eq(satisfied_count(results), 2)
}

test "高级属性：死锁与活锁检查" {
  let s = protocol_system()
  let deadlock = find_deadlocks(s)
  assert_eq(deadlock.has_deadlock, false)
  assert_eq(find_livelocks(s).length(), 0)
  assert_eq(is_bounded(s, 5), true)
  assert_eq(are_mutually_exclusive(s, "ready", "done"), true)
  assert_eq(is_well_formed(s), true)
  assert_eq(names_valid(s), true)
  assert_eq(health_report(s).contains("deadlock=false"), true)
}

test "LTL 验证引擎：简单公式验证" {
  let s = protocol_system()
  let always_ready = LtlFormula::always(LtlFormula::atomic("ready"))
  let r1 = check_simple(s, always_ready)
  assert_eq(r1.checked_states, 4)
  let not_lost = LtlFormula::not_(LtlFormula::atomic("lost"))
  let r2 = check_simple(s, not_lost)
  assert_eq(r2.checked_states, 4)
  let until_f = LtlFormula::until(LtlFormula::atomic("ready"), LtlFormula::atomic("done"))
  let r3 = check_simple(s, until_f)
  assert_eq(r3.checked_states, 4)
}

test "公平性：宽严约束描述" {
  let w = FairnessConstraint::weak("a", "b")
  let s = FairnessConstraint::strong("c", "d")
  assert_eq(w.describe().contains("weak"), true)
  assert_eq(s.describe().contains("strong"), true)
  assert_eq(FairnessKind::weak() == FairnessKind::strong(), false)
  let set = FairnessSet::new()
  let _ = set.add(w)
  assert_eq(set.has_action("a"), true)
  assert_eq(set.has_action("z"), false)
  assert_eq(set.format_all().contains("a under b"), true)
}

test "LTL 种类名称与一元构造" {
  assert_eq(LtlKind::atom().name(), "atom")
  assert_eq(LtlKind::not_().name(), "not")
  assert_eq(LtlKind::always().name(), "always")
  assert_eq(LtlKind::eventually().name(), "eventually")
  assert_eq(LtlKind::next().name(), "next")
  assert_eq(LtlKind::and_().name(), "and")
  assert_eq(LtlKind::or_().name(), "or")
  assert_eq(LtlKind::until().name(), "until")
  let x = LtlFormula::next(LtlFormula::atomic("a"))
  assert_eq(x.to_text(), "X a")
  let o = LtlFormula::or_(LtlFormula::atomic("a"), LtlFormula::atomic("b"))
  assert_eq(o.to_text(), "a | b")
  let u = LtlFormula::until(LtlFormula::atomic("a"), LtlFormula::atomic("b"))
  assert_eq(u.to_text(), "a U b")
  assert_eq(u.size(), 3)
  assert_eq(u.atoms().length(), 2)
}

test "路径工具：边界与空路径" {
  let empty : Array[String] = []
  assert_eq(remove_loops(empty).length(), 0)
  assert_eq(take_prefix(empty, 3).length(), 0)
  assert_eq(take_suffix(empty, 3).length(), 0)
  assert_eq(path_contains(empty, "a"), false)
  assert_eq(count_occurrences(empty, "a"), 0)
  assert_eq(analyze_path(empty).unique_states, 0)
}

test "轨迹分析：路径长度统计" {
  let paths = [["a"], ["a", "b"], ["a", "b", "c"]]
  let (min_len, max_len, avg) = path_length_stats(paths)
  assert_eq(min_len, 1)
  assert_eq(max_len, 3)
  assert_eq(avg, 2)
}

test "完整 LTL：NNF 与派生算子展开" {
  assert_eq(normalize(LtlFormula::eventually(LtlFormula::atomic("p"))).to_text(), "true U p")
  assert_eq(normalize(LtlFormula::always(LtlFormula::atomic("p"))).to_text(), "false R p")
  assert_eq(normalize(LtlFormula::not_(LtlFormula::eventually(LtlFormula::atomic("p")))).to_text(), "false R !p")
  assert_eq(normalize(LtlFormula::not_(LtlFormula::until(LtlFormula::atomic("a"), LtlFormula::atomic("b")))).to_text(), "!a R !b")
}

test "完整 LTL：Büchi 自动机接受集合" {
  let automaton = build_buchi(LtlFormula::eventually(LtlFormula::atomic("done")))
  assert_eq(automaton.nodes.length() > 0, true)
  assert_eq(automaton.accepting.length(), 1)
  assert_eq(automaton.edges.length() > 0, true)
}

test "完整 LTL：安全、活性与复合公式" {
  let s = protocol_system()
  let safety = check_full(s, LtlFormula::always(LtlFormula::not_(LtlFormula::atomic("lost"))))
  assert_eq(safety.status == CheckStatus::satisfied(), true)
  assert_eq(safety.satisfied, true)
  let liveness = check_full(s, LtlFormula::eventually(LtlFormula::atomic("done")))
  assert_eq(liveness.status == CheckStatus::satisfied(), true)
  let compound = LtlFormula::and_(
    LtlFormula::always(LtlFormula::not_(LtlFormula::atomic("lost"))),
    LtlFormula::eventually(LtlFormula::atomic("done")),
  )
  assert_eq(check_full(s, compound).status == CheckStatus::satisfied(), true)
}

test "完整 LTL：违反时生成 lasso 反例" {
  let s = protocol_system()
  let property = LtlFormula::always(LtlFormula::not_(LtlFormula::atomic("done")))
  let result = check_full(s, property)
  assert_eq(result.status == CheckStatus::violated(), true)
  assert_eq(result.satisfied, false)
  match result.counterexample {
    Some(witness) => {
      assert_eq(witness.cycle.length() > 0, true)
      assert_eq(describe_lasso(witness).contains("lasso counterexample"), true)
    }
    None => assert_eq(false, true)
  }
}

test "完整 LTL：状态上限返回 Unknown" {
  let s = protocol_system()
  let result = check_full_with_limit(s, LtlFormula::eventually(LtlFormula::atomic("done")), 1)
  assert_eq(result.status == CheckStatus::unknown(), true)
  assert_eq(result.satisfied, false)
}

test "完整 LTL：公平性编码与统一入口" {
  let s = protocol_system()
  assert_eq(enabled_at(s, "ready", "send"), true)
  assert_eq(enabled_at(s, "done", "send"), false)
  assert_eq(executed_into(s, "sent", "send"), true)
  let fairness = FairnessSet::new()
  let _ = fairness.add(FairnessConstraint::weak("send", "done"))
  let result = check_full_fair(s, LtlFormula::eventually(LtlFormula::atomic("done")), fairness)
  assert_eq(result.status == CheckStatus::satisfied(), true)
}

fn bad_reachable_system() -> System {
  let s = System::new("ready")
  s.edge("ready", "bad", "bad")
  s
}

fn fairness_system() -> System {
  let s = System::new("ready")
  s.edge("ready", "spin", "ready")
  s.edge("ready", "grant", "granted")
  s.edge("granted", "done", "done")
  s
}

test "回归：复合 LTL 不再退化为单原子可达性" {
  let s = protocol_system()
  let formula = LtlFormula::and_(
    LtlFormula::eventually(LtlFormula::atomic("done")),
    LtlFormula::eventually(LtlFormula::atomic("lost")),
  )
  let legacy = check_simple(s, formula)
  assert_eq(legacy.satisfied, true)
  let full = check_full(s, formula)
  assert_eq(full.status == CheckStatus::violated(), true)
}

test "回归：G !bad 在坏状态可达时不再误判" {
  let s = bad_reachable_system()
  let formula = LtlFormula::always(LtlFormula::not_(LtlFormula::atomic("bad")))
  let legacy = check_simple(s, formula)
  assert_eq(legacy.satisfied, true)
  let full = check_full(s, formula)
  assert_eq(full.status == CheckStatus::violated(), true)
}

test "公平性差异：无公平违反，加公平后成立" {
  let s = fairness_system()
  let property = LtlFormula::eventually(LtlFormula::atomic("done"))
  assert_eq(check_full(s, property).status == CheckStatus::violated(), true)
  let fairness = FairnessSet::new()
  let _ = fairness.add(FairnessConstraint::weak("grant", "granted"))
  assert_eq(check_full_fair(s, property, fairness).status == CheckStatus::satisfied(), true)
}

test "LTL 文本解析：运算符优先级与非法输入" {
  match parse_ltl("G !lost & F done") {
    Some(formula) => assert_eq(formula.to_text(), "G !lost & F done")
    None => assert_eq(false, true)
  }
  match parse_ltl("(p U q) | !r") {
    Some(formula) => assert_eq(formula.to_text(), "p U q | !r")
    None => assert_eq(false, true)
  }
  match parse_ltl("p &") {
    Some(_) => assert_eq(false, true)
    None => assert_eq(true, true)
  }
}
