# 哨兵参考包

给家用 Mac 上的 Claude Code 做开工前和干活中的出口检查。包里的名字统一叫「哨兵」。

这套东西分三层，可以一起用：

1. **全局门卫** `全局钩子/hooks/country_guard.sh`  
   装在 `~/.claude/`，所有项目都生效。只允许名单里的国家，默认美国 `US`。出口不在名单里，或者查不到，就拦住。
2. **项目哨兵** `项目钩子/.claude/hooks/sentry.sh`  
   放进具体项目。出口在中国（含港澳），或者查不到，就拦住。其他国家放行。开会话、每次发消息、每次动工具之前都会查。
3. **后台守护** `后台守护/exit-watch.sh`  
   装在 Mac 后台，平时没开 Claude 时静默不联网；开着 Claude 桌面版、终端版（以及可选登记的专用浏览器）期间，每 5 秒轮流查 4 个公开出口网站，单个报错先交叉核对，全部报错（断网）、出口不在允许国家名单或中途 IP 变动时，立刻自动关闭对应程序并弹通知。

另外有三个启动入口：

- `项目钩子/开工.command`：终端版。先让项目哨兵查一次，再在这个文件夹里打开 Claude Code。
- `项目钩子/开工-桌面版.command`：项目里的桌面版入口。先查项目哨兵，再打开 Claude 桌面版。
- `开工-桌面版.command`：放在用户主目录、可以拖到程序坞。先查全局门卫，再查项目哨兵，两道都过才打开桌面版。用之前把里面的 `PROJECT` 改成实际项目文件夹名。

## 它管得到、管不到

- 全局门卫和项目哨兵管得到电脑上的 Claude Code（包括桌面版里的 Code），管不到普通聊天和网页版。
- 后台守护管得到电脑上的整个 Claude 桌面版（包括普通聊天）、终端版，以及可选登记的专用浏览器（网页版），出口异常时直接关闭进程。
- 手机 App 管不到。平时用完桌面版依然建议用 Command + Q 彻底退出，只关窗口不算退出。
- 查不到出口时按不通过处理，宁可多拦一次。

## 安装

### 全局门卫

```bash
mkdir -p ~/.claude/hooks
cp 全局钩子/hooks/country_guard.sh ~/.claude/hooks/country_guard.sh
chmod +x ~/.claude/hooks/country_guard.sh
```

如果 `~/.claude/settings.json` 还不存在，直接把 `全局钩子/settings.json` 复制过去。  
如果已经有这个文件，只把里面的 `hooks` 合并进去，不要整份覆盖。

默认允许美国 `US`。要改国家，在 shell 配置里加一行，多个国家用空格分开：

```bash
export CLAUDE_ALLOWED_COUNTRIES="US"
```

### 项目哨兵

把 `项目钩子` 里的 `.claude` 放进项目根目录。项目里已经有 `.claude/settings.json` 的，合并 `hooks` 和需要的权限规则，不要直接覆盖。

```bash
chmod +x .claude/hooks/sentry.sh
chmod +x 开工.command 开工-桌面版.command
```

项目文件夹不要放在桌面、下载或文稿里。项目设置会禁止读取这几个目录，放进去会导致项目自己读不到。

## 怎么测

正常联网、出口是允许的国家时：

```bash
bash ~/.claude/hooks/country_guard.sh; echo $?
bash .claude/hooks/sentry.sh launch; echo $?
```

输出 `0` 表示放行。

要看会不会拦住，把这台电脑的网络断开再跑一次，应该看到拦截提示，并且不是 `0`。不要靠开关代理来试。测完把网络接回来。接网之前，如果 Claude 开着，先用 Command + Q 退出。

## 使用习惯

- 平时从启动入口打开，不要直接点 Claude。启动入口会在 Claude 联网之前先查出口。
- 桌面版权限档用 Manual，改文件或跑命令前会先问。
- 用完 Command + Q 退出 Claude。

## 写给 Claude Code 的两条规则

`项目钩子/CLAUDE.md` 是给 Claude Code 看的说明书，放进项目根目录后它会读到。里面写了两件事：

1. **每次施工前先查出口。** 开会话、每次发话、每次动工具之前，项目哨兵都会查一次。被拦了就停，不重试，不绕开，不改脚本。平时从启动入口打开，启动前再查一次。
2. **不访问国内网站和镜像。** 查资料、下载、装依赖都不用中国大陆的网站和镜像，包括 `.cn`、Gitee、npmmirror、淘宝源，以及清华、中科大、阿里、腾讯、华为镜像。只用官方源。官方源连不上就停，不换镜像。第一次装东西前先检查这台电脑有没有被设过国内镜像。

项目设置里的拦截名单和这份说明书是配套的，两份都要放。

## 项目设置里顺手带上的限制

`项目钩子/.claude/settings.json` 不只登记了哨兵，还带着原来那套项目护栏，方便对照：

- 默认权限模式是每次询问，并关掉绕过权限和自动模式。
- 不许读写项目文件夹外面。
- 不许读密钥、钥匙串、证书、`.env`，以及桌面、下载、文稿。
- 不许删文件、强推、直接推 `main`、用 `sudo`。
- 依赖源固定为官方 npm 和 PyPI。
- 拦住一批中国大陆网站、代码托管和镜像。

这些限制是参考用的。朋友的项目如果路径不同，按自己的项目改，不要原样照搬不存在的路径。

## 后台守护（第 3 层）

除了启动前检查和钩子拦截，包里还提供了一个 Mac 后台守护脚本 `后台守护/exit-watch.sh`，用于在使用过程中持续盯住出口：

- **平时静默**：没开 Claude 桌面版、终端版（以及你可选登记的专用浏览器）时，不发任何网络请求。
- **多网站轮流查**：运行期间每隔 5 秒在 4 个公开出口查询网站（Cloudflare、api.country.is、ifconfig.co、ipinfo.io）之间轮流查询，降低单个网站限流风险。
- **报错交叉核对**：某个网站偶发超时或报错时，会立即依次用其余网站复核；只要有任意一个查询正常且出口符合要求就继续运行。
- **自动关闭提醒**：一旦 4 个网站全报错（断网）、出口不在允许国家名单、或者使用中途出口 IP 发生变化，立刻自动关闭 Claude 桌面版和终端版（以及登记的专用浏览器），并弹出系统通知。

### 安装后台守护

```bash
mkdir -p ~/.local/bin ~/Library/LaunchAgents
cp 后台守护/exit-watch.sh ~/.local/bin/exit-watch.sh
chmod +x ~/.local/bin/exit-watch.sh
```

先测一下 4 个查询网站是否通畅：

```bash
bash ~/.local/bin/exit-watch.sh --check-once
```

把 `后台守护/com.claude-sentry.exit-watch.plist` 里的 `YOUR_USERNAME` 改成你的 Mac 用户名（如需连带监控专门挂网页版的浏览器，可在 `CLAUDE_WATCH_BROWSERS` 里填 `Firefox` 或 `Chrome`），然后复制到 `~/Library/LaunchAgents/` 并启用：

```bash
cp 后台守护/com.claude-sentry.exit-watch.plist ~/Library/LaunchAgents/
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.claude-sentry.exit-watch.plist
```
