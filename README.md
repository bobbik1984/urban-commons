# Urban Commons · 城市公域

面向城市设计与商业运营从业者的公共空间经营模拟游戏。玩家经营同一片公共空间的一年，安排活动、维护和日常开放。既要让场地有收入，也要让不消费的人愿意来、坐下、再回来。首个场景为纽约 Bryant Park，后续场景可以是街道、广场或滨水空间。

**[v04 开发进度与后续验证](https://github.com/bobbik1984/urban-commons/issues/1)**。夏日动态样片已在本地运行。太阳方位仍待实景校准，工作日午间上班族使用绿椅用餐的场景尚未实现。

**首次克隆**　仓库提供游戏源码、测试和开发文档。单日市集试算可以直接打开。三维场景另需[运行数据](docs/USER_GUIDE.md#准备三维运行数据)，模型及街区数据未随源码分发。没有这些数据时也可以从根目录执行 `node scenarios/bryant-park/graybox/life.test.js` 复核时间和人物动作。

**[从树荫下看午后到夜晚](scenarios/bryant-park/graybox/index.html#watch)**。在浏览器中保持页面可见，约 12 分钟从 15:00 走到 21:30。入夜后行人继续活动，按 H 调出界面，P 切换正交和轻透视。

**[打开 Bryant Park 工作视角](scenarios/bryant-park/graybox/index.html)**。从草坪边的经营视角开始，按 H 隐藏面板，或切到林下、露台观察近景。左上角「周边街区」可去第六大道地铁口、第五大道图书馆和南北两侧街道，随时返回原工作位置。楼高固定，遮挡视线的前景楼体可淡化。需要本地的 `park.js` 和 `district-data.js`，详情见[操作指南](docs/USER_GUIDE.md)。夏日人物和日照可动，冬季高峰仍用于静态校核。场景尚未接入经营。

**[打开单日市集试算](index.html)**。无需账户或安装。市集规模、价格和成本均为教学假设，不能用于实际项目预测。[首个场景的空间、四季和更新史](docs/FEATURES.md) 是后续设计方向。

- [开发路线提案 · 从一幅夏日画面到经营一整年](docs/DEVELOPMENT_ROUTE.md) · [当前范围与验收](docs/CURRENT_STAGE.md) · [操作指南](docs/USER_GUIDE.md)
- [功能与边界](docs/FEATURES.md) · [结构与数据](docs/ARCHITECTURE.md)
- [Bryant Park 图片与观察笔记](references/bryant-park/README.md) · 原图与笔记仅在本机保存
- [开发规则](AGENTS.md) · [需求池](todo.md) · [进度](progress.yaml) · [变更](docs/CHANGELOG.md)
