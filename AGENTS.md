# Urban Commons 开发入口

项目 ID 为 urban_commons，量级 Medium，登记开发基准为 X1C，主分支 main。VPS3 可使用独立 Git 副本继续开发。遵循工作区共享 AGENTS.md 和项目文档统一标准 §3.8.1。协作前确认开发副本、分支、工作区和远端提交，避免在两台设备上同时修改同一任务。正式引擎及分发平台尚未指定。

先读 [README](README.md) 和 [施工合同](docs/CURRENT_STAGE.md)。产品范围看 [FEATURES](docs/FEATURES.md)，场景和计算边界看 [ARCHITECTURE](docs/ARCHITECTURE.md)。操作流程看 [USER_GUIDE](docs/USER_GUIDE.md)。新增候选需求进入 [todo](todo.md)，交接记录进入 [CHANGELOG](docs/CHANGELOG.md)。仅据证据更新 [progress](progress.yaml) 中的稳定 ID 和引用。

新增行为规律或接入其他场地时，先读[公共空间行为规则](docs/ARCHITECTURE.md#公共空间行为规则)。把适用条件、例外与本地证据归入该节，并为共享判断补正反例。

涉及照片、参考资料或三维资产时，先按 [Bob Studio 素材管理](docs/ARCHITECTURE.md#bob-studio-素材管理)读取项目清单和接收台账。仅按任务取用原件，禁止将原始照片提交到公开 GitHub。

运行 node --check core/compare.js 与 node --check scenarios/bryant-park/scenario.js，然后按操作指南断网核算正负结余并重置。改动场景时复核单位、边界、公开空间守恒和假设说明。开发与验收分开记录，专业适用性须经真实使用者确认。禁止把项目资料、真实租约、个人路径或凭据写入仓库与看板。未经授权不接入外部服务、不发布游戏。
