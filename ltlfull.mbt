// 完整 LTL 验证统一入口

/// 三态判定结果。
#derive(Eq)
pub enum CheckStatus {
  Satisfied
  Violated
  Unknown
}

/// 构造“成立”状态。
pub fn CheckStatus::satisfied() -> CheckStatus { Satisfied }

/// 构造“违反”状态。
pub fn CheckStatus::violated() -> CheckStatus { Violated }

/// 构造“未知”状态。
pub fn CheckStatus::unknown() -> CheckStatus { Unknown }

/// 完整 LTL 验证结果。
#derive(Eq)
pub struct FullLtlResult {
  status : CheckStatus
  satisfied : Bool
  counterexample : LassoWitness?
  verified_states : Int
  formula_text : String
}

/// 使用默认状态上限 10000 验证 LTL 公式。
pub fn check_full(system : System, formula : LtlFormula) -> FullLtlResult {
  check_full_with_limit(system, formula, 10000)
}

/// 验证公式在系统的所有无限路径上是否成立。
pub fn check_full_with_limit(system : System, formula : LtlFormula, limit : Int) -> FullLtlResult {
  let normalized = normalize(formula)
  let automaton = build_buchi(LtlFormula::not_(normalized))
  let build = build_product_limited(system, automaton, limit)
  if build.limit_exceeded {
    return {
      status: Unknown,
      satisfied: false,
      counterexample: None,
      verified_states: build.graph.states.length(),
      formula_text: normalized.to_text(),
    }
  }
  match find_accepting_cycle(build.graph) {
    Some(witness) => {
      {
        status: Violated,
        satisfied: false,
        counterexample: Some(witness),
        verified_states: build.graph.states.length(),
        formula_text: normalized.to_text(),
      }
    }
    None => {
      {
        status: Satisfied,
        satisfied: true,
        counterexample: None,
        verified_states: build.graph.states.length(),
        formula_text: normalized.to_text(),
      }
    }
  }
}

/// 使用默认状态上限验证带公平性约束的 LTL 公式。
pub fn check_full_fair(system : System, formula : LtlFormula, fairness : FairnessSet) -> FullLtlResult {
  check_full_fair_with_limit(system, formula, fairness, 10000)
}

/// 带公平性约束与状态上限的完整 LTL 验证。
pub fn check_full_fair_with_limit(system : System, formula : LtlFormula, fairness : FairnessSet, limit : Int) -> FullLtlResult {
  let normalized = normalize(formula)
  let automaton = build_buchi(LtlFormula::not_(normalized))
  let build = build_product_limited(system, automaton, limit)
  if build.limit_exceeded {
    return {
      status: Unknown,
      satisfied: false,
      counterexample: None,
      verified_states: build.graph.states.length(),
      formula_text: normalized.to_text(),
    }
  }
  let graph = encode_fairness(build.graph, fairness, system)
  match find_accepting_cycle(graph) {
    Some(witness) => {
      {
        status: Violated,
        satisfied: false,
        counterexample: Some(witness),
        verified_states: graph.states.length(),
        formula_text: normalized.to_text(),
      }
    }
    None => {
      {
        status: Satisfied,
        satisfied: true,
        counterexample: None,
        verified_states: graph.states.length(),
        formula_text: normalized.to_text(),
      }
    }
  }
}

/// 把 lasso 反例格式化为带迁移标签的可读文本。
pub fn describe_lasso(witness : LassoWitness) -> String {
  let mut text = "lasso counterexample: "
  let mut i = 0
  while i < witness.prefix.length() {
    if i > 0 {
      text = text + " --" + witness.prefix_labels[i - 1] + "--> "
    }
    text = text + witness.prefix[i]
    i += 1
  }
  if witness.cycle.length() > 0 {
    i = 1
    while i < witness.cycle.length() {
      if witness.loop_labels.length() > i - 1 {
        text = text + " --" + witness.loop_labels[i - 1] + "--> "
      } else {
        text = text + " --> "
      }
      text = text + witness.cycle[i]
      i += 1
    }
    if witness.loop_labels.length() > 0 {
      text = text + " --" + witness.loop_labels[witness.loop_labels.length() - 1] + "--> " + witness.cycle[0] + " ..."
    } else {
      text = text + " --> " + witness.cycle[0] + " ..."
    }
  }
  text
}
