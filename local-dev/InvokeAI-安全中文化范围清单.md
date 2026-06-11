# InvokeAI 安全中文化范围清单

本文目标是为后续中文化改造划定“安全边界”。

核心原则只有一句：

> 只翻译展示层的解释性内容，不翻译执行层依赖的标识、协议字段和内部语义。

这份清单适用于当前本地源码环境：

- 源码目录：`D:\Workspace\InvokeAI`
- 运行地址：`http://127.0.0.1:9091`

---

## 1. 中文化目标

当前项目切换到中文后，仍存在大量英文。结合代码现状，这些英文主要来自三类来源：

1. 前端 locale 缺失，自动回退到英文
2. 后端 OpenAPI / Invocation 元数据本身是英文，前端直接展示
3. 后端错误信息或第三方消息直接透传英文

如果你的目标是：

- 保证项目稳定运行
- 优先照顾中文用户理解
- 不引入工作流兼容性和执行风险

那最合适的策略是：

- 优先翻译“解释类内容”
- 保留系统标识
- 对错误做“中文解释层”，而不是粗暴替换原始错误

---

## 2. 三类分级

### A 类：可直接翻译

这类内容基本只影响 UI 展示，不影响执行逻辑，可直接做中文化。

### B 类：建议中英并存

这类内容既有展示属性，又有技术属性。建议保留英文主标识，旁边补中文解释，或做 tooltip 中文说明。

### C 类：不要翻译

这类内容直接参与执行、序列化、协议兼容或第三方识别，翻译后容易导致运行风险。

---

## 3. A 类：可直接翻译

### 3.1 页面级说明文案

可翻译内容：

- 页面标题说明
- 功能介绍
- 新手引导
- 帮助文案
- 设置面板的说明性段落
- 空状态说明
- 加载状态说明
- 成功反馈

主要来源：

- `invokeai/frontend/web/public/locales/zh-CN.json`
- `invokeai/frontend/web/src/**` 中走 `t('...')` 的 UI 文案

适合优先处理的模块：

- 登录/用户体系
- 模型管理
- 队列
- 工作流顶部操作
- Canvas / 参数面板说明

原因：

- 这些内容是纯展示层
- 修改只影响用户理解，不影响调用链

### 3.2 Tooltip / Popover / 帮助图标说明

可翻译内容：

- 字段说明
- 按钮说明
- 悬浮提示
- 帮助气泡内容

主要来源：

- `invokeai/frontend/web/src/common/`
- `invokeai/frontend/web/src/features/**`
- locale 文件中的说明文案

处理建议：

- 优先使用 `zh-CN.json`
- 不要在组件里直接写中文字符串，避免后续难维护

### 3.3 表单层解释性文案

可翻译内容：

- label 的解释补充
- placeholder 的说明部分
- helper text
- 表单校验的用户可读提示

例子：

- “请输入邮箱”
- “密码至少 8 位”
- “此设置会影响模型缓存”

注意：

- 字段显示名可以翻
- 字段内部 key 不要翻

### 3.4 用户可恢复的错误提示

可翻译内容：

- “权限不足，请重新登录”
- “模型安装失败，请检查 Token”
- “网络异常，请稍后重试”

推荐做法：

- 前端显示中文解释
- 底层保留原始英文错误供日志和调试使用

不要做法：

- 直接把所有后端 detail 英文替换成中文

原因：

- 调试信息容易丢失
- 第三方错误难以维护

---

## 4. B 类：建议中英并存

这部分是后续最值得精细化处理的。

### 4.1 节点标题

这类内容来自：

- Invocation schema
- 前端解析 OpenAPI 后生成 invocation template

对应路径：

- `invokeai/frontend/web/src/features/nodes/util/schema/parseSchema.ts`

当前代码里节点标题直接取：

- `schema.title.replace('Invocation', '')`

也就是说，很多节点标题默认是英文。

建议：

- 保留英文节点主名
- 增加中文说明或副标题

推荐展示方式：

- `Resize Image`
  - `调整图像尺寸`

而不是直接把节点名硬替换成中文。

原因：

- 工作流用户、开发者、社区节点作者通常更熟悉英文节点名
- 纯中文会提高跨社区沟通成本

### 4.2 字段标题与字段说明

字段进入前端主要来自 OpenAPI / Invocation schema。

对应路径：

- `invokeai/frontend/web/src/features/nodes/util/schema/buildFieldInputTemplate.ts`
- `invokeai/frontend/web/src/features/nodes/util/schema/buildFieldOutputTemplate.ts`

这类字段建议：

- 字段标题：中英并存或可切换
- 字段描述：优先中文

推荐方式：

- 标题保留英文技术名
- tooltip 显示中文解释

例子：

- `Denoising Strength`
  - 中文说明：控制重绘强度，值越高越接近重新生成

### 4.3 模型相关技术术语

建议中英并存的内容：

- Scheduler
- LoRA
- VAE
- CLIP Skip
- CFG Scale
- Refiner
- Flux
- SDXL

推荐方式：

- 首次出现中文解释
- 后续可保留英文术语

原因：

- 这些术语本身在社区中英文混用很常见
- 全部硬翻会增加学习成本

### 4.4 系统错误详情

建议方式：

- 主提示中文
- 展开详情保留英文原文

例子：

- 主文案：`模型下载失败，请检查网络或授权`
- 详情：`401 Unauthorized from Hugging Face`

---

## 5. C 类：不要翻译

这部分必须严格控制。

### 5.1 Invocation type / 节点内部 type

例如：

- `resize`
- `graph`
- `linear_ui_output`

这些是系统内部标识。

不要翻译原因：

- 会影响节点识别
- 会影响工作流 JSON
- 会影响 schema 和兼容性

### 5.2 字段 key / JSON key / API 参数名

例如：

- `width`
- `height`
- `model`
- `positive_prompt`
- `cfg_scale`

这些不能翻。

可以翻译的是：

- UI 上给用户看到的 label

不可以翻译的是：

- 实际传输字段名

### 5.3 工作流序列化结构

不要翻译内容：

- workflow JSON 里的字段
- node id
- edge source/target
- field name
- invocation type

原因：

- 会破坏导入导出
- 会破坏版本兼容

### 5.4 模型名 / LoRA 名 / 社区工作流名

通常不要直接翻。

原因：

- 这是资源标识，不是解释性文本
- 翻译后不利于与外部站点、模型市场、教程对应

例外：

- 可以额外增加“中文备注”
- 不要替换原名

### 5.5 第三方 provider 名称

例如：

- OpenAI
- Gemini
- Alibaba Cloud
- Seedream
- Hugging Face

建议保留原名。

可以补中文说明，但不要替换主名。

### 5.6 后端日志、异常类型、断言文本

例如：

- `ValueError`
- `NodeInputError`
- `AssertionError`
- `unauthorized`

这些不要作为正式中文化目标去全量替换。

原因：

- 会影响开发调试
- 会增加与上游社区问题检索的难度

---

## 6. 按来源划分的安全处理方式

### 6.1 locale 文件中的前端文案

来源：

- `invokeai/frontend/web/public/locales/en.json`
- `invokeai/frontend/web/public/locales/zh-CN.json`

结论：

- 这是最安全、最高优先级的中文化入口

建议：

- 优先补齐 `zh-CN.json`
- 先不改英文源
- 先处理解释类 key

当前现状：

- `en.json` key 数约 2783
- `zh-CN.json` key 数约 1235
- 缺失约 1548 个

这意味着当前大量英文是 locale 缺失导致的 fallback，不是功能错误。

### 6.2 OpenAPI / Invocation schema 文案

来源：

- Python Invocation 的 title / description / field description
- 前端解析代码：
  - `parseSchema.ts`
  - `buildFieldInputTemplate.ts`

结论：

- 不建议第一阶段直接改 Python 源文案为中文

更稳的做法：

- 前端加一层“展示文案覆盖”
- 对节点标题、字段说明做中文覆盖表

推荐形式：

- `invocation type` -> 中文显示名
- `invocation type + field name` -> 中文说明

这样：

- 后端协议不变
- 工作流兼容不受影响
- 中文只影响 UI 展示

### 6.3 API 错误 detail

来源：

- `getApiErrorDetail.ts`

当前逻辑：

- 如果接口返回 `data.detail`，就直接展示原文
- 否则展示 `error.message`

结论：

- 当前英文错误会直接进入 UI

建议：

- 不要全量替换原始 detail
- 增加“错误码/模式 -> 中文解释”的映射层

适合做法：

- 对常见错误模式单独识别
- toast 主文案中文化
- 原始 detail 放到“详情”或日志里

---

## 7. 推荐实施顺序

### 阶段 1：只补 locale 里的解释性文案

范围：

- 按钮解释
- 设置说明
- 空状态
- 帮助文字
- 登录与用户模块说明
- 模型管理说明

目标：

- 快速提升中文可用性
- 风险最低

### 阶段 2：节点与字段说明做前端覆盖层

范围：

- 节点标题
- 字段说明
- tooltip

目标：

- 解决工作流/节点编辑器里的大量英文
- 不动执行层 schema

### 阶段 3：错误提示加中文解释层

范围：

- 模型下载/安装
- 授权失败
- 网络失败
- 队列执行失败

目标：

- 让用户看懂问题
- 同时保留英文原始技术信息

---

## 8. 实施时的硬规则

以下规则建议强制执行：

1. 不直接翻译任何 API 参数名、JSON key、Invocation type
2. 不直接翻译模型名、LoRA 名、资源文件名
3. 不在组件里散落硬编码中文，优先放进 locale 或覆盖映射
4. 不用中文替换底层异常原文，只做展示层解释
5. 工作流导入导出相关结构一律保持英文原样

---

## 9. 第一批最值得做的模块

如果只做“低风险高收益”，建议先从这几块开始：

### 第一优先级

- `auth.*`
- `modelManager.*`
- `gallery.*`
- `queue.*`
- `common.*`
- `settings.*`

原因：

- 用户最常见
- 多数是纯展示文案

### 第二优先级

- `nodes.*`
- `workflow*`
- `controlLayers.*`

原因：

- 这里英文残留会很多
- 但更多涉及 schema 驱动内容，适合第二阶段做覆盖层

---

## 10. 一句话决策标准

如果你在某段英文前犹豫能不能翻，就用这个判断：

### 可以翻

“删掉这段英文，只影响用户阅读理解，不影响系统识别和执行。”

### 不要翻

“这段英文参与了协议、序列化、资源识别、节点识别、API 调用或调试定位。”

---

## 11. 推荐下一步

基于这份清单，最合理的下一步不是直接大面积改代码，而是先做一份任务拆分：

1. `locale 安全文案补齐清单`
2. `节点/字段说明覆盖清单`
3. `错误提示中文解释清单`

这样做可以保证：

- 一批一批落地
- 每批都可验证
- 不会因为翻译误伤运行逻辑

