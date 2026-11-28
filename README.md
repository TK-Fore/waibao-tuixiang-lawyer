# 外包退项维权律师（本地插件）

一个只服务一类事情的 Qoder 插件：**业务外包驻场项目退项、劳务派遣退回引发的劳动争议，代理劳动者一方**。

内容全部来自一次真实咨询过程的沉淀，已脱敏：没有真实姓名、公司名、客户名、工资数、具体日期、邮箱、案号、地址。所有示例用占位符。

## 它覆盖什么

- 接案评估与最小信息集
- 用工定性：真外包 / 假外包真派遣 / 派遣 / 混同用工
- 退项、待岗、解除三者的区分
- 违法解除判断（39/40/41/36/44 条五步审查）
- 第 38 条被迫解除的适用与风险
- 在职仲裁、一裁终局、时效
- N / 2N / N+1、待岗差额、年假、加班、二倍工资
- 社保与公积金补缴、分摊、滞纳金、个税影响、失业金
- 证据固定：邮件 `.eml`、钉钉导出、录音、哈希、备份
- 谈判：BATNA、三层报价、话术、协议条款
- 文书：催告函、仲裁申请书、证据清单、代理词；含请求条款库
- 争点与抗辩：12 争点速查、假外包评分、待岗五违法点、调岗五要素、常见抗辩回应
- 法规速查：劳动合同法、劳务派遣暂行规定、司法解释（一）（二）、浙江杭州口径与程序时限
- 金额计算器：N/2N/N+1、待岗差额、年假、加班、二倍工资、3 倍封顶，可输出 JSON
- 多人同批退项的群体案件统筹

## 目录结构

```
waibao-tuixiang-lawyer/
├── .qoder-plugin/plugin.json          # 插件清单
├── skills/waibao-tuixiang-lawyer/
│   ├── SKILL.md                       # 主流程与人格设定
│   ├── references/                    # 九份专题资料
│   ├── assets/                        # 案件卡、待补清单、催告函、协议清单、表格
│   └── scripts/
│       ├── init_case.sh               # 建卷与收资
│       └── compensation.py            # 赔偿金与差额计算器
├── scripts/install.sh                 # 安装 / 更新
├── scripts/verify.sh                  # 自检
├── scripts/audit.sh                   # 脱敏审计
├── README.md
└── CHANGELOG.md
```

## 第一次使用

对插件说“我要咨询外包退项”，它会先建卷，再只问 5 个定位问题，然后分三轮要材料。所有材料进文件夹，不进聊天。

如果想手动建卷：

```bash
PLUGIN="$(ls -d ~/.qoder/plugins/cache/local/waibao-tuixiang-lawyer/* | sort -V | tail -1)"
bash "$PLUGIN/skills/waibao-tuixiang-lawyer/scripts/init_case.sh" A01
```

默认生成在 `~/Desktop/外包退项案件/外包退项案件-A01`：

- `00-案件卡.md`：基本情况、工资、社保、管理关系、退项经过、诉求
- `99-待补清单.md`：A/B/C 三级缺项
- 19 个分类文件夹，每个带一张“放什么、怎么命名”的说明
- `08-测算与笔记/进度.md`：时间线

查看收集进度：

```bash
bash "$PLUGIN/skills/waibao-tuixiang-lawyer/scripts/init_case.sh" --status "$HOME/Desktop/外包退项案件/外包退项案件-A01"
```

## 内容来源

本插件把两项内容合成一套：一是建卷收资与人格设定（主 skill），二是原先独立安装的同类 skill 的全部参考资料与计算脚本。合并后不再需要同时启用两个近似 skill，避免给出不一致的结论。

## 安装位置

- 源目录（可编辑）：`~/Desktop/外包退项律师工作区/08-plugin/waibao-tuixiang-lawyer`
- 安装目录（Qoder 读取）：`~/.qoder/plugins/cache/local/waibao-tuixiang-lawyer/<版本>`
- 注册表：`~/.qoder/plugins/installed_plugins_v2.json`
- 开关：`~/.qoder/settings.json` 的 `enabledPlugins`

## 更新

1. 改源目录里的文件；
2. 改 `.qoder-plugin/plugin.json` 的 `version`；
3. 先跑脱敏审计，再安装：

```bash
scripts/audit.sh
~/Desktop/外包退项律师工作区/08-plugin/waibao-tuixiang-lawyer/scripts/install.sh
```

也可以指定版本：

```bash
scripts/install.sh 1.0.1
```

4. 重启 Qoder，或在插件列表里确认已加载。

## 自检

```bash
scripts/verify.sh
```

检查清单 JSON、skill frontmatter、注册项、启用开关。

## 边界

- 这是工作辅助，不是律师意见，不替代个案判断。
- 不承诺结果，不保证金额。
- 政策、费率、上下限每年变化，使用前核对当年官方数据。
- 材料只存本地，不上传公网，不发公司邮箱。

## 脱敏规则

新增内容时禁止写入：真实姓名、身份证号、手机号、邮箱、公司全称、客户方名称、项目名、具体工资、具体日期、仲裁案号、家庭住址。统一用 `当事人`、`外包公司`、`客户方`、`M 元`、`T 日` 等占位符。

`scripts/audit.sh` 分两级：上面这些可识别个人或具体案件的信息为**阻断项**，一出现即不通过；执业省市名（浙江、杭州）与法律常数（最低工资、社平工资、一裁终局上限）为**提示项**，属正当内容，但要人工确认不是当事人金额。
