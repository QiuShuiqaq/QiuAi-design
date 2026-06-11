# InvokeAI 项目快速熟悉指南

本文基于当前本地源码环境整理，目标不是替代官方文档，而是帮助你尽快建立对项目的整体认知，知道：

- 这个项目是怎么跑起来的
- 配置从哪里来、优先级如何
- 代码应该从哪里开始看
- 日常使用和二次开发分别怎么做

当前本地环境信息：

- 源码目录：`D:\Workspace\InvokeAI`
- 运行数据目录：`D:\AIData\invokeai-dev`
- 当前开发访问地址：`http://127.0.0.1:9091`
- 一键启动脚本：`local-dev/Start-InvokeAI-Dev.ps1`
- 一键停止脚本：`local-dev/Stop-InvokeAI-Dev.ps1`

## 1. 项目一句话理解

InvokeAI 是一个“本地 AI 图像生成工作台”。

从工程实现上看，它不是单纯的 Web UI，也不是单纯的模型推理脚本，而是一套完整平台：

- 前端：React + Vite 的图形化工作台
- API 层：FastAPI + Socket.IO
- 执行层：基于“节点 / 图 / 会话 / 队列”的执行框架
- 核心能力层：模型管理、下载、图像存储、工作流执行、外部模型提供方接入

如果用一句更工程化的话来描述：

> InvokeAI 是一个以“图工作流执行引擎”为核心，以 Web UI 为入口的本地多模型图像生成平台。

## 2. 先看哪些目录

建议先按这个顺序理解：

### 仓库根目录

- `invokeai/`
  - 核心源码，最重要
- `docs/`
  - 官方开发文档源码
- `scripts/`
  - 启动、生成 OpenAPI、辅助开发脚本
- `tests/`
  - Python 测试
- `docker/`
  - Docker 运行/构建方案
- `local-dev/`
  - 本地额外整理的开发脚本和说明

### `invokeai/` 内部的职责划分

- `invokeai/app/`
  - 应用层
  - 包括 API、配置、服务装配、会话执行、节点执行框架
- `invokeai/backend/`
  - AI 核心能力
  - 包括模型加载、扩散推理、图像处理等
- `invokeai/frontend/`
  - 前端相关
  - 其中 `web/` 是 React Web UI
  - `cli/` 是命令行入口相关
- `invokeai/configs/`
  - 内置模型配置与兼容配置
- `invokeai/invocation_api/`
  - 节点开发时常用的公共导出接口

## 3. 项目怎么启动起来

### 3.1 启动入口

本地开发实际走的是：

- `scripts/invokeai-web.py`
  - 调 `invokeai.app.run_app.run_app()`
- `invokeai/app/run_app.py`
  - 解析 CLI 参数
  - 读取配置
  - 配置 CUDA allocator
  - 导入并启动 FastAPI / Uvicorn
- `invokeai/app/api_app.py`
  - 创建 FastAPI app
  - 注册中间件
  - 注册 API routers
  - 初始化 Socket.IO
  - 挂载前端静态资源 `invokeai/frontend/web/dist`

### 3.2 服务装配

真正把系统拼起来的是：

- `invokeai/app/api/dependencies.py`

这里会初始化：

- SQLite 数据库
- JWT 与用户相关服务
- 图片文件存储
- 模型记录与模型管理器
- 下载队列
- 会话队列
- 工作流记录
- 样式预设
- 外部模型提供方
- 事件系统

最后把这些服务组装成一个：

- `Invoker`

这个对象可以理解为“应用层总调度器”。

## 4. 核心运行模型：UI -> Graph -> Session -> Queue -> Invocation

这是整个项目最值得先理解的一条主线。

### 4.1 前端不是直接“调模型”

无论是：

- 文生图
- 图生图
- Canvas
- Workflow Editor

前端最终都不会直接“调用某个模型函数”，而是会构造一张图。

### 4.2 图的基本概念

后端执行的是 graph：

- Node：节点
- Edge：边
- Input/Output Fields：输入输出字段

一个节点就是一个可执行单元，在代码里通常叫：

- `Invocation`

### 4.3 Session 是什么

Session 可以理解成“一次工作流执行上下文”：

- 持有整张 graph
- 记录节点执行历史
- 记录输出结果
- 决定哪个节点下一步可执行

### 4.4 Queue 是什么

Session 并不是立刻就执行，它通常会被加入队列：

- `SessionQueue`

队列负责：

- 排队
- 取消
- 完成状态管理
- 历史清理

### 4.5 Invocation 是什么

Invocation 是最小执行单位。

它本质上是一个强类型节点：

- 有输入字段
- 有输出字段
- 有 `invoke()` 执行逻辑

你以后做二次开发时，最常见的扩展方式之一，就是新增一个 Invocation 节点。

## 5. 前端两种工作模式

### 5.1 Linear UI

就是普通用户最常见的几个页面：

- Text to Image
- Image to Image
- Unified Canvas

这类页面的状态，本质上是“表单状态 / 参数状态”。

点击生成时，前端会把这些简单状态“翻译”为 graph。

对应逻辑主要在：

- `invokeai/frontend/web/src/features/...`
- graph builder 相关文件

### 5.2 Workflow Editor

这是更接近底层的图编辑器。

用户直接拖节点、连线、配置字段，最后生成 graph。

这里前端用的是：

- `reactflow`

工作流本质上是：

- graph
- 元数据
- 暴露字段
- 名称、版本、描述、标签等

### 5.3 一个很重要的理解

Linear UI 和 Workflow Editor 最终都会走到后端 graph 执行体系。

区别只是：

- Linear UI：先是简单参数，再构图
- Workflow Editor：用户直接在 UI 里构图

## 6. 配置系统说明

这是你后面二开时最需要熟悉的部分之一。

核心文件：

- `invokeai/app/services/config/config_default.py`

### 6.1 配置的几种来源

InvokeAI 的配置主要来自这些地方：

1. 默认值
2. `invokeai.yaml`
3. 环境变量 `INVOKEAI_*`
4. `api_keys.yaml`
5. CLI 参数里的 `--root` / `--config`

### 6.2 配置优先级

当前代码实际表现可以总结为：

#### 普通配置项

- CLI 的 `--root` / `--config` 先决定“根目录”和“配置文件路径”
- 然后加载默认值
- 再读取 `invokeai.yaml`
- 最后环境变量 `INVOKEAI_*` 覆盖同名项

也就是说：

- 普通配置优先级：`环境变量 > invokeai.yaml > 默认值`

#### API Key 相关配置

`api_keys.yaml` 会在 `invokeai.yaml` 之后额外加载。

对应优先级是：

- `环境变量 > api_keys.yaml > invokeai.yaml > 默认值`

### 6.3 根目录如何决定

如果不显式指定，运行根目录按这个顺序寻找：

1. `INVOKEAI_ROOT`
2. 当前虚拟环境的父目录
3. `~/invokeai`

当前本地环境已经显式设置为：

- `D:\AIData\invokeai-dev`

### 6.4 当前运行根目录下的重要内容

运行根目录不是源码目录，它是“用户数据目录”：

- `models/`
  - 模型文件、缓存、下载内容
- `outputs/`
  - 生成输出
- `databases/`
  - SQLite 数据库
- `nodes/`
  - 自定义节点包
- `style_presets/`
  - 样式预设
- `workflow_thumbnails/`
  - 工作流缩略图
- `invokeai.yaml`
  - 主配置
- `api_keys.yaml`
  - 外部提供方 key

## 7. 常见配置项怎么理解

下面这些是你最常见、最值得先理解的配置。

### Web / 服务监听

- `host`
  - 监听地址
  - 默认 `127.0.0.1`
  - 局域网访问常设为 `0.0.0.0`
- `port`
  - 监听端口

当前本地开发实例：

- `host = 127.0.0.1`
- `port = 9091`

### 路径类

- `models_dir`
- `outputs_dir`
- `db_dir`
- `custom_nodes_dir`
- `style_presets_dir`
- `workflow_thumbnails_dir`

这些一般都相对 `INVOKEAI_ROOT` 解析。

### 开发类

- `dev_reload`
  - Python 源码热重载
- `use_memory_db`
  - 使用内存数据库，适合临时开发测试
- `scan_models_on_startup`
  - 启动时扫描 models 目录

### 设备与性能

- `device`
  - `auto/cpu/cuda/...`
- `precision`
  - `auto/float16/bfloat16/float32`
- `attention_type`
  - `auto/xformers/...`
- `max_cache_ram_gb`
- `max_cache_vram_gb`
- `device_working_mem_gb`
- `enable_partial_loading`

### 安全与多用户

- `multiuser`
  - 是否启用多用户模式
- `strict_password_checking`
  - 是否开启严格密码校验
- `unsafe_disable_picklescan`
  - 关闭模型安装扫描，开发时谨慎使用

### 外部模型提供方

- `external_openai_api_key`
- `external_gemini_api_key`
- `external_alibabacloud_api_key`
- `external_seedream_api_key`

如果这些值写在 `api_keys.yaml`，比写在 `invokeai.yaml` 更合适。

## 8. 当前本地环境怎么用

### 8.1 启动

```powershell
powershell -ExecutionPolicy Bypass -File .\local-dev\Start-InvokeAI-Dev.ps1
```

### 8.2 停止

```powershell
powershell -ExecutionPolicy Bypass -File .\local-dev\Stop-InvokeAI-Dev.ps1
```

### 8.3 访问

打开：

- `http://127.0.0.1:9091`

### 8.4 日志

日志在：

- `.local/invokeai-stdout.log`
- `.local/invokeai-stderr.log`

## 9. 前端、后端、数据分别改哪里

### 9.1 改后端 API / 执行逻辑

优先看：

- `invokeai/app/api/`
- `invokeai/app/services/`
- `invokeai/app/invocations/`
- `invokeai/backend/`

常见场景：

- 新增接口：`invokeai/app/api/routers/`
- 新增服务：`invokeai/app/services/`
- 新增节点：`invokeai/app/invocations/` 或运行根目录 `nodes/`
- 改模型加载/推理：`invokeai/backend/`

### 9.2 改前端 UI

优先看：

- `invokeai/frontend/web/src/app`
- `invokeai/frontend/web/src/features`
- `invokeai/frontend/web/src/services`
- `invokeai/frontend/web/src/common`

目录可粗略理解为：

- `app/`
  - 全局应用装配、store、路由、布局
- `features/`
  - 具体业务功能
- `services/`
  - API schema、请求封装、事件处理
- `common/`
  - 通用工具和共享组件

### 9.3 改配置与运行行为

优先看：

- `invokeai/app/services/config/config_default.py`
- `D:\AIData\invokeai-dev\invokeai.yaml`
- `D:\AIData\invokeai-dev\api_keys.yaml`

## 10. 状态管理怎么理解

前端主要使用：

- Redux Toolkit
- RTK Query
- `nanostores`

建议这样理解：

- 可持久、业务性强、可序列化状态：Redux
- 接口数据和缓存：RTK Query
- 临时全局状态、非序列化状态、性能敏感状态：`nanostores`

这意味着你在看前端代码时，不要假设所有状态都在 Redux 里。

## 11. 工作流与 OpenAPI 的关系

这是理解前后端联动的关键。

后端的 Invocation 是 Pydantic 模型。

前端连接后端时，会拿到 OpenAPI schema，然后在前端把 Invocation 解析成“模板”：

- 节点模板
- 输入字段模板
- 输出字段模板

这带来两个重要结果：

1. 前端知道后端有哪些节点、字段类型和字段约束
2. 新增节点时，只要后端 schema 正确，前端很多能力可以自动接上

所以如果你以后要扩展节点系统，思路通常不是“先写前端”，而是：

1. 定义/实现 Invocation
2. 让 OpenAPI 正确暴露它
3. 再补前端展示和交互

## 12. 日常开发建议命令

由于你这台机器上 PowerShell 脚本策略较严格，`pnpm` 直接调用有时会受影响，建议优先用 `corepack pnpm`。

### 后端依赖同步

```powershell
uv sync --frozen --python 3.12 --managed-python --extra dev --extra test --extra cuda
```

### 前端安装

```powershell
corepack pnpm -C invokeai/frontend/web install
```

### 前端开发模式

```powershell
corepack pnpm -C invokeai/frontend/web dev
```

默认是：

- `http://127.0.0.1:5173`

### 前端生产构建

```powershell
corepack pnpm -C invokeai/frontend/web exec vite build
```

### 前端测试

```powershell
corepack pnpm -C invokeai/frontend/web exec vitest run
```

### 后端测试

```powershell
uv run pytest ./tests
```

## 13. 你最值得优先看的源码文件

如果你只想快速建立“脑图”，优先看这些：

- `scripts/invokeai-web.py`
- `invokeai/app/run_app.py`
- `invokeai/app/api_app.py`
- `invokeai/app/api/dependencies.py`
- `invokeai/app/services/config/config_default.py`
- `invokeai/app/services/invoker.py`
- `invokeai/app/services/session_processor/session_processor_default.py`
- `invokeai/app/invocations/`
- `invokeai/frontend/web/src/features/`

## 14. 适合二次开发的切入点

### 场景 1：加一个后端能力

比如：

- 新模型接入
- 新图像处理能力
- 新工作流节点

通常入口是：

- `invokeai/app/invocations/`
- `invokeai/backend/`
- `invokeai/app/services/`

### 场景 2：加一个前端功能

比如：

- 新参数面板
- 新工作流编辑交互
- 新模型管理 UI

通常入口是：

- `invokeai/frontend/web/src/features/`

### 场景 3：做“平台级”改造

比如：

- 权限
- 多用户
- 远端存储
- 外部模型 API 接入

通常入口是：

- `invokeai/app/api/`
- `invokeai/app/services/`
- `invokeai/app/services/auth/`
- `invokeai/app/services/users/`
- `invokeai/app/services/external_generation/`

## 15. 当前本地环境的已知情况

### 已完成

- 后端源码开发环境已可运行
- 前端依赖已安装
- 前端 `dist` 已构建
- 本地访问验证通过

### 需要知道的边界

- 当前源码目录是通过 zip 落地，不是完整 `git clone`
- 当前目录没有完整 `.git` 历史，后续如果你要频繁拉分支、提交 PR，建议补成完整仓库
- 在这台 Windows 机器上，前端测试里有 1 个与时间精度相关的现成测试可能偶发失败，不影响服务启动

## 16. 建议的熟悉顺序

如果你准备正式二开，我建议按下面顺序看：

1. 先看本文，建立全局模型
2. 看 `run_app.py` + `api_app.py`
3. 看 `dependencies.py`，理解服务装配
4. 看 `config_default.py`，理解配置和运行目录
5. 看 `app/invocations/`，理解节点式执行
6. 看 `frontend/web/src/features/`，找到你要改的业务模块
7. 再针对目标深入 `backend/` 或前端 graph builder

## 17. 一句话总结

如果你后面忘了细节，只记住这一句就够了：

> InvokeAI 的本质，是“前端构图 / 后端按图执行 / 服务层负责模型、文件、数据库和队列”的本地 AI 平台。

