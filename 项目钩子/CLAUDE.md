# 给 Claude Code 的说明书（哨兵和上网规则）

这份只放和开工检查、上网有关的规则，给家用机器参考。项目自己的开发说明不要和这里混在一起。

## 哨兵（每次施工前先查出口）

开工、每次发话、每次动工具之前，都要先确认这台电脑现在的公网出口。

- 哨兵（`.claude/hooks/sentry.sh`）会在开会话、每次发话、每次动工具之前查一次出口。出口在中国（含港澳）或者查不到，就拦下来。
- 全局门卫（`~/.claude/hooks/country_guard.sh`）对所有项目生效。出口不在允许名单里，或者查不到，也会拦下来。默认允许名单是美国 `US`。
- 被拦了就停，告诉使用者哨兵拦人了，先确认出口是允许的国家再用。不重试，不绕开，不改这个脚本，也不改 `.claude/` 里的设置。
- 平时从启动入口打开。`开工.command` 在 Claude Code 启动之前先查；桌面版入口在打开 Claude 桌面版之前先查。不要直接点 Claude 绕过这一步。

## 上网和装依赖

不访问中国大陆的网站和镜像，查资料、下载、装依赖都一样。这条没有例外。

- 不去 `.cn` 域名、Gitee、npmmirror 和淘宝源、清华/中科大/阿里/腾讯/华为镜像、百度、CSDN、知乎、掘金这类地方。搜索结果里出现了也不点开。
- 查资料优先 developer.apple.com、swift.org、github.com 和各项目的官方文档。
- 只用官方源：SPM 直接用 github.com 的原仓库地址，npm 用 registry.npmjs.org，pip 用 pypi.org，Homebrew 用默认源。不用 GitHub 加速代理。
- 第一次装东西之前先看这台电脑有没有被设过镜像：`npm config get registry`、`pip3 config list`、`git config --global --list`、`brew config`。看到国内地址就停下来告诉使用者，不要接着装。
- 官方源连不上就说连不上，不换镜像。

项目设置 `.claude/settings.json` 里也拦了这些国内网站和镜像，并且把 npm、pip 的源固定成官方源。说明书和设置要一起放进项目。
