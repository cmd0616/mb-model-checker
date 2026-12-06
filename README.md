# mb-model-checker

**MoonBit 上的轻量有限状态模型检查器** —— 支持完整 LTL 公式验证、公平性约束、lasso 反例与三态判定，而不只是 BFS 可达性查询。

## 项目定位与实质差异

基础可达性工具能回答“某个状态能否到达”；本项目的核心能力是回答“任意 LTL 公式在所有无限路径上是否成立”，并在违反时给出可复现的环形反例。

| 能力 | 基础 BFS / 可达性库 | mb-model-checker |
|---|---:|---:|
| 状态建模与 BFS 可达性 | 支持 | 支持 |
| `never_reach` / `eventually_reach` | 支持 | 支持 |
| 最短路径与路径查询 | 支持 | 支持 |
| LTL 文本解析 | 通常不支持 | 支持 `parse_ltl` |
| NNF 规范化与 `U/R/X` | 通常不支持 | 支持 |
| 广义 Büchi 自动机 | 不支持 | 支持 |
| 系统 × 自动机乘积图 | 不支持 | 支持 |
| Tarjan SCC 接受环 | 不支持 | 支持 |
| lasso 反例（前缀 + 循环 + 标签） | 不支持 | 支持 |
| 公平性约束编码 | 不支持 | 支持 |
| 三态判定与状态上限保护 | 少有 | 支持 |

> 旧入口 `check_simple` / `check_batch` 仅作为兼容层保留。它们把复合公式近似成单原子可达性，可能误判；正式验证请使用 `check_full` / `check_full_fair`。

## 正确性说明

报名版本曾把复合 LTL 退化为“第一个原子的可达性查询”。当前版本已用标准自动机管线替换该能力，并新增针对性回归测试：

- `F done & F lost`：`done` 可达但 `lost` 不可达时，旧入口返回通过，`check_full` 返回 `Violated`
- `G !bad`：`bad` 实际可达时，旧入口可能返回通过，`check_full` 返回 `Violated`

当前实现检查的是 `¬φ` 的接受环：找到接受环则属性违反，未找到则成立，超过状态上限则返回 `Unknown`。

## 核心模块

| 模块 | 职责 |
|---|---|
| `model` | 有限状态系统：State / Transition / System |
| `hash` | 状态编码与去重容器 StateSet |
| `explore` | BFS 状态空间探索与路径查询 |
| `property` | 安全属性与活性属性的快捷入口 |
| `counterexample` | 最短反例路径与可读描述 |
| `parser` | LTL 文本公式解析 |
| `nnf` | LTL 公式 NNF 规范化与 F/G 派生算子展开 |
| `buchi` | GPV tableau 构造广义 Büchi 自动机 |
| `product` | 系统与自动机的乘积图构造 |
| `cycle` | Tarjan SCC、接受环检测与 lasso 反例 |
| `fairltl` | 公平性约束编码为接受集合 |
| `ltlfull` | 完整 LTL 统一入口、三态判定与结果解释 |
| `stats` | 状态空间统计 |

## 使用示例

### 1. 基础可达性

```moonbit
let s = System::new("idle")
s.edge("idle", "p1_enter", "cs1")
s.edge("cs1", "p1_exit", "idle")
s.edge("idle", "p2_enter", "cs2")
s.edge("cs2", "p2_exit", "idle")

assert_eq(never_reach(s, "deadlock"), true)
```

### 2. LTL 文本解析与完整验证

```moonbit
let s = System::new("ready")
s.edge("ready", "send", "sent")
s.edge("sent", "deliver", "delivered")
s.edge("delivered", "ack", "done")

match parse_ltl("G !lost & F done") {
  Some(property) => {
    let result = check_full(s, property)
    assert_eq(result.status == CheckStatus::satisfied(), true)
  }
  None => assert_eq(false, true)
}
```

违反时返回 lasso 反例，可用 `describe_lasso()` 输出带迁移标签的可复现路径：

```text
lasso counterexample: ready --send--> sent --deliver--> delivered --ack--> done ...
```

### 3. 公平性改变判定结果

```moonbit
let s = System::new("ready")
s.edge("ready", "spin", "ready")
s.edge("ready", "grant", "granted")
s.edge("granted", "done", "done")

let property = LtlFormula::eventually(LtlFormula::atomic("done"))
let fair = FairnessSet::new()
let _ = fair.add(FairnessConstraint::weak("grant", "granted"))

assert_eq(check_full(s, property).status == CheckStatus::violated(), true)
assert_eq(check_full_fair(s, property, fair).status == CheckStatus::satisfied(), true)
```

`spin` 自环会让 `grant` 持续启用却永不执行，属于不公平路径；加入公平约束后，该反例被排除。

## 验证

```powershell
moon check   # 0 errors
moon test    # 40 tests passed
```

## 技术深度

1. 完整 LTL 管线：`parse_ltl` → NNF → 广义 Büchi 自动机 → 乘积图 → Tarjan SCC → 接受环
2. 验证 `¬φ` 的接受环，统一支持 `G`、`F`、`X`、`U`、`R` 及复合公式
3. lasso 反例包含前缀、循环、迁移标签与接受集合覆盖情况
4. 公平性约束编码为额外接受集合，支持弱公平/强公平入口
5. 三态判定与默认 10000 状态上限，超限返回 `Unknown` 而不是崩溃
6. 旧可达性 API 保留，完整 LTL 入口与旧入口并存

## 未来扩展

- 符号化状态表示（BDD）
- 偏序约简降低状态空间
- 更精细的强公平 Streett/Parity 编码
- 分布式状态空间探索

## License

本项目采用 Apache License, Version 2.0。完整许可证正文见 [LICENSE](LICENSE)。

版权声明见 [NOTICE](NOTICE)。第三方代码与资源说明见 [THIRD-PARTY.md](THIRD-PARTY.md)。
