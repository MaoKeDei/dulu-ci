# dulu-ci

易语言工程的 GitHub Actions 试验仓库。**不含源码**——只放流水线和脚本，用来验证"能不能在 CI 里构建/出图"。

## 两个 workflow

| 文件 | 需要易语言 | 作用 |
|---|---|---|
| `ui-smoke.yml` | 否 | windows-latest 上用 GDI+ + 真实微软雅黑渲染界面图，产出 artifact |
| `build-e.yml` | 是 | 拉私有环境包 → 驱动 IDE 编译 → 上传 exe |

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
