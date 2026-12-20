# 添加内置角色

## Android 本地素材

从「设置 → 角色」打开千咲、菲比、达妮娅、莉莉、尤诺、莫宁或卡提希娅的「导入素材」，选择 GIF、PNG 或 WebP。每个动作独立导入，单个文件最大 8 MiB，最长边 2048 像素。文件复制到应用私有目录，卸载前请保留自己的原图。

每种形态有 4 个待机位、移动、拖拽。待机 1 必填，其他未填位置使用同形态的待机 1。达妮娅需要两种形态各提供一张待机 1，每次移动到达后交替形态。可再次打开「编辑动作」替换素材。新角色没有随包附带图片，导入后才能单选或加入多角色同屏。

## 随包资源

角色以“角色包”的形式内置在 `assets/characters/` 下，设置页会自动显示已注册的角色。当前内置飞行雪绒（Aemeath）、今汐（Jinhsi）、守岸人（Shorekeeper）、绯雪（Hiyuki）和弗洛洛（Phrolova），新增角色按下面的步骤操作即可。

## 已内置角色

| id | 中文名 | English | 待机 | 移动 | 拖拽 |
| --- | --- | --- | --- | --- | --- |
| `aemeath` | 飞行雪绒 | Aemeath | `idle1` ~ `idle4` | `move.gif` | `drag.gif` |
| `jinhsi` | 今汐 | Jinhsi | `idle1` ~ `idle4` | `move.gif` | `drag.gif` |
| `shorekeeper` | 守岸人 | Shorekeeper | `idle1` ~ `idle4` | `move.gif` | `drag.gif` |
| `hiyuki` | 绯雪 | Hiyuki | `idle1` ~ `idle4` | `move.gif` | `drag.gif` |
| `phrolova` | 弗洛洛 | Phrolova | `idle1` ~ `idle4` | `move.gif` | `drag.gif` |

今汐、守岸人、绯雪、弗洛洛的素材来自《鸣潮》官方 Slice of Life 表情贴纸（经 [nikunj3011/Wuthering-Waves-Stickers](https://github.com/nikunj3011/Wuthering-Waves-Stickers) 镜像），在本地补上了呼吸、摆动、跳跃和拖拽动画并转换为 200×200 透明 GIF。角色形象版权归《鸣潮》/ Kuro Games 所有，仅供个人桌面使用。

## 1. 准备素材

新建目录：

```text
assets/characters/<角色 id>/
  idle1.gif      # 必需
  idle2.gif      # 可选
  idle3.gif      # 可选
  idle4.gif      # 可选
  move.gif       # 可选，缺少时用 idle1
  drag.gif       # 可选，缺少时用 idle1
```

建议：

- GIF 画布 200×200，透明背景
- 每个角色使用一致的构图和脚底位置，避免切换时突然跳动
- 如果角色只画了一张待机图，只放 `idle1.gif` 并把 `idleCount` 设为 `1`
- 如果不同角色的视觉大小差很多，用 `visualScale` 微调（`1.0` 为原始大小）

## 2. 在 pubspec.yaml 注册资源目录

```yaml
flutter:
  assets:
    - assets/
    - assets/characters/aemeath/
    - assets/characters/jinhsi/
    - assets/characters/<角色 id>/
```

## 3. 在代码里注册角色

编辑 `lib/models/pet_character.dart`，在 `builtIn` 列表里加一项：

```dart
static const PetCharacter myCharacter = PetCharacter(
  id: 'my_character',
  nameEn: 'My Character',
  nameZh: '我的角色',
  assetDirectory: 'assets/characters/my_character',
  // idleCount: 1,       // 只有 idle1 时
  // hasMove: false,     // 没有 move.gif 时
  // hasDrag: false,     // 没有 drag.gif 时
  // visualScale: 0.9,   // 视觉大小微调
);

static const List<PetCharacter> builtIn = <PetCharacter>[
  aemeath,
  myCharacter,
];
```

## 4. 重新构建

设置页的“角色”一栏会显示所有内置角色。桌面端和 Android 悬浮窗共用同一份角色列表；Android 悬浮窗运行时切换角色会通过现有的 `shareData` 通道立即生效。

> 角色 id 使用小写字母、数字和下划线，且不要和已有角色重复。未知 id 会自动回退到 `aemeath`。
