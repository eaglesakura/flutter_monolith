# flutter_monolith

このファイルのディレクトリが、`flutter_monolith` の参照で解決されるルートディレクトリである。

## 重要ファイル構成

```text
flutter_monolith/
├── README.md                 # プロジェクト概要（英語）
├── README.ja.md              # プロジェクト概要（日本語）
├── pubspec.yaml.template     # Dart workspace ルートの雛形（CI で pubspec.yaml へコピー）
├── analysis_options.yaml     # 共有静的解析設定
├── apm.yml                   # APM パッケージ定義（リポジトリルートが APM パッケージ）
├── .mise.toml                # Flutter / APM / Node.js / Python のツールピン
├── .cursor/
│   ├── environment.json      # Cloud Agent 環境定義
│   ├── Dockerfile            # Ubuntu 26.04 + mise
│   └── rules/                # 既存の Cursor rules（追跡対象）
├── scripts/mise/             # Cloud Agent の install / start / APM 導入
├── monolith/                 # コア CLI
├── monolith_define/          # 環境定数生成
├── monolith_install/         # シークレット・ファイル展開
├── monolith_localization/    # CSV からの l10n 生成
├── monolith_localization_runtime/ # 生成コードのランタイム
├── monolith_runner/          # 統合ランナー
├── monolith_xcodegen/        # iOS プロジェクト生成
└── .apm/skills/              # 配布かつ開発対象の SKILL 正本
```

## APM SKILL

リポジトリルートの `apm.yml`（`flutter-monolith` `0.1.0`）と `.apm/skills/` の 7 SKILL が、利用側へ配布する APM パッケージの正本である。

```text
.apm/skills/
├── flutter-use-monolith/                      # 全体ガイド
├── flutter-use-monolith-define/               # 環境定数
├── flutter-use-monolith-install/              # シークレット・ファイル展開
├── flutter-use-monolith-localization/         # CSV l10n 生成
├── flutter-use-monolith-localization-runtime/ # ランタイム API
├── flutter-use-monolith-runner/               # 統合ランナー
└── flutter-use-monolith-xcodegen/             # iOS プロジェクト生成
```

自身の SKILL を編集するときは、正本の `.apm/skills/` を直す。環境へ入るコピーは GitHub の `main` から取得する。

## Cloud Agent 環境

Cloud Agent は Ubuntu で `.cursor/Dockerfile` をビルドし、install で `scripts/mise/cloud-agent-install.sh` を実行する。boot ごとの `start` は `scripts/mise/cloud-agent-start.sh` で、user-scope の APM パッケージを `main` 最新へ更新する。

ツールの正本はルート `.mise.toml`。

- `flutter` `3.50.0` は CI と同じ版を維持する（Dart は Flutter 同梱）
- `apm` は `0.40.1`
- Markdown 検査用に Node.js `26.15.1` と `markdownlint-cli2` `0.25.0`
- SKILL 検証用に Python `3.14.11` と PyYAML `6.0.5`

`mise` で扱えない OS パッケージだけを Dockerfile の `apt` で入れる。

ルート `pubspec.yaml` は Git 管理外である。無い場合だけ `pubspec.yaml.template` から作成し、既存ファイルは上書きしない。

```bash
mise trust
mise install
cp pubspec.yaml.template pubspec.yaml
dart pub get
bash scripts/mise/cloud-agent-install.sh
```

## APM の導入と二重の役割

ルート `apm.yml` と `.apm/skills/` は、利用側へ配布する APM パッケージの正本であり、同時にこのリポジトリで開発する対象でもある。環境構築の `apm install` では、ルート `apm.yml` と `.apm/` を書き換えない。

`apm install <package>` をリポジトリルートで実行すると、解決結果がルート `apm.yml` へ書き込まれる。外部パッケージをルート `apm.yml` へ直接足してはいけない。利用側へ意図しない依存が伝播する。

環境用の導入は user-scope の `apm install -g --target cursor` で行う。書き込み先は `~/.apm/` であり、ルート `apm.yml` と `.apm/` は変更しない。

導入するパッケージはすべて `#main` である。

- `eaglesakura/flutter_monolith#main`
- `eaglesakura/agent-skills/packages/agent-creator#main`
- `eaglesakura/agent-skills/packages/agentic-workspace#main`
- `eaglesakura/agent-skills/packages/coding-xm3#main`
- `eaglesakura/agent-skills/packages/cursor-extensions#main`
- `eaglesakura/agent-skills/packages/github#main`
- `eaglesakura/agent-skills/packages/ohitorisama#main`
- `eaglesakura/agent-skills/packages/flutter#main`

APM 0.40.1 の user-scope では、SKILL は `~/.agents/skills/` へ展開される。

再実行:

```bash
bash scripts/mise/apm-install-env.sh
mise run monolith:apm:install:env
```

`apm` 0.30 以降は、credential を含む `url.*.insteadOf` があると GitHub 依存の取得を拒否する。Cloud Agent はその rewrite を git 設定へ書く。対象は `https` / `http` と `ssh` の双方である。`scripts/mise/apm-run.sh` が、`apm` プロセスにだけその rewrite を外した git 設定を渡す。手動でも `apm install` を直接叩かず、上記コマンドを使う。

導入後の `git status` で、ルート `apm.yml` と `.apm/` に差分が出てはいけない。`apm_modules/`、`apm.lock.yaml`、`.agents/`、`.cursor/` 配下の生成物はコミットしない。

## 検証

CI と同じ Flutter / Dart 検証は、ルート `pubspec.yaml` を雛形から作ったうえで各パッケージに対して実行する。

```bash
cp pubspec.yaml.template pubspec.yaml
cd monolith
dart pub get
dart analyze --fatal-infos --fatal-warnings
dart format --set-exit-if-changed ./lib/
dart format --set-exit-if-changed ./test/
flutter test ./test/
```

対象パッケージは `monolith`、`monolith_define`、`monolith_install`、`monolith_localization`、`monolith_localization_runtime`、`monolith_runner`、`monolith_xcodegen` である。

Markdown は既存の `.markdownlint.json` で検査する。

```bash
markdownlint-cli2 AGENTS.md
```
