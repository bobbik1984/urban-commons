# Urban Commons · Bryant Park 开发交接

2027-01-02 更新 · VPS3 工作副本 · 当前任务 [UC-Q29](todo.md)

> **0.18.3 源码交接。** 本次从 V04 的 `7cb8d79` 归并 V05 至 UC-Q29 的源码、测试和文档，目标分支为 `main`。换机后先核对分支头，再按[操作指南](docs/USER_GUIDE.md#准备三维运行数据)核验两份 WebGL 数据和五份 Godot 运行资产。公开仓库不含这些文件、照片、实机媒体、安装包或签名材料。

| 位置 | 当前状态 |
| --- | --- |
| 测试站独立目录 `/urban-commons/` | **0.18.3**，版本码 1803，ARM64。公网回读和验签通过，保留 0.18.1 和 0.18.2 安装包。 |
| 本地 Godot 4.3 | 已在 0.18.2 之后增加[独立观景、逐日天气及林下客流](docs/USER_GUIDE.md#经营与观景)。新增[平日和电影夜客流](docs/USER_GUIDE.md#公园客流)。已随 0.18.3 发布。林下午餐（本地 `test/media/shade/colleagues.jpg`）已按日照分流，见 `.local/shade/`、`.local/crowd/` 和 `.local/grove/`。 |
| 浏览器预览 | `test/city.html` 是 V17.2 离线展示页。检查最新交互请打开 `godot/project.godot`，运行 `city/main.tscn`。 |

## UC-Q29 交接

新增场地请先读[公共空间行为规则](docs/ARCHITECTURE.md#公共空间行为规则)，从 `godot/city/check_sites.gd` 的最小广场开始。模拟可接入第三场地，菜单和存档仍为两地。0.18.3 的导出、签名、性能及公网回读证据见[变更记录](docs/CHANGELOG.md)与 `.local/uc1803/`。后续优先在手机上复验旧档、观景恢复、林下和电影夜。

## 最近一次街景复拍

19 张街景已核对。先增加四个街道视角，随后补了中国银行大楼、42 街餐车及 40 街骑行（本地 `test/media/0.18.2/midtown/walk.mp4`），见[操作指南](docs/USER_GUIDE.md#街区与旋转镜头)和实机预览（本地 `test/media/0.18.2/streets/walk.mp4`）。发布证据见[变更记录](docs/CHANGELOG.md)与 `.local/uc1802/readback.log`。前次性能测试证据在 `.local/street/` 的 `check.log`、`logic.log`、`ui.log`、`film.log`。下方原始性能表留作较早版本对照。继续优化时优先量测精细档全景和沿街近景，注意区分场景路人与园内访客。

## 接手时先核对副本

先读 [AGENTS.md](AGENTS.md)、[README](README.md)、[当前阶段](docs/CURRENT_STAGE.md) 与 [变更记录](docs/CHANGELOG.md)。登记开发基准为 X1C，先确认没有其他节点同时编辑。以下命令在当前项目根目录执行。

```sh
git rev-parse --show-toplevel
git status -sb
git log -1 --oneline
git diff --cached --name-only
git ls-remote origin refs/heads/main
grep 'config/version' godot/project.godot
for f in godot/city/{main,site_catalog,places,day,comfort,ambience,district,library,traffic,street_detail,box_batch}.gd \
         godot/runtime/{chair.glb,table.glb,city.json,north.json,streets.json} \
         scenarios/bryant-park/graybox/{park.js,district-data.js}; do
  test -s "$f" || printf '缺失或空文件 %s\n' "$f"
done
```

- 上述检查使用 Bash。交接时七份运行与场地数据均在本地，受 Git 忽略规则影响。换机时逐项核对 Git 源码和另行管理的运行资产，单独检查目标端的 `streets.json`。不要重置、清理工作树或用旧副本覆盖。
- 缺件先报告文件名，按 [Bob Studio 素材管理](docs/ARCHITECTURE.md#bob-studio-素材管理) 查 `MANIFEST.yaml` 和 `intake_index.json`，按需取回已有资产。不要重新生成已有模型。原始照片、签名材料、缓存和本机脚本不得随公开仓库、安装包或测试页分发。
- [待办](todo.md) 管理需求，[变更记录](docs/CHANGELOG.md) 保存验证结果。[progress.yaml](progress.yaml) 仍按 BP01 口径登记。开发版本号不代表专业验收完成。

## 四项手机反馈与下一步复核

| 用户反馈 | 0.18.2 已做 | 仍需验证 |
| --- | --- | --- |
| 无法旋转 | `godot/city/main.gd` 支持双指扭转与缩放、弯箭头、桌面右键拖动及 Q/E。暂停时可绕转，手动调整退出跟随。 | 真机连续旋转、捏合、松开一指，检查误选访客、镜头跳动与全景复位。 |
| 看不到周边环境 | `district.gd`、`park.gd`、`surface.gdshader` 恢复远景街墙，近景选择性淡出前景楼体，保留完整高度投影。数据覆盖 204 栋楼、88 个街树点、7 个公交点和 9 处地铁楼梯。 | 从「周边街区」绕园一圈，查突然消失的楼体、漏光、悬空和遮挡。逐栋核对高度、退台和街角轮廓。 |
| 图书馆与实景有差距 | `library.gd`、`stone.gdshader` 区分朝公园的西侧九扇拱窗、书库窄窗及第五大道东侧三拱门廊和前庭。 | 「图书馆西面」与「第五大道」对照[参考资料](references/bryant-park/README.md)。屋顶、石狮、雕塑和普通街墙仍为近似，尚未完成 Google 街景逐面核验。 |
| 环境声机械重复 | `ambience.gd` 将固定 8 秒循环改为实时立体声合成，风、树叶、鸟、车辆、水声和降雨随位置、昼夜和天气变化。 | 手机上戴耳机和用扬声器分别听林下、喷泉、路边、雨夜。检查转场爆音、周期感和长时间断音。 |

表内省略目录的脚本均在 `godot/city/`。本地可先看 `test/media/0.18.2/review.mp4`（16 秒），听同目录 `park.wav`（28 秒），再对照 `bp-stacks.jpg`、`bp-avenue.jpg`、`bp-district.jpg`。这些是开发预览，换机后可能缺失。

保留微缩手绘风格、人物尺度、轻透视、昼夜和季节变化、真实朝向与固定楼高。电影幕布面向图书馆。访客由身份、起终点和时间约束驱动，途中可随机停留。后续 UC-Q18 从 `day.gd`、`intent.gd`、`places.gd`、`chairs.gd`、`picnics.gd` 和 `season.gd` 复查避让、挪椅接触、冰场出入口与过度规则的行为。跨城接入从[公共空间行为规则](docs/ARCHITECTURE.md#公共空间行为规则)开始，见 `comfort.gd`、`places.gd`、`green_park.gd`。本轮复测日志在 `.local/rules/result.log`，UC-Q27 截图和人数仅作上轮对照。

## 可复现的验证

本次交接复跑两项语法检查，在带运行数据和媒体的开发副本中 51 项 Node 测试全部通过。仅导出暂存区文件时 41 项通过，10 项因没有本地模型或媒体跳过。

```sh
node --check core/compare.js
node --check scenarios/bryant-park/scenario.js
node --test docs/place-study/*.test.js scenarios/bryant-park/graybox/*.test.js tools/*.test.cjs
```

以下为上一轮 Godot 验证方法。先用 `bob-offload status` 确认可用节点，避免在 VPS3 上软件渲染。使用隔离的 Godot 4.3 测试副本和独立存档，在已备齐运行数据的 `godot/` 内执行。检查每项 PASS 和脚本错误，不能只看退出码。

```sh
mkdir -p .local
godot --headless --script city/check_sites.gd
godot --headless --script city/check_comfort.gd
godot --headless --script city/check.gd
godot --headless --script city/check_sound.gd
godot --rendering-method mobile --rendering-driver vulkan --script city/check_ui.gd
godot --rendering-method mobile --rendering-driver vulkan --script city/check_phone.gd -- --phone
godot --rendering-method mobile --rendering-driver vulkan --script city/check_district.gd -- --phone
```

上轮全园逻辑、界面、三种宽高比中英布局、90° 旋转与缩放、街区及声音检查通过。串行回归末段曾超时，全园逻辑独立复跑通过。本机证据位于根目录 `.local/v181/` 的 `qa.log`、`final-logic.log`、`sound.log`、`final-shots.log`。

| 画质 | 平均 FPS | P95 帧耗时 |
| --- | ---: | ---: |
| 均衡 | 30.01 | 45.33 ms |
| 省电 | 30.10 | 42.37 ms |
| 精细 | 29.23 | 45.60 ms |

上表取自 X1T 的 Intel UHD 620，Mobile Vulkan，1280×720，模拟手机模式，限帧 30，启用合成和 Dummy 音频驱动。每档预热 35 帧、采样 120 帧。**三档均超过 33.3 ms 的 P95 预算。** Android 帧率、发热和真实扬声器听感仍未知。

## 建议的接续顺序

1. 先复核 UC-Q28 的跨城选择和伦敦日照试设、UC-Q27 的午休分布、满座去向与 UC-Q26 的散场和手机性能，再按 UC-Q25 复验林下访客和返回经营。再复现 UC-Q24 的四个场景，固定日期、时间、机位和画质，分别测访客更新、楼体淡出、阴影和音频开销。优化后用同一条件对比 P95，保存画面与日志。逐项记录仍不准确的街景细节。
2. 按[手机测试指南](docs/USER_GUIDE.md#android-手机测试)验证覆盖安装、冷启动、读档、双语字体、手势、声音及连续运行 30 分钟。0.18.3 原生库 LOAD 段按 4 KB 对齐，另查 16 KB 页设备兼容性，ZIP 对齐不能证明原生库兼容。
3. 复核新近景的触控与遮挡，记录机型、画质、场景和掉帧情况，回填 UC-Q23、UC-Q24。发布脚本仅适用于对应版本，勿直接重跑。
