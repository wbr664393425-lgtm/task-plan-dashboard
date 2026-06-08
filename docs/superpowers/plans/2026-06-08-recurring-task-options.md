# 每周/每月任务选项实现计划

## 目标
- 为任务增加重复选项：不重复、每周、每月。
- 在快速录入和编辑弹窗中都能选择重复选项。
- 任务卡片和顶部悬浮看板显示每周/每月标记。
- 旧数据文件缺少该字段时默认不重复，避免升级后加载失败。

## 步骤
1. 先补核心测试：新增任务保存重复选项、编辑任务更新重复选项、保存加载保留重复选项、旧 JSON 默认不重复。
2. 在 `TaskPlanCore` 增加 `TaskRepeatRule` 和 `BoardTask.repeatRule`，并接入 `TaskStore.addTask` / `updateTask`。
3. 在 SwiftUI 快速录入区、编辑弹窗、任务卡片、顶部悬浮看板接入重复选项和标记。
4. 更新 `README.md` 与 `changelog.md`。
5. 运行 `swift test`、release 构建，并重新安装到 `/Applications/任务看板.app`。
