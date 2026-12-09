# Daily Expense (Flutter, Android)

Tracks expenses and income from:
- **Bank SMS** – Inbox › Scan SMS (and a quick re-scan every time the app opens)
- **Card / bank app notifications** – live, once notification access is allowed
- **Manual entry** – + button
- **Voice** – mic button; Malayalam (ml-IN) or English, with Malayalam detection
- **Lending** – money you lent or borrowed: per-person balances, due dates, overdue alerts, part repayments, copy-a-reminder

Reports: income vs expense **difference** (month by month, 6-month chart) and **most expenses** by category with a month filter.

## Get the APK

### Option A – GitHub (no setup on your PC)
1. Create a GitHub repo and push this folder to `main`.
2. Open the repo's **Actions** tab › *Build APK* › latest run.
3. Download **daily-expense-apk** under *Artifacts*, unzip, install `app-release.apk`.

### Option B – your PC (Flutter installed)
```bash
flutter create --org com.dailyexpense --project-name daily_expense --platforms android .
rm -rf test
python3 tool/patch_android.py
flutter pub get
flutter build apk --release
# APK: build/app/outputs/flutter-apk/app-release.apk
```

## First run on the phone
- **SMS / notification access greyed out?** Android 13+ blocks these for sideloaded apps:
  Settings › Apps › Daily Expense › ⋮ › *Allow restricted settings*, then try again.
- **Malayalam voice:** Google app › Settings › Voice › Languages › add മലയാളം (offline download recommended).
- Currency, decimals and daily budget: tune icon on Home (default OMR, 3 decimals).

Data is stored only on the phone (shared_preferences).
