# itchPocket — AI 协作入口

> **强制规则：任何 AI 在回答项目问题、排查 bug、审查 PR、检查 CI 或修改代码前，必须先同步 GitHub 当前项目状态。** 不允许仅凭旧对话记忆继续工作。

## 必读在线文档（每次新对话/任务）

1. **当前项目状态（唯一滚动状态页）：** [docs/PROJECT_STATUS.md](docs/PROJECT_STATUS.md)
2. **跨对话历史与防回退审计：** [docs/PROJECT_HISTORY_AUDIT.md](docs/PROJECT_HISTORY_AUDIT.md)
3. **AI 协作与代码变更规则：** [AGENTS.md](AGENTS.md)

在线链接：
- https://github.com/Liano1125/Itch/blob/main/docs/PROJECT_STATUS.md
- https://github.com/Liano1125/Itch/blob/main/docs/PROJECT_HISTORY_AUDIT.md
- https://github.com/Liano1125/Itch/blob/main/AGENTS.md

## 开始任务前必须完成

1. 完整读取项目状态；涉及历史决策、迁移阶段、PR/分支、回归或 CI 时，同时读取历史审计。
2. 查询 GitHub 当前默认分支 HEAD、相关分支 HEAD、PR 状态和 diff、最近 CI workflow runs；不可把 main 当成所有近期工作的唯一代码来源。
3. 明确本次工作所针对的**仓库、分支、commit SHA、PR、工作树状态**。不得在未核实的情况下把某个 stacked PR 当成可独立合并的分支。
4. 对数据库相关任务，先检查当前实际生效的持久化入口、schema、migration/bootstrap、数据归属、读写路径、备份/恢复和测试；不能只看类型或文档名称推断迁移已经完成。
5. 查阅本项目对话中已有的用户决定、授权、测试结果与已知问题；若历史对话不可访问，明确说明可见范围，不得声称读过全部历史。
6. 检查相关源码和日志。状态文档只是导航和共享基线，不代替实时证据。

## 本项目不可回退约束

- 生产数据库迁移必须先证明旧数据可读取、可备份、可恢复；不得直接删除、覆盖或重置用户数据库。
- 不得把“存在 V1 VersionedSchema 类型”误报为“生产 ModelContainer 已切换到版本化迁移”。
- 不得把 V4 sidecar、预检、影子写入、隔离测试或迁移演练误报为生产 cutover 已完成。
- 不得把 account-scoped 数据错误地并入全局共享游戏目录；必须尊重用户/账号/设备的数据归属。
- 只有被确认完整的远端快照才可触发删除；partial/失败/解析不完整的响应不得清除已有历史、详情或图库数据。
- 数据库写入失败时必须保持原子性；不能只回滚部分模型而留下跨表不一致。
- 任何清缓存功能不得误删用户资料、游戏详情、收藏、状态历史、日历、Spark 元数据或账号状态。
- 不得把 Draft PR、关闭但未合并的 PR、单独分支 CI 成功或静态审查说成 main 已包含。
- 不得恢复或新增用户已要求取消的每日自动检查任务，除非用户再次明确要求。
- 不提交 OAuth token、API key、Keychain 内容、用户数据库、游戏存档、私人游戏资源或构建签名秘密。

## 每次任务结束后

- 更新 `docs/PROJECT_STATUS.md`：记录最新状态、当前 HEAD/PR/CI 证据、已完成事项、风险和下一步。
- 对重大迁移决策、事故、回滚、架构变化追加 `docs/PROJECT_HISTORY_AUDIT.md`，保留日期、来源 commit/PR 和验证等级。
- 代码变更应附测试结果；未运行的测试必须明确标记为未验证。
- README 应继续指向本入口和项目状态。
- 报告变更文件、目标分支、commit SHA 和 GitHub 链接。若没有成功写入仓库，必须如实说明。

**项目仓库：** https://github.com/Liano1125/Itch
