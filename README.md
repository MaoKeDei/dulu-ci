# bot-dulu-ci

> 易语言工程 CI 试验：GDI+ 出图 + IDE 自动编译

| 产品线 | 可见性 | 主语言 | 最后更新 |
|---|---|---|---|
| 机器人与易语言 `camzy-bot` | 🌐 公开 | PowerShell | 2027-01-01 |

## 正文

易语言工程的 GitHub Actions 试验仓库。**不含源码**——只放流水线和脚本，用来验证"能不能在 CI 里构建/出图"。

## 两个 workflow

| 文件 | 需要易语言 | 作用 |
|---|---|---|
| `ui-smoke.yml` | 否 | windows-latest 上用 GDI+ + 真实微软雅黑渲染界面图，产出 artifact |
| （编译） | — | 已迁到私有仓库 `dulu-source`，用 ebuild + ecl 命令行编译 |

`build-e` 默认不跑，门控条件是仓库变量 `EPL_ENV_READY=true`。环境包没准备好时它直接跳过，不会产生一堆红色。

## build-e 的前置条件

1. 本机装好易语言（正版或官方免费版），确认工程能编译通过
2. `pwsh scripts/pack-env.ps1 -InstallDir "D:\e"` 生成 `epl-env.zip`
3. `gh release create epl-env --repo <owner>/<repo> epl-env.zip`（私有仓库）
4. PAT（`repo` 权限）存为 secret `EPL_ENV_TOKEN`
5. 仓库 Settings → Variables 添加 `EPL_ENV_READY = true`

## 已验证 / 未验证

- [x] `ui-smoke`：windows-latest 上 GDI+ 渲染、真实字体检测、artifact 上传
- [ ] `build-e`：未验证。需环境包 + SendKeys 实测，失败时看 artifact 里的 `compile-failed.png`

## 模块归属（按仓库所有者确认）

| 模块 | 归属 | 能否公开分发 |
|---|---|---|
| `精易模块[v11.1.5].ec` | fork 自上游（原许可约束） | 依上游许可 |
| `鱼刺私用户TCP客户端.ec` / `鱼刺类.多线程6.ec` | fork 自上游（原许可约束） | 依上游许可 |
| `zyJson4.1.3.ec` | 仓库所有者自研/fork 维护 | 可 |
| `protobuf.ec` / `newProtobuf.ec` / `pb.ec` | 仓库所有者自研 | 可 |
| `哈希表_ASM.ec` / `安全异常处理.ec` / `miniblink.ec` | 仓库所有者自研 | 可 |
| `dulu.e` | 仓库所有者自研 | 可 |
| 易语言环境包 `epl-env.zip` | 易语言官方（商业软件） | **不可** |

> 归属以仓库所有者确认为准；文件内可检索到的邮箱/论坛域名仅作线索，不构成作者判定。

## 同线仓库

- [`bot-dulu-src`](https://github.com/MaoKeDei/bot-dulu-src) — dulu.e 源码 + 静态扫描（私有）

---

- 分类索引：[`MaoKeDei/repo-map`](https://github.com/MaoKeDei/repo-map)
- 命名约定：`<产品线>-<角色>`；第三方项目保留上游名称并打 `third-party-fork`
- 私有项目统一置于 `MaoKeDei` 组织
