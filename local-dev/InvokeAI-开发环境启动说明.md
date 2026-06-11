# InvokeAI 开发环境启动说明

本文说明当前这套本地开发环境应该怎么启动、停止、查看日志，以及为什么现在要使用独立开发 root。

当前约定如下：

- 仓库目录：`D:\Workspace\InvokeAI`
- 开发 root：`D:\Workspace\InvokeAI\.local\invokeai-dev-root`
- 访问地址：`http://127.0.0.1:9090`
- 模型目录：`C:\Users\admin\invokeai\models`
- 启动脚本：`local-dev/Start-InvokeAI-Dev.ps1`
- 停止脚本：`local-dev/Stop-InvokeAI-Dev.ps1`

## 1. 为什么要用独立开发 root

现在代码仓库和运行数据已经分开：

- 代码来自 `D:\Workspace\InvokeAI`
- 开发数据库、输出、配置、日志走 `D:\Workspace\InvokeAI\.local\invokeai-dev-root`
- 大模型继续复用 `C:\Users\admin\invokeai\models`

这样做的好处是：

- 不会再和你原先的个人使用环境混在一起
- 更适合二次开发、问题复现和发布前验证
- 不需要重新复制大模型文件

## 2. 如何启动

由于当前 Windows PowerShell 禁止直接执行本地 `.ps1`，请用下面的方式启动：

```powershell
powershell -ExecutionPolicy Bypass -File D:\Workspace\InvokeAI\local-dev\Start-InvokeAI-Dev.ps1
```

启动后默认访问：

```text
http://127.0.0.1:9090
```

## 3. 如何停止

```powershell
powershell -ExecutionPolicy Bypass -File D:\Workspace\InvokeAI\local-dev\Stop-InvokeAI-Dev.ps1
```

这个停止脚本只会停止“使用开发 root 启动”的 InvokeAI，不会去误杀别的 Python 项目。

## 4. 日志在哪里看

日志文件在仓库的 `.local` 目录下：

- 标准输出：`D:\Workspace\InvokeAI\.local\invokeai-dev-stdout.log`
- 错误/主日志：`D:\Workspace\InvokeAI\.local\invokeai-dev-stderr.log`

如果你想快速确认是否启动成功，重点看 `invokeai-dev-stderr.log` 里这两行：

- `Root directory = D:\Workspace\InvokeAI\.local\invokeai-dev-root`
- `Invoke running on http://127.0.0.1:9090`

## 5. 当前这套环境会用到哪些目录

### 开发 root 下的运行数据

- `D:\Workspace\InvokeAI\.local\invokeai-dev-root\databases`
- `D:\Workspace\InvokeAI\.local\invokeai-dev-root\outputs`
- `D:\Workspace\InvokeAI\.local\invokeai-dev-root\style_presets`
- `D:\Workspace\InvokeAI\.local\invokeai-dev-root\workflow_thumbnails`
- `D:\Workspace\InvokeAI\.local\invokeai-dev-root\invokeai.yaml`

### 仍然复用的目录

- `C:\Users\admin\invokeai\models`

这意味着：

- 你不需要重新安装模型
- 但模型本身仍是共享的
- 如果后面想把模型也完全独立，再单独调整 `models_dir` 即可

## 6. 后续开发建议

以后本地开发尽量都走这套方式：

1. 修改仓库代码
2. 用 `Start-InvokeAI-Dev.ps1` 启动
3. 在 `http://127.0.0.1:9090` 验证
4. 通过日志确认是否命中开发 root

如果以后要做发布前验收，建议继续保持：

- 代码仓库不变
- 开发 root 独立
- 个人使用环境不参与测试

这样排查问题会清楚很多。
