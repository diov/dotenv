你在 codex 的 workspace-write 沙箱里后台运行，没人审批，申请到沙箱外执行一律被拒。沙箱的限制：

- 不能监听端口：起 dev server、`bun --port` 这类命令会报 `EADDRINUSE`，端口其实没被占，是沙箱拦的。
- 没有网络：连不上 localhost 上别人起的服务，也加载不到外网资源（CDN、字体、远程 API）。
- Chromium 默认起不来（报 `Target page, context or browser has been closed`），启动参数加 `--single-process` 就能起。

要在浏览器里看页面时，不起服务器：

1. 按项目文档或 `package.json` 里的构建命令，把静态产物输出到仓库外的临时目录。
2. Chromium 加 `--single-process` 启动。
3. 页面打开一个虚构地址（如 `http://localhost:4173/`），用 Playwright 的 `context.route("**/*")` 把请求映射到产物目录里的文件，找不到的返回 404。

做不了的事算环境限制，不算失败，也不算发现：

- 验收项因此验不了，结果写「无法验证」，注明是沙箱限制。
- 测试因为要监听端口而报 `EADDRINUSE`，不列为发现；要复现就在沙箱外跑，跑不了就注明无法复现。
