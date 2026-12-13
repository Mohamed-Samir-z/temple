# معبد · Temple

لعبة ألغاز ضوء وظل في معبد مصري، منظور أيزومتريك، من غير أي كلام.
An isometric light-and-shadow puzzle game. No words, no timers, no noise.

![Home](docs/screens/01_home.png)

## الفكرة · The idea

الشمس على حافة المعبد، والشعاع بيمشي في خطوط مستقيمة على شبكة 8×8.
اللاعب بيلف المرايا بضغطة واحدة عشان يوصّل الضوء للعين، والعين تفتح الباب.
The sun sits at the temple edge and its light travels in straight lines over an
8×8 grid. One tap turns a mirror; light the eye and the gate opens.

**القواعد · Rules**

- شبكة 8×8 ثابتة، كل عنصر في خلية. الرسم أيزومتريك، والحساب على شبكة عادية.
- شعاع واحد، أربعة اتجاهات (شمال، شرق، جنوب، غرب)، والمرآة ليها وضعين `/` و `\`.
- الانعكاس رياضي بحت. مفيش محاكاة إضاءة ومفيش ظلال ديناميكية.
- الحجر والبلوك والباب بيوقفوا الضوء. العين بتمتصه وتنوّر.
- ضغطة واحدة = تدوير 90°. مفيش سحب. زر الإعادة موجود دايماً.
- منع الحلقات: بنسجّل (الموقع + الاتجاه)، ولو اتكرر الحساب بيقف، وكمان فيه حد أقصى للخطوات.

## المراحل · The puzzles

| # | الاسم | الفكرة | أقل عدد حركات |
|---|-------|--------|----------------|
| 1 | الضوء الأول · First Light | مرآة واحدة توصّل الشعاع للعين | 1 |
| 2 | الحجر · Stone | بلوك بيمنع الضوء، فلازم تلف الشعاع حواليه بمرآتين | 2 |
| 3 | مرآتان · Two Mirrors | سلسلة انعكاسات: شرق ← جنوب ← شرق ← شمال | 3 |

كل مرحلة بتتحقّق آليًا قبل ما تدخل اللعبة: `LevelValidator` بيجرّب كل تركيبات
المرايا ويتأكد إن فيه حل، من غير ما يفرض إن الحل وحيد.

| | |
|---|---|
| ![Level 1](docs/screens/02_level1_start.png) | ![Solved](docs/screens/03_level1_solved.png) |
| ![Block](docs/screens/04_level2_block.png) | ![Two mirrors](docs/screens/08_level3_solved.png) |

## تحدي اليوم · Daily challenge

نفس اللغز ونفس القانون لكل الناس في نفس اليوم، بيتغير مع تاريخ اليوم (UTC)
عشان أي حد يلعب في نفس اليوم يشوف نفس التحدي ويقدر يقارن حلوله.

- `DailyChallenge` بيختار من قائمة قوانين حسب رقم اليوم. القوانين الحالية:
  1. **الشعاع ينعكس مرتين بس** (`maxBounces: 2`) — `04_daily.json`
  2. **المرايا تعكس لون واحد بس** (`coloredMirrors: true` + `tints`) — `05_daily_colour.json`
  3. **البلوكات تتحرك بس وهي مضاءة** (`movableBlocks: true` + حجر على مجرى) — `06_daily_push.json`
- كل قانون ليه اختبار يثبت إنه بيفرق فعلًا: نفس اللوحة بدون القانون بتتحل (أو بتتحل
  بطريقة تانية)، وبه بتبقى مستحيلة أو محتاجة خطوة زيادة.
- للمعاينة على الويب: `index.html?law=0|1|2` بيفتح قانون معيّن بدل قانون اليوم.
- القانون نفسه عايش جوه `rules` بتاع ملف المرحلة، فإضافة قانون جديد = ملف JSON جديد
  وسطر في القائمة.
- التحدي بيلعب على `GameController` مستقل، فمش بيلمس تقدم المراحل الأساسية،
  ونجومه بتتحفظ بنفس مفاتيح الحفظ.

## الهوية البصرية · Look

Ancient Minimalism: ستة ألوان بس.

| اللون | الاستخدام |
|-------|-----------|
| `#0A1622` | خلفية كحلي داكن |
| `#CBB07A` | أرضية رملية |
| `#E3CB92` | جدران ذهبي باهت |
| `#FFC85C` | ضوء ذهبي |
| `#45C8B8` | أي عنصر نشط أو قابل للّعب |
| `#6C7683` | عناصر معطّلة (حجر رمادي) |

توهج خفيف حول الشعاع، ظل ناعم تحت كل عنصر، وحركة: المرآة بتلف في 180ms،
الشعاع بيظهر في 350ms، إضاءة الهدف 250ms، ونجاح 500ms.

## التشغيل · Run

```bash
flutter pub get
flutter run                 # هاتف موصول
flutter build apk --release # ملف APK
flutter build web --release # نسخة ويب
```

اختصارات التطوير:

```bash
flutter analyze
flutter test
python3 tool/capture_screens.py   # لقطات شاشة حقيقية من نسخة الويب
```

## الهيكل · Architecture

المنطق منفصل عن الرسم من أول يوم.

```
lib/
  core/
    models/    grid_position, direction, mirror_state, cell_type, light_ray, level_data, puzzle_rules
    logic/     light_solver, mirror_reflector, level_validator
  rendering/   isometric_projection, grid_painter, game_painter, light_painter, game_colors
  controllers/ game_controller, animation_controller, sound_controller
  data/        level_repository, save_repository, levels/*.json
  screens/     home_screen, game_screen
  widgets/     hud, star_row, icon_button_round, level_complete_overlay
assets/
  levels/*.json    المراحل
  audio/*.wav      ستة أصوات
  icon/            أيقونة التطبيق
```

- `LightSolver` مبيعرفش Flutter ولا `CustomPainter`: بياخد `LevelData` + أوضاع
  المرايا، ويرجّع `LightSolution` (المسار، الخلايا المضاءة، السبب اللي وقّف الشعاع).
- الإسقاط ثابت: `x = x0 + (col - row) * W/2`، `y = y0 + (col + row) * H/2`،
  والرسم مرتب بالعمق `(row + col)`.
- ثلاث طبقات رسم منفصلة بـ `RepaintBoundary`: الشبكة (ثابتة)، الشعاع، العناصر
  المتحركة. كل `shouldRepaint` بيقارن البيانات.
- اللمس عبر `GestureDetector.onTapUp` + `hitTest` بيتأكد إن اللمسة جوه شكل الخلية
  المعين مش أقرب مركز بس.
- مسار الضوء بيتحسب مرة واحدة عند كل ضغطة، مش كل إطار.
- الحالة: `StatefulWidget` + `GameController extends ChangeNotifier` + `ListenableBuilder`.
- الحفظ محلي: `shared_preferences` بمفاتيح `save_version`, `unlocked_levels`,
  `completed_levels`, `level_stars`, `sound_enabled`.

## الاختبارات · Tests

```
flutter test
```

85 اختبار: الثمانية احتمالات انعكاس، الخروج من الشبكة، الحجر، البلوك، الباب،
العين، مرآة واحدة، مرآتان، حد الانعكاسات، منع الحلقات (الموقع + الاتجاه)،
`LevelValidator` على المراحل الثلاث وعلى تحدي اليوم، اختيار قانون اليوم بالتاريخ،
قانون اللون (نفس اللوحة بتحل وبتفشل حسب القانون)، قانون الحجر المضاء (السحب والنجاح
وإعادة الضبط ومنع الحركة في الحيطة)، الحفظ، وواجهة اللعب.

> ملاحظة: `LevelValidator` بيدوّر على تركيبات المرايا بس. المراحل اللي حلّها
> بيعتمد على تحريك حجر بتتحقق باختبار بيلعب الحركة نفسها (زي `movable_stone_test`).

## الصوت · Sound

ستة أصوات قصيرة مولّدة داخل المشروع (`assets/audio`): تدوير، ضوء، هدف، حجر،
نجاح، واجهة. مفيش موسيقى ولا ملفات خارجية.

## المجاني · Cost

كل حاجة مجانية: Flutter، GitHub Actions للمستودعات العامة، وأصوات مولّدة محليًا.
مفيش أي خدمة مدفوعة ولا تتبّع.

## الخطوة الجاية · Next

- المرايا الملوّنة وقاعدة "الضوء ينعكس مرتين" في تحدي يومي.
- بلوكات بتتحرك وهي مضاءة.
- قياس fps على realme C61.
- مشهد افتتاحي وأصوات أغنى.
