# プレミアム商品の初回提出手順（iOS 1.0.9）

2026-12-26作成。Appleの公式手順
（[Submit an In-App Purchase](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-in-app-purchase)）と、
2026-09-18に1.0.5で商品を後付けできなかった時の経緯をもとにまとめた。

## いちばん大事なこと

**アプリの新バージョン・サブスクリプショングループ・月額・買い切りの4つを、同じ「提出物の下書き」に入れてから「審査へ提出」を押す。**
月額も買い切りも、その種類の1つ目の商品なので、アプリの新バージョンと一緒でないと審査に出せない。

| 入れるもの | 識別子 |
|---|---|
| iOSアプリ 1.0.9 | build 47 |
| サブスクリプショングループ | Premium |
| 月額 | `savepoint_ad_free_monthly` |
| 買い切り | `savepoint_ad_free_lifetime` |

## 1. 提出前の確認

- [ ] App Store Connectの「ビジネス」で、有料アプリ契約・銀行口座・納税フォームがすべて「有効」
- [ ] 2つの商品に、価格・配信地域・日本語の表示名と説明・審査用スクリーンショットが入っている（グループの日本語表示名も）
- [ ] RevenueCatの2商品に「Missing Metadata」などの警告が残っていない
  （defaultオファリングに月額と買い切りが入っていることは、12/26に確認済み）
- [ ] 説明文に、プレミアムの案内と利用規約・プライバシーポリシーのURLが入っている（`docs/store-listing.md`の差し替え案）
- [ ] 利用規約に有料プランの項目がある（12/26時点では無い）

## 2. ビルドを上げて、購入を試す

1. `env/prod.json`を指定して1.0.9 (47)をビルドし、App Store Connectへアップロードする
2. TestFlightで実機に入れ、設定 →「プレミアム」を開く（TestFlightでの購入に実際の請求は発生しない）
3. 次を確認する
   - [ ] 月額（「/ 月」付き）と買い切りの2つが、正しい価格で表示される
   - [ ] 購入すると、バナーと全画面広告が消え、特典が使える
   - [ ] アプリを終了して開き直しても、起動時の広告が出ない
   - [ ] アプリを入れ直して「購入を復元」で戻る
   - [ ] 未購入のアカウントで復元すると「復元できる購入が見つかりませんでした」と出る
   - [ ] 利用規約とプライバシーポリシーが開く
4. 購入画面のスクリーンショットを撮り、2つの商品の審査用スクリーンショットに使う

「現在購入可能なプランがありません」や「プランの取得に失敗しました」と出る場合は、提出せず、手順1の契約・商品情報・RevenueCatを見直す。

## 3. 4つを同じ下書きに入れる

画面の表記は変わることがある。

1. iOSアプリのバージョン1.0.9を作り、ビルド47を選ぶ。リリースノートと説明文を入れ、リリース方法は「手動」にする。**ここではまだ提出しない**
2. 「サブスクリプション」→ Premium → 月額を開き、「審査用に追加」を押す。含めるバージョンに1.0.9を選び、グループも追加する
3. 「アプリ内課金」→ 買い切りを開き、「審査用に追加」を押す。**手順2と同じ下書きを選ぶ**（新しい提出物を作らない）
4. サイドバーの「App Review」で下書きを開き、上の表の4つがそろっていることを確認する

## 4. 提出

- [ ] 4つそろっていて、エラーが出ていない
- [ ] 審査メモを入れた（下の文面）
- [ ] 「審査へ提出」を押す

1つでも足りない、またはボタンが押せない時は、**アプリだけ先に提出しない**。

審査メモの文面（テスト用アカウントは、App Store Connectの専用欄にだけ書く。このファイルは公開されるので書かない）:

```
This version introduces our first in-app purchases: an auto-renewable monthly subscription and a one-time lifetime purchase. Both unlock the same premium features (no ads, view counts, genre filters, unlimited favorites, and detailed statistics).
How to find them: sign in, open Settings > "プレミアム" (Premium), then tap "プレミアムプランについて見る".
"購入を復元" (Restore Purchases), Terms of Service, and Privacy Policy are at the bottom of the same screen.
```

## 5. 承認された後

1. アプリと2つの商品が、すべて承認されたことを確認する
2. 「このバージョンをリリース」を押す
3. 公開版で、購入画面に2つのプランが出ることを確認する
4. `notify-app-update`をdry_runで確認してから送る

アプリだけ承認されて商品が却下された時は、リリースせずに却下理由を先に確認する（リリースノートの1行目が事実と違ってしまうため）。
