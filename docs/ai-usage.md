# AI 使用说明

本项目使用 AI 编程工具辅助开发，此处记录 AI 使用范围与人工设计部分，便于协作与审计。

## AI 辅助范围

- 代码骨架生成：模块结构、类型定义、函数签名
- 测试代码编写：三个场景的单元测试用例
- 文档撰写：README、架构设计文档、使用示例
- 语法适配：根据 MoonBit 编译器反馈修正语法错误（如 while 替代 for、工厂函数模式）

## 人工把控范围

- 项目选题：确定有限状态模型检查器作为验证工具方向
- 架构设计：决定 BFS 探索 + 属性验证 + 反例生成的模块划分
- 算法选择：选择队列 BFS 而非递归 DFS，便于记录 parent 指针
- 属性语义：定义 safety = !reachable(bad)、liveness = reachable(target)
- 质量验证：运行 moon check / moon test 确认 0 错误、40 测试全通过
- 场景设计：互斥锁、生产者-消费者、消息协议三个验证场景

## 不使用的部分

- AI 未参与最终代码审查之外的决策
- 所有提交均由维护者确认后推送

## 验证证据

```
moon check   # Finished, 0 errors
moon test    # Total tests: 40, passed: 40, failed: 0
```
