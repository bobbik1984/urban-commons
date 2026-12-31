# Urban Commons 开发入口

项目 ID 为 urban_commons，量级 Medium，指定开发机 X1C，本地主分支 main。遵循工作区共享 AGENTS.md 和项目文档统一标准 §3.8.1。协作前确认开发副本、分支和工作区。正式引擎、分发平台及远端仓库均未指定。

先读 [README](README.md) 和 [施工合同](docs/CURRENT_STAGE.md)。产品范围看 [FEATURES](docs/FEATURES.md)，场景和计算边界看 [ARCHITECTURE](docs/ARCHITECTURE.md)。操作流程看 [USER_GUIDE](docs/USER_GUIDE.md)。新增候选需求进入 [todo](todo.md)，交接记录进入 [CHANGELOG](docs/CHANGELOG.md)。仅据证据更新 [progress](progress.yaml) 中的稳定 ID 和引用。

运行 node --check core/compare.js 与 node --check scenarios/bryant-park/scenario.js，然后按操作指南断网核算正负结余并重置。改动场景时复核单位、边界、公开空间守恒和假设说明。开发与验收分开记录，专业适用性须经真实使用者确认。禁止把项目资料、真实租约、个人路径或凭据写入仓库与看板。未经授权不接入外部服务、不发布游戏。
