# 暗い城（仮題）

2Dのダークファンタジー・アクションゲームです。Godot 4.8 で作っています。
絵・音・プログラムはすべてこのゲームのために作ったオリジナルです。

- 全6ステージ。各ステージの最後にボスがいて、倒すと技を1つ覚えます

| ステージ | 場所 | 進む向き | 技が必要な場所 | ボス | 覚える技 |
| --- | --- | --- | --- | --- | --- |
| 1 | 枯れ森と墓地 | 横（木の上の道・墓の地下道あり） | 大木の上の宝箱＝二段ジャンプ | 赤眼の人喰い狼 | 二段ジャンプ（空中で ↑） |
| 2 | 暗いお城 | 塔を登る | 塔の足場・大穴＝二段ジャンプ／酒蔵＝落下斬り | 灰冠の王 | 落下斬り（空中で S） |
| 3 | 地下牢と水路 | 下へ降りる | 高い段＝二段ジャンプ／ひびの床＝落下斬り | 溺れた獄長 | 空中ダッシュ（空中で D） |
| 4 | 灰の大聖堂 | 鐘楼を登る（ボスは屋根の上） | 底なしの大穴＝空中ダッシュ／ひびの床＝落下斬り | 鐘の司教 | 光の刃（F） |
| 5 | 溶鉱の鍛冶場 | 降りて、溶岩の湖をわたり、登る | 光の水晶のとびら＝光の刃 | 火床の巨人 | 炎の剣（魔法。大きな炎をまとった剣の一撃） |
| 6 | 凍った王墓 | 底へ降りる | 氷の壁＝炎の剣／水晶のとびら＝光の刃 | 最初の王 | 氷渡り（途中の石碑で覚える） |

- 次のステージへ行く道は、ボスの先の大門1つだけです。地下や木の上などの「わき道」の先には宝箱があります
  - 森：墓の地下道・大木の上／お城：尖塔の上・酒蔵／地下牢：ひびの床の下のかくし部屋／大聖堂：地下墓所
- 説明の文は、立て看板（`scripts/world/sign.gd`）で読みます。文は看板の「Text」。build_project.gd では `hint(列, 行, "文")` と書くと、近くの床に看板が立ちます
- 第2ステージからは、入口に「前のステージへ戻る門」があります。くぐると、前のステージのボスの先の出口の前に出ます
- 宝物：回復びん＋1（各ステージに1つ）と、経験値のかたまり
- 敵は30種ほど。名前に「古強者の」とつく大きな敵は強敵（インスペクターの「Elite」）

- 攻撃・強攻撃・回避・防御・回復びん・スタミナ
- かがり火で休むと回復して、敵が復活します。経験値でレベルアップできます
- やられると経験値をその場に落とします。取りに戻れば取り返せます

## 遊び方

| 動き | キーボード | ゲームパッド |
| --- | --- | --- |
| 移動 | ←→ | 十字キー・左スティック |
| ジャンプ | ↑／スペース | A |
| うすい足場から降りる | ↓ を少し長押し | 十字キー・左スティックの下 |
| 攻撃（3回まで連続） | A | X |
| 強攻撃 | S | RB |
| 回避（転がる・無敵あり） | D | B |
| 走る（押しながら移動。スタミナを使う） | シフト／C | 左スティック押しこみ |
| 防御（押している間） | W | LB |
| 回復びん | Q | Y |
| 調べる（かがり火・霧の門） | E | 十字キー上 |
| 技「光の刃」（覚えたあと） | F | 左スティック押しこみ |
| 一時停止 | Esc／P | START |

右手は矢印キーで移動とジャンプ、左手は A・S・D・W・Q・E・F で行動します。
覚えた技は、一時停止の画面で確かめられます。
キーを変えたいときは、Godot の「プロジェクト → プロジェクト設定 → インプットマップ」で直せます。

かがり火の画面の「かがり火へ移動」で、一度ともした かがり火へ飛べます（素材集め用）。上に行き先の景色・ボス・目安のレベル、右に そこで取れる素材（絵・持っている数）と 落とす敵（顔絵と名前）が出ます。錬成所で「目標」にした装備に足りない素材は金色です。
敵の顔絵とステージの景色は `python3 tools/art/travel_art.py` が作ります（`assets/ui/foes/`・`assets/ui/stages/`。敵の絵や背景を変えたら もう一度）。
一覧のもとは `resources/travel.json` です。ステージにかがり火や敵を足したら `python3 tools/list_travel.py` で作り直します。

セーブデータは3つあります。タイトルの「セーブデータをえらぶ」で選びます（E・A：決定、S：けす、D：もどる）。
からっぽの所を選ぶと、そこで最初から始まります。数は `scripts/core/game.gd` の `SAVE_SLOTS`、
ファイルは `user://save.json`（セーブ1）・`save2.json`・`save3.json` です。

## 素材・お金・装備の錬成
- 敵を倒すと、お金（経験値の4割ぶん）と素材（6割の確率。強敵は2つ、ボスは3つ必ず）が手に入る
- お金と素材は、敵のいた場所の地面に落ちる。近づいて E で拾う（近くの物はまとめて拾う）。休む・死ぬ・ステージを出ると消える。中身は `scripts/world/loot_drop.gd`
- I か Tab で「持ち物」の画面。タブ（ステータス・武器・防具・アクセサリー・素材）。ステータスには主人公の絵・レベル・強さ・いまの装備・覚えた技が出る。タブはを Q／W で切りかえ、矢印キーでアイコンを選ぶ。効果と、装備したあとのステータスが見え、E で装備する／はずす。中身は `scripts/ui/inventory_menu.gd`、アイコンは `assets/icons/`（描くプログラムは `tools/art/icons.py`）
- 持ち物の素材タブには、手に入れた物だけが出る。説明にレア度（★1〜5、`game.gd` の `RARITY`）が出る
- 素材は10種（第1ワールド）：骨片（骸骨）・獣の牙（狼・こうもり・カラス）・獣の皮（オーク・魚人）・蜘蛛の糸（蜘蛛）・鉄くず（兵士・弓兵）・鋼の板（重騎士・聖騎士）・魔石（司祭・目玉）・霊のしずく（亡霊・死神）・火の石（火のこうもり・鍛冶場の敵）・竜のうろこ（竜・トロール・ボス）。どの敵が何を落とすかは `scripts/core/game.gd` の `DROPS`、素材の名前は `MATERIALS`
  - どの敵が何を落とすかは、敵のインスペクターの「Drop」。まとめて変えるなら `tools/build_project.gd` の `DROPS`
- 火のついた かがり火の右に「錬成所」の扉が出る。中の鍛冶屋に話しかけると錬成できる（出口から元のかがり火にもどる。もどると敵は復活する）
- 装備は 剣・防具・盾・ヘルメット・シューズ・アクセサリー の6か所。錬成すると自動で装備する。持っている物は錬成所でつけかえる
- 装備は99種（第1ワールド49＋第2ワールド25＋第3ワールド25）。一覧・値段・効果は `scripts/core/game.gd` の `EQUIPMENT`。行を足せば装備が増える
- 錬成所の画面（`scripts/ui/smith_menu.gd`）は種類ごとのタブ：武器・よろい・盾・かぶと・くつ・アクセ・サブ武器・素材。Q／W か 左右キーで切りかえる。タブの中は安い順。タブの名前とならびは `TABS`
- 錬成素材（20種）：「素材」タブで、ふつうの素材から作る（例：鉄くず×6 → 鉄ののべ棒）。作り方は `game.gd` の `REFINED`。値段の行で「錬・」が付いているのが錬成素材
- 強い装備ほど作りにくい。段階1＝ふつうの素材だけ／2＝錬成素材1種／3＝錬成素材2種／4＝いちばん上の錬成素材（竜炎の核・海王の心・大樹の心臓石）も要る。第2・第3ワールドの装備は、第1ワールドの素材や錬成素材も必ず使う
- どの装備がどのステージから作れるか：`python3 tools/gear_when.py`。装備は「いちばん新しい素材」が取れるステージから作れる。強い武器が先に作れてしまうと NG と出る。ステージごとの落とし物は `items.gd` の `STAGE_DROPS`・`BOSS_DROPS`。値段は `EQUIPMENT` の行を直に直し、`python3 tools/gear_check.py` で周回数を見る
- 海王の宝珠・大樹の心材はボスから3つずつしか出ない。海王の心は2つ、大樹の心臓石は3つ作れば、全部の装備がそろう数にしてある
- 武器は `"reach"` で攻撃のとどく距離が変わる（1.0＝ふつう。短剣 0.8〜竜鱗の大剣 1.4）。主人公の攻撃の当たり判定を横にのばしている（`player.gd` の `_apply_equipment_look()`）
- 装備すると、主人公の見た目が変わる。色（剣の刃・よろい・かぶとと羽・盾・くつ・マント・かざり）と、形（剣の長さと太さ、よろいの肩当てと体つき、盾の大きさ、かぶとの角・羽かざり・王冠、長いマント）
  - 形は `assets/sprites/hero/` の絵を主人公の絵に重ねている（`Game.hero_texture()`）。形を足す・直すときは `tools/art/hero_parts.py` の `SHAPES` を直して実行する
  - 装備の `"form"` が形の名前（`hero_parts.py` の `SHAPES` と同じ名前）。`"kind"` はアイコンの形（`tools/art/icons.py`）
  - 色は装備の `"tint"`（`game.gd` の `TINTS` にある色の名前。暗・中・明 の3色）。かぶとの羽の色は `"plume"`
  - 仕組み：`assets/shaders/player_look.gdshader` が、絵の決まった色を別の色に置きかえる。どの色がどの部分かは `assets/sprites/player_parts.json`（`tools/art/parts.py` が作る。主人公の絵を描き直したら実行する）

## サブ武器（G）と魔法（F）
- サブ武器は10種（弓・ブーメラン・むち・銃・フックショット・ばくだん・投げナイフ・たいまつ・ハンマー・鏡の盾）。宝箱から手に入り、1つ装備して G で使う。持ち物（I）の「サブ」タブでつけかえる
- 魔法は7種（光の刃・火の玉・氷のやり・いなずま・いやしの光・バリア・風の刃）。魔法の本を読むと覚える（光の刃だけはボスの技）。「魔法」タブで1つ選び、F で使う。青いMPゲージを使い、時間で回復する
- 一覧・説明・強さ・改造の値段は `scripts/core/game.gd` の `SUBWEAPONS` と `SPELLS`。サブ武器の動きと Lv ごとの変化は `scripts/player/subs.gd`、絵は `sub_fx.gd`、音は `tools/art/sub_sounds.py`（使いはじめる所は `player_tools.gd`）
- 改造：錬成所の「サブ武器」タブ。素材とお金で Lv3 まで
- 宝箱と魔法の本は `scripts/world/chest.gd`。置き場所は `tools/build_project.gd` の `chest(x, y, "sub:bow")`。いまは各ステージの宝物と同じ場所に置いてある。開発者の部屋には全部ならんでいる。開発パネルの「サブ武器と魔法 ぜんぶ」でも手に入る
- 仕かけとのつなぎ方：飛ぶ物や打撃が当たった相手に `arrow_hit()`・`bomb_hit()`・`fire_hit()`・`knife_hit()`・`hammer_hit()`・`hook_hit()`・`ice_hit()` などの関数があれば呼ばれる。的やこわせるかべを作るときは、その関数を書く（まだ専用の仕かけは置いていない）
- 魔法の動き・範囲・秒数は `scripts/player/spells.gd`、絵を出すのは `spell_fx.gd`、絵そのものは `assets/sprites/spells/`（作るのは `tools/art/spell_fx_art.py`）、音は `tools/art/spell_sounds.py`、名前と説明は `game.gd` の `SPELLS`。剣で敵を斬るとMPが少し戻る（`spells.gd` の `HIT_MP`）
- 魔法の段階（Lv1〜5）：強さ・MP・大きさは `spells.gd` の `STAGES`（威力は剣の弱攻撃1発＝1.0）、画面の説明は `NOTES`、育てる値段は `COST_GOLD`・`COST_MATS`。Lv2・3 は第1、Lv4 は第2、Lv5 は第3ワールドの素材。育てるのは錬成所の魔導士（`scripts/world/mage.gd`、画面は `scripts/ui/mage_menu.gd`、絵は `tools/art/npc/mage.py`）。まだ行けないワールドの素材は「？？？」と出す
- アクセサリーの装備数（1〜3）は `Game.accessory_slots`。宝箱の `content` を `slot:accessory` にすると1つ増える
- 魔法が当たっている間は `Game.magic_hit` が true。魔法しか効かない敵を作るときに使う

## 音楽
- 楽譜（メロディ・和音・リズム）はすべて自作。`tools/art/music3.py`（第1ワールドの6曲と `music_boss`）と `tools/art/music4.py`（第2・第3ワールドの12曲 `music_w2_◯◯`・`music_w3_◯◯` と、ボス戦の9曲 `music_boss_◯◯`）に書いてある
- 音は、本物の楽器の録音素材で鳴らしている（`tools/art/music_real.py`）。素材は MuseScore_General（MITライセンス。`assets/audio/CREDITS.txt`。人に配るときはこの文書も入れる）
- 作り直すとき：`python3 tools/art/music_real.py`（1曲だけなら `python3 tools/art/music_real.py boss_rush`）。Python の numpy、ffmpeg、fluidsynth と素材が必要（Ubuntu なら `apt install fluidsynth musescore-general-soundfont-lossless`）
- `music3.py`・`music4.py` をそのまま動かすと、録音を使わない昔の音になる（同じファイルを上書きするので注意）
- 曲を差しかえるだけなら、`assets/audio/music_◯◯.ogg` を同じ名前で置きかえればよい

## 開発者用の機能（チート）
`scripts/core/game.gd` の `DEV_MODE` が `true` の間だけ使えます。人に配るときは `false` にしてください。
キーは F1・F2・F3 のほか、数字の 1・2・3 でも同じです（Mac では数字が楽です）。
- **1（F1）**：どこからでも「開発室」へ行く。ステージへの扉、宝箱、広い部屋、とぶ練習、格闘場、ためす部屋（低い天井・登る・弓・くずれる床・まっ暗・いばら）がある
- **2（F2）**：開発パネル。左右でページ、上下で物をえらび、決定（E・A・Enter）で使う。さわっても押せる
  - 新しい物：最近入った物の一覧。えらぶだけで、要る物を持って ためせる場所へ行く
  - 敵：全種類を ステージごとに。数・出す場所・どのステージの強さにするか・強敵にするか
  - 装備／サブと魔法／強さ（ステータス・技・「◯◯のボスと戦う強さ」・無敵）／場所（全部のかがり火・ボスの前・開発室の中）
  - 調べる：当たる所・数字・ゆっくり・1コマずつ・敵を止める・説明をもう一度出す
- **3（F3）**：マップワープ。マップを広く見わたして、選んだ場所へとぶ（矢印で動かす、Shift で速く、Enter かクリックで決定）
- **9**：時間を止める。止まっている間に 9 で1コマ進み、0 で動き出す　**0**：前に出した敵を もう一度出す
- 開発の道具をはじめて使う時に、いまの冒険の記録を `user://dev_before_<セーブの番号>.json` に とっておく。「場所」のページの「開発の前の冒険に もどる」で もどせる

中身（開発室担当）：
- `scripts/core/dev_news.gd`：「新しい物」の一覧と、ためす場所。**新しい機能を main に入れたら、LIST の いちばん上に1行足す**（書き方はファイルの上に）
- `scripts/ui/dev_items.gd`：ページの中身（敵・装備・サブ武器・魔法・技・矢・かがり火は、ゲームの表から自動でならぶ）、`dev_panel.gd`：画面と はたらき、`hit_boxes.gd`：当たる所の四角
- 部屋は `tools/build_project.gd` の `build_level_dev`（`-- level dev`）。テストは `tools/test_dev.gd` の `dev_pages`・`dev_news`・`dev_tools`・`dev_foes`・`dev_look`

## 担当の分け方（スレッドごとの受け持ち）

同じファイルを2人が同時に直すとこわれやすいので、受け持ちを分けている。自分の受け持ちだけを直し、ほかは担当に頼む。

| 担当 | 受け持つファイル |
| --- | --- |
| ステージ担当 | ステージの地形・景色・仕掛け・天気：`tools/build_project.gd` の `build_level_◯◯`・`world_specs`・`world_seg`、`scripts/world/`、`scenes/levels/`、`scenes/props/`、`assets/tiles/`・`assets/background/`・`assets/props/`、`assets/shaders/terrain.gdshader`、`tools/art/env_real.py`（石の壁と背景）・`props_real.py`（飾り）、`tools/test_stages.gd` |
| 本体 | 主人公（`scripts/player/`）、画面（`scripts/ui/`。錬成メニューを除く）、`scripts/core/game.gd`、`tools/build_base.gd`、`tools/test_runner.gd`、ブラウザ版の更新、携帯用のボタン（`tools/web/`） |
| モンスター担当 | 敵とボスの見た目・動き：`scripts/enemies/`、`tools/build_enemies.gd`、`scenes/enemies/`、`tools/art/chars.py`・`worlds_chars.py`、`assets/sprites/` の敵の絵、`tools/sprite_meta.json` の敵の行、`tools/test_monsters.gd` |
| 装備・錬成担当 | `scripts/core/items.gd`（装備・素材・錬成・落とし物のデータ）、`scripts/core/weapon_traits.gd`・`weapon_status.gd`・`weapon_fx.gd`（武器の個性・残る効果・光）、`tools/art/weapon_sounds.py` と `assets/audio/weapon_*`、サブ武器の `scripts/player/subs.gd`・`sub_fx.gd`・`game.gd` の `SUBWEAPONS`、`tools/art/sub_sounds.py` と `assets/audio/sub_*`、魔法の `scripts/player/spells.gd`・`spell_fx.gd`・`game.gd` の `SPELLS`、`tools/art/spell_fx_art.py` と `assets/sprites/spells/`、`tools/art/spell_icons.py`（魔法とサブ武器のアイコン）、魔導士の `scripts/world/mage.gd`・`scripts/ui/mage_menu.gd`・`tools/art/npc/mage.py`、`tools/art/spell_sounds.py` と `assets/audio/spell_*`、`scripts/ui/smith_menu.gd`、`game.gd` の「素材・お金・装備」の関数、`tools/gear_when.py`・`gear_check.py`、落とし物の `scripts/world/loot_drop.gd`・`loot_table.gd`・`tools/art/loot_art.py`（素材とお金の絵ぜんぶ。`assets/sprites/loot.png` も）・`loot_sounds.py` と `assets/audio/loot_*`、`tools/art/icons.py`・`hero_parts.py`・`hero_weapons.py`、`assets/icons/`、`assets/sprites/hero/`、`tools/test_items.gd` |
| 音楽担当 | `assets/audio/`、`tools/art/music_lib.py`・`music3.py`・`music4.py`・`music_real.py`・`voice_sounds.py`（敵の声 `voice_種類_場面.wav`）・`hero_voice.py`（主人公の声 `hero_male_場面.wav`・`hero_female_場面.wav`）・`bell_sound.py`（弔いのかね）・`stage_sounds.py`（ステージを移る音 `stage_leave.wav`・`stage_title.wav`）・`armor_steps.py`（主人公の鎧の足音 `step_armor*`・`step_dash*`・`land_armor*`・`armor_move*`）・`heavy_sfx.py`（剣を振る音・当たる音・防ぐ音など。`weapon_sounds.py` を回したあとは、こちらも回す）・`real_magic.py`（魔法 `spell_*`・サブ武器 `sub_*` の音。`spell_sounds.py` を回したあとは、こちらも回す）・`foe_swings.py`（刃物を持たない敵の攻撃の音 `foe_*`。`swing`・`swing_heavy` は刃物だけで使う）・`guard_sound.py`（盾を構えた音 `guard_up`）・`break_sounds.py`（飛んでくる物を剣で壊す・はじく音 `break_*`・`parry_metal`）・`sfx_lib.py`・`audio.py`・`audio2.py` |

決まり：
- 作業の前に `git pull --rebase origin main`。小さく commit して main へ送る
- 組み立て（builder）で作り直すと、中身が同じでもシーンの `unique_id` が全部変わる。**自分の受け持ちのシーンだけ commit し、ほかは `git checkout -- scenes resources` で戻す**
  - 敵だけ作り直す：`-- enemies`（`scenes/enemies/` だけ変わる）
  - `-- level ◯◯` と `-- env`（飾り `scenes/props/` だけ作り直す）はステージ担当、`-- all`・`-- scenes` は本体だけが使う
- ブラウザ版（Artifact）の更新は本体だけ。main に送ったら本体に知らせる
- テストは `res://tools/test.tscn -- <シナリオ名>`。シナリオは担当ごとのファイルに書く（名前で自動的に選ばれる）

## 開き方

1. [Godot 4.8](https://godotengine.org/download/) の「Standard」版を入れる（無料）
2. Godot を開いて「インポート」を押し、このフォルダの `project.godot` を選ぶ
3. 右上の ▶（F5）でゲームが始まる

## フォルダの中身

| 場所 | 中身 |
| --- | --- |
| `scenes/levels/stage1_forest.tscn` 〜 `stage6_tomb.tscn` | 各ステージ。マップ・敵・かがり火・仕掛けの配置 |
| `scenes/player.tscn` | 主人公 |
| `scenes/enemies/` | 敵とボス（`boss_◯◯.tscn` がボス） |
| `scenes/props/` | かがり火・霧の門・たいまつ・飾り・仕掛け（動く床・くずれる床・炎・石碑）・弾 |
| `scripts/` | プログラム（GDScript）。日本語の説明つき |
| `assets/sprites/` | キャラクターの絵（1枚にコマが並んだ画像） |
| `assets/tiles/◯◯_tiles.png` | ステージごとのタイル（1マス16ピクセル） |
| `assets/background/` | ステージごとの遠景（空・遠く・近く の3枚） |
| `assets/audio/` | 効果音（wav）と音楽（ogg） |
| `resources/` | アニメーションとタイルセットの設定 |
| `tools/` | 最初の組み立てとテスト用。ゲーム本体では使わない |

## よくやる直し方

### マップを変える
1. `scenes/levels/` のステージ（例：`stage1_forest.tscn`）を開く
2. シーンの `Ground` を選ぶと、下に「タイルマップ」が出る
3. 「地形」タブ →「石の床と壁」を選んで、マウスで塗る（ふちの形は自動で決まる）
4. 木の足場は「タイル」タブから選んで置く
5. 奥の壁は `BackWall`、柱は `Decor` に置く（当たり判定なし）

ジャンプで登れる高さは3マス、とびこえられる穴は4マスまでが目安です（二段ジャンプを覚えたあとは、高さ6マス・穴7マスくらい）。

### 仕掛けを置く
- `scenes/props/` から、ステージの `Hazards` の中へドラッグして置く
- 動く床 `moving_platform.tscn`：インスペクターの「Move」で動く幅、「Period」で速さ
- くずれる床 `falling_floor.tscn`、炎 `flame_jet.tscn`（「Start Delay」でとなりとタイミングをずらす）、とげ `spikes.tscn`
- 水と溶岩は、ステージの中の `Water`／`Lava` を複製して、大きさを変える
- 氷のステージは、ルートのノードの「Slippery」をオンにする
- 技で開く仕掛け：ひびの床 `cracked_floor.tscn`（落下斬り）、氷の壁 `ice_wall.tscn`（魔法「炎の剣」）、
  光の水晶 `crystal_switch.tscn` と とびら `switch_gate.tscn`（両方の「Link」に同じ名前を入れる。光の刃でひらく）。
  それぞれ「Barrier Id」「Link」は、ゲーム全体で重ならない名前にする
- 別のステージへの通り道 `passage.tscn`：「Target Level」に行き先、「Target Door」に行き先の通り道の「Door Id」、
  「Need Skill」に技の名前（例：`double_jump`）を入れると、その技がないと通れない
- 宝物 `pickup_flask.tscn`／`pickup_souls.tscn`、近道のとびら `shortcut_gate.tscn`（「Pickup Id」「Gate Id」も重ならない名前に）
- とべる距離のめやす：ジャンプ＝高さ3マス・幅5マス／二段ジャンプ＝高さ6マス・幅8マス／＋空中ダッシュ＝幅12マス

### 敵を置く・変える
- `scenes/enemies/` の敵を、ステージの `Enemies` の中へドラッグして置く
- 敵を選ぶと、右のインスペクターで HP・速さ・気づく距離・もらえる経験値を変えられる
- 「攻撃」の一覧を開くと、ダメージ・当たり判定の大きさ・予備動作の長さを変えられる
- 敵のシーン自体を開いて直すと、その種類の敵すべてに反映される

### 敵とボスの強さを変える（目安の強さ）

ボス1体ずつに「たどり着くころの目安」（ステータスを上げた回数 `points`・武器・防具・魔法のレベル）を決めて、そこから敵とボスの HP と攻撃を計算しています。
目安は `tools/power_table.py` の `GOALS` の表です。直したら `python3 tools/power_table.py` を回すと、
`resources/power.json` が作り直されます（`python3 tools/power_table.py show` で数字だけ見られます）。

- 目安どおりの主人公なら、ボスは弱攻撃 約38回で倒せて、4〜5発くらうと負けます（`BOSS_HITS`・`BOSS_KILL`）。
- 道中の敵は、そのステージの「まん中の強さの敵」を決まった回数で倒せるように、ステージごとの倍率がかかります（`GOALS` の `hits`＝倒すまでの回数、`kill`＝負けるまでの回数）。
  第3ステージから先は、そのボスの目安に近い強さ（`LEAD_LATER` 0.8）に合わせてあり、入口では手ごわいです（弱攻撃 5〜6回、5発ほどで負ける）。やさしくしたいときは `hits` を下げ、`kill` を上げます。
- 敵1体ずつの数字（`scenes/enemies` の `max_hp` や攻撃の `damage`）は、同じステージの中での強い・弱いの差になります。
- 霧の門の前に立つと、右上に「ボスの目安（今／目安）」が出ます。足りない所は赤い字です。
- 敵やステージを変えたときも、もう一度回してください（ブラウザ用の書き出しでは自動で回ります）。
- レベルは「ステータスを2回上げるごとに1つ」上がります（`scripts/core/game.gd` と `tools/power_table.py` の `LEVEL_STEP`。両方を同じ数にします）。
- 道中の敵は「前のボスの目安」と「このステージのボスの目安」のまん中の強さに合わせています（`between()`）。

### 主人公の強さや動きを変える
- `scenes/player.tscn` を開き、`Player` を選ぶ → インスペクターで速さ・ジャンプ力・スタミナなどを変える
- 攻撃の速さや威力は `scripts/player/player.gd` の上のほうにある `ATTACKS` を直す
- レベルアップの増え方・必要な経験値は `scripts/core/game.gd` の `max_hp()` などを直す
- かがり火で上げられる数字は5つ（`game.gd` の `STATS`）：生命力・持久力・筋力・防御力・魔力。
  - 防御力：1点で受けるダメージ −1.5％（`DEFENSE_CUT`、最大45％）、盾で守るスタミナ −2％（`GUARD_EASE`、最大50％）。装備の `defense`（点）も足される（`defense_total()`）
  - 魔力：1点で魔法のダメージ ＋8％（`MAGIC_UP`）、MPの上限 ＋3（`MAGIC_MP`）。装備の `mind`（点）も足される（`magic_total()`）。魔法の強さは `magic_mult()`（筋力は効かない。装備の `magic` は「魔法の力 ◯％」）
- かがり火の画面は `scripts/ui/level_screen.gd`（経験値の星座）。5本の光のすじの向きと名前の場所は `STATS` の `tip`・`label`、1本にともる星の数は `RING`（そろうと大きな星1つ）、上のページは `TABS`。演出（経験値が飛ぶ `fly`・星がともる `pop`・すじが光る `beam`・レベルアップの輪 `ring`）は `_paint_fx()`。しるしの絵は `tools/art/ui_art.py` の `STAT_ICONS`。出し入れは `hud.gd` の `open_rest_menu()`。テストは `levelup`
- かがり火の絵は `python3 tools/art/bonfire.py`（石の輪・まき・鉄の三脚・残り火のかご。64×64 のコマが、火なし1＋火あり8）。形や色はこのファイルの上の数字と `frame()`、炎のゆれは `flame_field()`。コマの数や大きさを変えたら `tools/build_project.gd` の `strip_frames("bonfire", …)` も合わせて `builder.tscn -- assets`
- 盾で守るごほうび（`scripts/player/player.gd` の上のほうの数字）：
  - 守った直後 `GUARD_COUNTER_TIME` 秒は、次の剣の一撃が `GUARD_COUNTER_POWER` 倍で、敵を必ずひるませる（盾返し）
  - 構えてから `JUST_GUARD` 秒以内に受けると「ぴったり防御」：スタミナを使わず、敵がよろけ、盾返しが `JUST_COUNTER_POWER` 倍。技「受け流し」で時間が `PARRY_SKILL_TIME` のびる（装備の `parry` でも のびる）
  - 守るスタミナは「受けるはずのダメージ × `GUARD_COST`」。構えている間のスタミナ回復は `GUARD_REGEN` 倍
  - 盾の効果のキー：`guard_mp`（守るたびにMPがもどる）・`guard_hp`（HPがもどる）・`thorns`（自分の攻撃力のこの割合を、正面の敵に返す）
- ジャンプの絵は `tools/art/chars.py` の `jump`・`fall`・`jump2`（二段ジャンプ）。直したら `python3 tools/art/hero.py` → `godot --headless --path . --import` → `godot --headless --path . res://tools/builder.tscn -- assets`
- 盾を構えたまま歩く絵は `guard_walk`（後ろへ下がるときは同じ絵を逆回し）。歩く速さは `Player` の `guard_walk_speed`
- 主人公の声：`assets/audio/hero_<male か female>_<場面><番号>.wav`（場面は attack・heavy・jump・dodge・cast・hurt・death）。ファイルが無い場面は鳴らないだけです。
  数と出す割合は `scripts/core/game.gd` の `VOICE_COUNT`・`VOICE_CHANCE`、鳴らすのは `Game.voice("場面")`。声の種類（男性・女性・なし）はタイトルと一時停止（R）で変えられ、`user://settings.json` に残ります
- 二段ジャンプの空気の輪は `scripts/player/air_burst.gd`（見た目だけで、当たり判定はなし）。音は `python3 tools/art/hero_sounds.py`
- うすい足場（下からすり抜けられる足場・動く足場）の上で ↓ を少し長く押すと下へ降りる。押す長さは `scripts/player/player.gd` の `DROP_HOLD`（秒）。中身は `_update_drop()`

### ボスを変える
- `scenes/enemies/boss_◯◯.tscn` を開く → インスペクターで HP・攻撃の一覧を変える
- 「ボスの特別な力」で、弾の数（Volley）・呼ぶ手下（Summon）・空から降るもの（Rain）・瞬間移動（Teleports）を変えられる
- 「Reward Skill」が、倒したときに覚える技
- 動きの組み立ては `scripts/enemies/boss.gd`（全ボス共通）

### 技を変える・増やす
- 技の一覧と説明：`scripts/core/game.gd` の `SKILLS`
- 技の中身：`scripts/player/player.gd`（「技：」と書いてあるところ）
- テストで全部の技を持って始めたいときは、`game.gd` の `new_game()` の `skills = []` に技の名前を入れる

### 絵を変える
- `assets/sprites/player.png` などを、同じコマの大きさ・同じ並びのまま描きかえる（主人公は1コマ 96×72）
- コマの数や並びを変えたときは、`resources/◯◯_frames.tres` を開いて「スプライトフレーム」で直す

### 画面の見た目を変える（メニューの枠・HPバー・回復びん）
- 絵は `assets/ui/` にあります。`python3 tools/art/ui_art.py` で作り直せます（小さな絵は、ファイルの中の「文字の地図」を書きかえると形が変わります）。
- どのメニューも `scripts/ui/ui_skin.gd`（UiSkin）の関数で枠や背景を作っています。絵を1枚かえれば、全部の画面が変わります。
- バーの位置は `scripts/ui/hud.gd` の `_build()`、長さは `bar_width()`（HP100 で `BAR_BASE` ドット、のび方はゆるやか）。HPバーの左の丸の数字は、今のレベルです。
- 敵の頭の上のHPバーは `UiSkin.draw_enemy_bar()`。
- 文字は なめらかな明朝（Shippori Mincho）です。画面の引きのばしを `canvas_items` にしているので、ゲームの絵はドットのまま、字だけ画面の細かさで出ます（`project.godot`）。字の大きさは `scripts/ui/ui_skin.gd` の `FS`（ふつう 13）・`FS_S`（小さい 11）・`FS_L`（16）・`FS_XL`（24）を使ってください。大きさを書いていない字は 13 になります（`game.gd` の `_ready`）。書体を変えるときは `tools/build_project.gd` の `build_font` と `assets/fonts/game_font.tres` を直します。
- 自分で描く画面（持ち物・かがり火へ移動 など）の字は `UiSkin.text`・`text_right`・`text_center`・`keycap`（キーの札）・`section`（見出し）で書きます。
- 持ち物の画面（`scripts/ui/inventory_menu.gd`）：タブは 左右の矢印か Q・W。タブの行で「下」を押すと格子に入り、格子のいちばん上で「上」を押すとタブの行に戻ります。
- 何かを手に入れたときの演出は `scripts/ui/get_show.gd`（時間を止める・主人公が手をかかげる・名前の札）。宝箱などから `Game.give_sub(id, true)` のように `true` を付けて呼ぶと出ます。長さは上の `HOLD_MIN`・`HOLD_MAX`。「近道が開いた」などの知らせ（`Game.banner`）も同じ札です。
- 回復びんの光は `scripts/player/heal_glow.gd`（色と長さは上の定数）。
- 光と空気の演出は `scripts/core/air.gd`（ステージが始まると自動でつく）。ステージごとの数字は同じファイルの `MOODS`（ステージのファイル名 → 日の位置・日のすじ・もや・にじみ・色）。書いていないステージは `DEFAULT`（にじみと色だけ）。絵は `assets/shaders/air_back.gdshader`（遠景と地面のあいだ）と `air_front.gdshader`（画面全体の仕上げ、HUD の下）。タイトルの「光の演出：あり／なし」で消せる。確かめるテストは `air_look`。
- 新しい絵を足したら、`godot --headless --path . --import` を1回 回してください。

### ゲームの名前を変える
- タイトル画面：`scripts/ui/title.gd` の `GAME_TITLE`
- ウィンドウの名前：メニューの「プロジェクト → プロジェクト設定 → アプリケーション → 名前」

### ステージを増やす
1. いまのステージを1つ複製して `stage7_◯◯.tscn` を作り、マップを作り直す
2. ルートのノードを選び、インスペクターで「Stage Id」「Stage Title」などを変える
3. 前のステージの `ExitDoor` を選び、「Next Level」に新しいステージを入れる（空のままだとクリア画面になる）
4. 最初のステージを変えたいときは、`scripts/core/game.gd` の `FIRST_LEVEL`

### 暗さを変える
- ステージのルートを選び、インスペクターの「Darkness」の色を変える（白に近いほど明るい）
- たいまつ（`scenes/props/torch.tscn`）を増やすと、その周りが明るくなる

## ブラウザ用に書き出す

メニューの「プロジェクト → エクスポート」で「Web」を選び、「プロジェクトのエクスポート」を押します。

携帯やタブレットでも遊べるように、画面にさわるボタン（`tools/web/touch_controls.html`）があります。書き出した `index.html` に
`python3 tools/web/add_touch.py <index.html の場所>` で差しこみます。ボタンのならびと大きさは、そのファイルの `DEFS` の表で直せます。
ボタンはキーボードと同じ合図を送るだけなので、ゲーム側は変えなくて大丈夫です。
「左右入替」のボタンで、移動（十字）とアクションのボタンの左右を入れかえられます（選んだ向きはブラウザが覚えます）。
（最初の1回だけ「エクスポートテンプレート」のダウンロードを求められます。）

## リアルな景色のステージの作り方

1. `tools/art/env_real.py` に石の絵（`◯◯_wall`・`◯◯_rock`・`◯◯_cap`）と背景（`◯◯_sky`・`◯◯_far`・`◯◯_near`）を足して動かす
2. できた wall と rock の `.import` を `compress/mode=1`・`lossy_quality=0.85` にする（ブラウザ版を軽くするため）
3. `tools/build_project.gd` の `REAL_THEMES` に名前を足し、`-- level ◯◯` で組み立てる
- 外が見える所は `opening()`（大窓・くずれた壁）、天気は `weather()`（leaves・rain・snow・ash・fireflies、雷も）

## 注意

- `tools/build_project.gd` は、最初にシーンを自動で組み立てたときのスクリプトです。
  もう一度動かすと、エディタで直した内容が上書きされます。ふだんは使いません。
  （1つのステージだけ作り直すなら `-- level forest` のように名前をつけます。）
- `tools/test_runner.gd` は自動テストです。新しいマップ用は `rework`・`late`・`bosses`。お城は `tools/test_stages.gd` の `castle_play`・`castle_boss`・`castle_look 0〜3`、地下牢は `dungeon_play`・`dungeon_look 0〜3`、大聖堂は `cathedral_play`・`cathedral_look 0〜3`、鍛冶場は `forge_play`・`forge_look 0〜3`、王墓は `tomb_play`・`tomb_look 0〜3`、枯れ森は `forest_play`・`forest_look 0〜3`。自然の景色（土・草・木・霧・海の中）の絵は `tools/art/env_nature.py`。第2・第3ワールドの写真と出入口のテストは `world_look 0〜11`・`world_play 0〜11`、鍛冶屋の人の絵は `tools/art/npc/blacksmith.py`、部屋の道具は `props_real.py smithy`、部屋は `-- level smith`。地面の起伏・坂・崖の岩は build_project.gd の `natural_slopes()`（自然のステージ＝`NATURE`。起伏の高さは `BUMP`。組み立てのとき自動で付く）。石の建物（`STONE_THEMES`）は同じしくみで 石だたみ・石の階段・くずれた石積みになる（高さは `STONE_BUMP`）。テストは `slope_walk`・`stone_walk`、看板と宝箱は `sign_read 0〜3`、門の写真は `gate_look 0〜7`、看板と門の絵は `props_real.py signs gates`、かがり火のそばが安全かは `bonfire_safe 0〜5`。ワールドのステージの飾り・窓・天気は build_project.gd の `WORLD_LOOK` で変えられる。
  それより前のもの（`castle`・`tour`・`walk`・`stages`・`hazards` など）は、古いマップの位置のままなので今は使えません。

## 使っているもの

- フォント：Shippori Mincho（SIL Open Font License 1.1。`assets/fonts/ShipporiMincho-OFL.txt`）。足りない字と小さな点の字に DotGothic16（SIL Open Font License 1.1。`assets/fonts/OFL.txt`）
- エンジン：Godot Engine 4.8（MIT License）


## 第2・第3ワールド

- ワールドの一覧：`scripts/core/game.gd` の `WORLDS`（名前・難易度の星・最初のステージ・ボス）
- ステージの一覧：`tools/build_project.gd` の `world_specs()`。1行が1ステージ
  - `plan`＝ステージの形。階ごとに「場面」の名前を、進む順にならべる。ならべかえるだけで形が変わる
  - 場面の中身は同じファイルの `world_seg()`（1つの場面＝穴・水・足場・敵のひとまとまり）。新しい場面もここに足す
    - `run` 平らな道／`pair` 敵2体／`pit` とげの穴／`gap` 広い穴／`steps` 石の段／`columns` 柱わたり／`deck` 2段の足場／`tide` 浅い水
    - `swim`・`dive` 深い水（かべの下をもぐる）／`siphon:40` 長い水中の道（数字＝長さ。人魚の息が要る）
    - `poison` 毒の池／`bog` 広い毒の沼／`mire:30` 天井の低い毒の道（毒よけが要る）
    - `tunnel` 低い天井／`bridge` とぎれた橋／`caps` きのこの足場／`ledges` 天井のくぼみの宝／`arena` 強敵の広場／`fire` 途中のかがり火
  - `shafts`＝階をつなぐ たて穴。`{1: "kick"}` と書くと、その穴は足場がなく、壁けりで登る
  - 形を目で確かめる：`DUMP_MAP=1 godot --headless --path . res://tools/builder.tscn -- level worlds` → `/tmp/maps/` に文字の地図
- 第2ステージからは、入口に「戻る門」（前のステージのボス部屋の出口へ。ボスを倒していると開く）
- 敵とボス：同じファイルの `build_world_enemies()`。もとの敵の動きを土台に、絵・体力・くせを変えて作る
  - `power`＝攻撃の倍率、`counter`＝正面から斬られたとき反撃する確率、`magic_only`＝魔法しか効かない、`front_guard`＝正面の守り
  - `leap`＝とびかかる、`dodge`＝剣をよける、`aura`＝体のまわりで はじける、`death_cloud`＝倒れると雲を残す、`spike_attack`＝足もとから とげ
  - ボスの技は `moves`（`scripts/enemies/boss.gd` の `_start_move()`・`_do_move()`）：`spikes` とげ／`clouds` 雲／`ring` 弾の扇／`pull` うずで引きよせる／`charge` 突進／`dive` もぐって下から／`ward` しばらく魔法しか効かない
  - とげ・雲・うず などの見た目と当たりは `scripts/enemies/boss_hazard.gd`
- 敵とボスの絵：`python3 tools/art/worlds_chars.py`（名前を付けると その1体だけ。例 `… worlds_chars.py w2_crab`）
- 景色（地面のタイルと背景）：`python3 tools/art/worlds_bg.py`。素材のアイコンとワールド選びの絵は `tools/art/worlds_art.py`
- 絵を描き直したら `godot --headless --path . --import` をしてから作り直す
- 新しい技（ボスを倒すと覚える）：人魚の息（水の中で息が切れない・速く泳ぐ）／受け流し（防御をかまえた直後に受けると、敵がよろける）／壁けり（かべで↑）／毒よけ（毒の沼が平気）／大樹の加護（HPが少しずつ回復）
- 深い水：`scripts/world/deep_water.gd`。中では沈み、↑で上へ泳ぐ。もぐっていると頭の上に息のバーが出て、切れるとHPが減る
- 毒の沼：`scripts/world/poison.gd`（`damage` を大きくすると強い毒）
- 新しい装備25種：`game.gd` の `EQUIPMENT`。新しい効果は `mp`（最大MP）・`mregen`（MP回復）・`magic`（魔法の威力）・`breath`（息が長く続く秒）・`swim`（泳ぐ速さ）・`poison`（毒を減らす割合）
- かくし部屋をふさぐ物：`scripts/world/barrier.gd`（つた＝たいまつ・炎の玉・投げナイフ／ひびのかべ＝ばくだん・大づち／格子＝的を撃つ）
- ワールドを選ぶ画面：`scripts/ui/world_map.gd`（かがり火の「ワールドを選ぶ」）
- 開発者の部屋の右はしに、12ステージへの扉がある
- 確認用のテスト：`tools/test_runner.gd` の `w23a`（泳ぎ・毒・壁けり・受け流し・装備）、`w23b`（ボス12体の技）、`w23c`（景色と敵の絵）
- 文字の注意：ブラウザ版で出せる記号は フォント（assets/fonts）に入っている物だけ。← → ▲ ▼ ★ は入っていない（↑ ↓ » は入っている）
- えらぶ輪（魔法とサブ武器の切りかえ）：`scripts/ui/tool_ring.gd`。R＝魔法、T＝サブ武器。短く押すと次へ、長押しで輪（時間がゆっくりになる。左右キーで選び、はなすと決定）。キーは `game.gd` の `_ready` の `ring_spell`・`ring_sub`
