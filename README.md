# FACILITY 03 — 故障した小型施設からの脱出

[Issue #1](https://github.com/gua-project/playtest-sample-3d-game/issues/1) のWindows専用、一人称探索ゲームです。ゲーム本体はGodot **4.7** のGDScript、runtime addonとテストpackageは正式 **Gua 1.5.4**。素材はプリミティブの仮素材、音は未実装です。

## ゲームを起動する

```powershell
./scripts/setup-gua.ps1
./scripts/build.ps1 -Godot 'C:/path/Godot_v4.7-stable_win64_console.exe' -TemplateDirectory 'C:/path/4.7.stable' -Smoke
./dist/FacilityEscape.exe
```

配布にはEXEと `gua_godot.windows.release.x86_64.dll` の両方が必要です。PCKはEXE内蔵。公式addon ZIPのSHA256をsetupで検証します。DLLが参照するMicrosoft Visual C++ x64ランタイム（MSVCP140/VCRUNTIME140系）が利用可能な環境が前提です。未導入のクリーンWindowsは未検証で、ランタイムのインストール・システムDLLの同梱は行っていません。

受付で工具と電池、倉庫でカードを取得。工具でBを修理し、電池を消費してAを復旧（順序は任意）。カードとAで隔壁を開け、A/Bでリフトを動かし、上階の出口装置から脱出します。WASD移動、矢印／右ドラッグ視点、E操作、Cしゃがむ、Esc中断。画面下の通常ボタンも同じ物理移動・照準・操作を行います。操作距離は2.3m、壁・ガラスは遮蔽物です。即時クリアやテレポート操作はありません。

タイトル→開始→プレイ→結果→再プレイ、中断、保存／ロード、リセット、日本語／英語、1280×800／960×720を用意しています。リセットは既存checkpointを消しません。通常保存先は `%APPDATA%/facility-escape-3d`、bridge既定ポートは `18732`（`GUA_BRIDGE_PORT`で変更可能）。乱数は使わず、記録用seed=3001、シナリオ版 `facility-r1` です。

## 文書

| 文書 | 内容 |
|---|---|
| [testing.md](docs/testing.md) | テスト責務、source回帰・限定smokeの実行方法、正式API、同期・判定制約 |
| [test-matrix.md](docs/test-matrix.md) | 初期条件、手順、独立期待値、seed、個別バグ、実行層 |
| [playtest-handoff.md](docs/playtest-handoff.md) | Playtest接続条件、独立期待値、未実行範囲。補助JSONは [playtest-handoff.json](docs/playtest-handoff.json) |
| [design.md](docs/design.md) | ゲーム固有の設計と判断理由 |
| [export-diagnosis.md](docs/export-diagnosis.md) | 未解決のWindows editor終了クラッシュの限定対照・再現条件 |

既知バグ `lost_key` / `through_wall` / `door_jam` は通常OFFで、タイトル／中断メニューから個別に切り替えます。再現条件と期待値はテスト一覧を参照してください。

下記3画面以外の描画・文字欠け・実キーボード／右ドラッグ、Playtest E2E、広範な保存状態の組合せ、未導入クリーンWindows互換性は未検証です。音は未実装、export終了クラッシュは未解決です。CIのload完了待ちとstrict teardownには原因未確定の断続的失敗記録もあります。source回帰や限定smokeの成功から、これらを解決済み・受入完了とは扱いません。

検証履歴は [PRの出典記録](https://github.com/gua-project/playtest-sample-3d-game/pull/2#issuecomment-6494339001) と [CI初回失敗・再実行の比較](https://github.com/gua-project/playtest-sample-3d-game/pull/2#issuecomment-6487520105) を参照してください。CI artifactは期限付きです。既存の [レビュー台帳](docs/review.md) と [移行レビュー記録](docs/migration-review.md) は履歴資料であり、現行仕様や最新の合否一覧ではありません。

## 配布SDKとremoteの境界

このサンプルは正式Gua **1.5.4** の **Development / remote ON / ceiling Debug** テストSDKを明示的に使います。通常出荷Shipping/OFFやPlayer-only配布物ではありません。port/envではコンパイル済みのremote機能やPlayer上限を増やせません。Playerの公開ポリシー・Semantic/Raw Input個別許可を検証したという主張もしません。

`setup-gua.ps1` は正式addon ZIPのSHA256を固定し、起動時と限定smokeは実DLLのbuild-info（flavor、remoteEnabled、remotePermissionCeiling、source/build ID）を検査します。`dist/facility-build-manifest.json` はEXE/DLL hashと実行検証範囲を結び付けるサンプル側のreceiptです。ZIP内の別構成用manifestは、今回使う `addons/gua/bin` のDLLの検証には使いません。`-Smoke` なしのbuildはremoteValidation未実行を明記します。

sourceは固有port18742、配布smokeは18743を使います。通常起動の既定18732とセーブ先は変更しません。

## Gua Playtest で「施設内でのしゃがみ操作」を実行する

> Gua Playtest の記録・再生機能はまだ実装途中です。以下の固定シナリオは実行できますが、ゲーム本編を通して記録したプレイを次のビルドで再生し、回帰テストできるところまでは設定できていません。

タイトルの seed 3001・bugs=[]・run=0 から開始し、スポーン地点でしゃがむ。クリック中に経過時間のHUD表示が変化しにくいよう、Godotの時間倍率は0.001に設定する。電源A/Bが未復旧のまま、HUDに `CROUCH` が出れば合格だ。

Windows の Gua Playtest Runner にプロファイル `facility-crouch` を登録する。Runner がジョブで指定されたプロファイルを選び、ゲームを起動する。

1. [Scenario](playtest/scenario.json) を Runner 管理下の設定ディレクトリに配置する。配布物の `facility-build-manifest.json` と照合し、`FacilityEscape.exe` と同梱の Gua DLL の SHA256 を確認する。
2. 専用の作業ディレクトリと、その中に `appdata`、`save`、`runs` を用意する。[Environment テンプレート](playtest/environment.template.json) を作業ディレクトリに `environment.json` として保存し、`buildId` を `sha256-<EXEの小文字SHA256>` に設定する。
3. [Runner プロファイルのひな形](playtest/profiles.template.json) の `<CONFIG>`、`<GAME>`、`<RUN>` をそれぞれ設定・配布物・作業ディレクトリの絶対パスに、`<SHA256>` を同じEXEの小文字SHA256に置換する。このプロファイルを Runner 側の `profiles.json` に追加し、`headless --connect` の `--profiles` で指定する。反映には Runner の再起動が必要だ。

Runner はジョブを受け取ると登録済みの引数をそのまま使う。別の実行に保存データを持ち越したくない場合は、新しい作業ディレクトリを割り当てる。RunResult と Trace はその中の `runs/` に保存される。[Gua Playtest の Runner 設定](https://github.com/gua-project/gua-playtest/blob/main/docs/cli.md)

## Gua QA による Visual 回帰テスト

Windows の描画可能なデスクトップで、上記の手順でビルドした `dist/FacilityEscape.exe` を使います。PowerShell 7、.NET 10 SDK、[複数チェックポイントに対応した Gua QA CLI](https://github.com/gua-project/gua-qa/blob/d7fccb30233cd541102ed1053232bd6fcaa5be00/docs/cli.md) が必要です。通常のヘッドレス CI とは別に実行します。

```powershell
pwsh -File ./visual/run.ps1
# PATH にない場合は -Qa C:/path/to/Gua.QA.Cli.exe を追加
```

タイトル（title）→ 開始してしゃがむ（crouch）→ 中断メニュー（pause）を1280×800で比較します。HUD の経過時間を安定させるため、時間倍率を 0.001 にします。タイトルの背景ラベルと案内の重なりも現状の基準画像に含まれます。

[基準画像](visual/baselines) の SHA256 を照合し、専用のローカルキャッシュに登録します。実行ごとにセーブ領域を分け、Windows GL で全画素を比較します。実行中はゲーム画面にマウスを置いたり操作したりしないでください。フォントや GPU の違いでも差が出る場合があります。

結果は `artifacts/visual-qa/state/runs/<runId>/envelope.json` の `visualCheckpoints` と同じ実行の `visual/` に残ります。画像差分は後続の比較を続け、全体を失敗とします。意図した変更の場合のみ実画像と差分を確認し、対象 PNG と `visual/baselines/sha256.json` を一緒に更新してください。実行結果やローカル設定は Git に含めず、Cloud には送信しません。
