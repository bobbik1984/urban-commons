# Urban Commons · 城市公域

面向城市设计与商业运营从业者的公共空间经营模拟游戏。玩家经营同一片公共空间的一年，安排活动、维护和日常开放。既要让场地有收入，也要让不消费的人愿意来、坐下、再回来。首个场景为纽约 Bryant Park，后续场景可以是街道、广场或滨水空间。

**首次克隆**　当前源码对应 Android 测试版 0.18.3。单日市集试算可直接打开 `index.html`。完整三维场景另需[运行数据](docs/USER_GUIDE.md#准备三维运行数据)，请按[交接说明](handover.md)核对本地文件。评审媒体与生成的离线预览页仅在开发副本提供。

在仓库根目录运行以下检查。依赖本地模型或媒体的用例在相应文件缺失时会跳过。

```sh
node --test docs/place-study/*.test.js scenarios/bryant-park/graybox/*.test.js tools/*.test.cjs
```

**[公共空间行为规则](docs/ARCHITECTURE.md#公共空间行为规则)**　纽约与伦敦样段共用出行限制、午间避晒和选座判断。当地作息、日照、家具与活动单独配置。新增场地先读[场地定义](godot/city/site_catalog.gd)与[最小广场测试](godot/city/check_sites.gd)。

**0.18.3 · 公园客流**　在有评审媒体的副本中对比林下午餐（本地 `test/media/shade/colleagues.jpg`）、同机位的正午草坪（本地 `test/media/shade/middayWide.jpg`）、下午两点（本地 `test/media/shade/afternoonWide.jpg`）与露天电影（本地 `test/media/crowd/movie.jpg`）。

**0.18.3 · 林下与观景**　新增南北林下座位、独立观景与可选自动结算。[操作方法](docs/USER_GUIDE.md#经营与观景)。观景退出后恢复原经营时刻与账本。

**0.18.2 街区更新**　在本地查看绕园与图书馆实机剪辑（本地 `test/media/0.18.2/review.mp4`）及环境声样本（本地 `test/media/0.18.2/park.wav`）。新增双指旋转、街区视角和实时声景。详情见[操作指南](docs/USER_GUIDE.md#街区与旋转镜头)。另有中国银行大楼、餐车与骑行预览（本地 `test/media/0.18.2/midtown/walk.mp4`）。

**[V18 · Android 手机测试](docs/USER_GUIDE.md#android-手机测试)**　测试站专页路径为 `/urban-commons/`。0.18.3 供支持 Vulkan 的 ARM64 安卓设备试用。横屏点选访客、缩放、切换画质和隐藏界面。手机安装与长时间体验待实测。

**[V17.2 · 全园经营原型](docs/USER_GUIDE.md#全园经营原型)**　在 Godot 4.3 跟随访客，改动座椅、人员与活动，结算一天，观察回访和养护。在开发副本打开离线评审页（本地 `test/city.html`），可播放十一组实机镜头、对照绿椅从开园到午后的变化、查看同一分钟四处活动、比较 36 组试算。另有五章挑战和伦敦绿园试验段。仅供内部验证，尚未做 Windows 或 Android 真机验收。

**[V10–V11 · 自由午休](docs/USER_GUIDE.md#自由午休)**　在 Godot 中挪动空椅、观察实时选座和午后球桌。另有离线行程页（本地 `test/walk.html`），含 16 秒实机剪辑、16 个试验日的访客记录及图书馆与电影夜的文字推演。影像和生成页仅在开发副本提供。

**[v09.2 · 林下午休影像](test/index.html)**　播放 12 秒 Godot 实机片段，切换围坐、林荫道和圆桌三个机位，拖动比较版本变化，或单独对照树影开关。需要本地评审媒体，另有[单文件查看方法](docs/USER_GUIDE.md#离线影像页)。

**[v09 · Godot 北侧午休样段](docs/USER_GUIDE.md#godot-北侧午休样段)**　试验同一批访客在原位、提前挪椅和预留三种布置下的变化。需本地运行资产。v08 保留为原始 WebGL 对照。

**[v08 · 冰上近景](scenarios/bryant-park/graybox/index.html#glide)**　观察有人沿边慢滑、有人在中央练习、有人靠栏停留。也可从[喷泉广场](scenarios/bryant-park/graybox/index.html#walk)或[东露台](scenarios/bryant-park/graybox/index.html#deck)看行人选路和会让。H 显示界面。[观察方法](docs/USER_GUIDE.md#人物与寻路)

**[v07 · 同一座公园的一年](scenarios/bryant-park/graybox/index.html#autumn)**　按「推演全年」看林荫道转黄、落叶和抽芽。到[草坪搭台](scenarios/bryant-park/graybox/index.html#setupDay)、[电影夜](scenarios/bryant-park/graybox/index.html#movie)或[市集撤走后的冰场](scenarios/bryant-park/graybox/index.html#rink)拖动时间。[日历操作](docs/USER_GUIDE.md#四季日历) · [日期依据与假设](references/bryant-park/README.md#2026-至-2027-四季日历依据)

**[v06 · 北侧林荫道](scenarios/bryant-park/graybox/index.html#north)**　从 160 号绿椅看午休。可切换[圆桌](scenarios/bryant-park/graybox/index.html#cafe)、[林荫道](scenarios/bryant-park/graybox/index.html#planes)和[下一批访客](scenarios/bryant-park/graybox/index.html#reuse)。H 显示界面。家具尺寸参考园方出租款，摆位与用餐仍为试设。

**[v05 · 绿椅午餐](scenarios/bryant-park/graybox/index.html#lunch)**。从纽约 11:55 看同事带餐、搬椅和围坐。拖到 12:40 看他们离开，12:58 看下一组坐下。模型图层里可换夏季日期、查看太阳角度和对照楼影。客流与树冠是试设，日照已按地理方位计算，仍待实景复核。[原始任务 #1](https://github.com/bobbik1984/urban-commons/issues/1) · [技术复核](docs/CHANGELOG.md)

**[v06 · 三处夏日，三种坐法](docs/place-study/index.html)**　离线设计对照。试着挪动绿椅、坐上固定长椅、租用躺椅，再切换街景或隐藏地名和色彩。无需三维资产。

**[从树荫下看午后到夜晚](scenarios/bryant-park/graybox/index.html#watch)**。在浏览器中保持页面可见，约 12 分钟从 15:00 走到 21:30。入夜后行人继续活动，按 H 调出界面，P 切换正交和轻透视。

**[打开 Bryant Park 工作视角](scenarios/bryant-park/graybox/index.html)**。从草坪边的经营视角开始，按 H 隐藏面板，或切到林下、露台观察近景。左上角「周边街区」可去第六大道地铁口、第五大道图书馆和南北两侧街道，随时返回原工作位置。楼高固定，遮挡视线的前景楼体可淡化。需要本地的 `park.js` 和 `district-data.js`，详情见[操作指南](docs/USER_GUIDE.md)。夏日人物和日照可动，冬季高峰仍用于静态校核。场景尚未接入经营。

**[打开单日市集试算](index.html)**。无需账户或安装。市集规模、价格和成本均为教学假设，不能用于实际项目预测。[首个场景的空间、四季和更新史](docs/FEATURES.md) 是后续设计方向。

- [开发路线提案 · 从一幅夏日画面到经营一整年](docs/DEVELOPMENT_ROUTE.md) · [当前范围与验收](docs/CURRENT_STAGE.md) · [操作指南](docs/USER_GUIDE.md)
- [功能与边界](docs/FEATURES.md) · [结构与数据](docs/ARCHITECTURE.md)
- [Bryant Park 图片与观察笔记](references/bryant-park/README.md) · [Bob Studio 素材管理](docs/ARCHITECTURE.md#bob-studio-素材管理) · 原件由 Google Drive 长期保存，按需取用
- [开发规则](AGENTS.md) · [需求池](todo.md) · [进度](progress.yaml) · [变更](docs/CHANGELOG.md)
