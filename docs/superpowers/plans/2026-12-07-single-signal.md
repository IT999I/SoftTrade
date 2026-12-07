# Один сигнал, выбор свечи, новые монеты — план реализации

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Заменить все виды сигналов одним сигналом с двумя режимами (строгий сетап / фильтр по истории ≥ порога), добавить на график выбор свечи касанием (время, % изменения, размах) и 15 объёмных монет.

**Architecture:** Чистая логика сигнала — новый файл `smc_indicators/one_signal.dart` (режимы, строгий сетап, фильтр по истории, симуляция сделки). Информация о свече — новый файл `candle_info.dart` (поиск свечи по X, подписи, отрисовка плашки). `main.dart` собирает точку анализа (умный + строгий сигнал по одному окну свечей), прогоняет историю для обоих режимов и показывает одну карточку «Сигнал».

**Tech Stack:** Flutter (Dart), пакеты http, web_socket_channel, shared_preferences, flutter_local_notifications; тесты — flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-07-single-signal-design.md`

## Global Constraints

- Исходники живут в `app.zip` (файлы в корне архива: `main.dart`, `core.dart`, `smc/…`, `smc_indicators/…`); workflow распаковывает его в `lib/`. После каждой задачи `app.zip` пересобирается из рабочей копии с той же структурой.
- Рабочая копия: Flutter-проект `crypto_signals` в `/tmp/claude-0/s/521662067531/scratchpad/work` (`lib/` = содержимое `app.zip`). Тесты — в репозитории в `test/`, импорт `package:crypto_signals/...`. Проверка: `tool/check.sh` (распаковать `app.zip` в проект, `flutter analyze`, `flutter test`).
- Все тексты интерфейса — по-русски. Нигде не обещать точность: «прошлые результаты не гарантируют будущих».
- Порог фильтра: 80 / 85 / 90 %, по умолчанию 90. Минимум 10 решённых сделок (цель или стоп; «без исхода» не считаются).
- Строгий сетап: снятие ликвидности за последние 12 закрытых свечей; bos не раньше свечи снятия (Confirm сам ограничивает возраст 8 свечами); тренд дня = направлению; Killzone = Лондон или Нью-Йорк (`SessId.london`, `SessId.ny`) и не выходной по UTC+3; на ТФ > 60 мин условие Killzone не проверяется. Стоп = экстремум свечи снятия ∓ 0.1 ATR; риск > 3.5 ATR → нет сигнала; риск < 0.3 ATR → риск = 0.3 ATR.
- История: последние до 1500 свечей, каждая точка — по окну из последних 900 свечей; живой сигнал — по тому же окну.
- Версия `v5.0`.

## Review Focus

- Фильтр, пока история не посчиталась или монета новая (мало свечей), — сигнала нет и написано почему, без падения.
- Касание в области цен справа (x > ширины свечей) или левее первой свечи — выбирается крайняя видимая свеча / ничего, без падения.
- Смена монеты или ТФ при выбранной свече — выбор сбрасывается; выбранная свеча ушла за экран — плашка не рисуется.
- Старые сохранённые настройки прошлой версии (`watch_min_grade`) — загружаются, режим по умолчанию «строгий», порог 90.
- Монета из списка отсутствует среди тикеров Bybit — не показывается в выборе (если тикеры загрузились); если тикеры не загрузились — показывается весь список.

---

### Task 1: Тестовый стенд

**Files:**
- Create: `tool/check.sh`
- Create: `test/smoke_test.dart`

- [ ] **Step 1:** `tool/check.sh [WORK_DIR]` — если нет проекта, `flutter create --platforms=android --org com.example --project-name crypto_signals "$W"` и `flutter pub add http web_socket_channel shared_preferences flutter_local_notifications:^19.0.0`; затем `rm -rf "$W/lib" "$W/test"`, распаковать `app.zip` в `$W/lib`, скопировать `test/` репозитория в `$W/test`, `flutter analyze lib test` (падение только на `error •`), `flutter test`.
- [ ] **Step 2:** `test/smoke_test.dart`: `computeInd` на 300 синтетических свечах возвращает списки длины 300.
- [ ] **Step 3:** Запустить `tool/check.sh` — PASS (если analyze находит ошибки в исходном коде — это база, записать).
- [ ] **Step 4:** Commit `tool/check.sh test/smoke_test.dart`.

### Task 2: Логика одного сигнала (`smc_indicators/one_signal.dart`)

**Files:**
- Create: `lib/smc_indicators/one_signal.dart` (в `app.zip`)
- Test: `test/one_signal_test.dart`

**Interfaces — Produces:**
```dart
enum SignalMode { strict, filter }
String modeName(SignalMode m); // 'Строгий сетап' / 'Фильтр по истории'
class SignalCheck { final String text; final bool ok; const SignalCheck(this.text, this.ok); }
class OneSignal {
  final SignalMode mode; final int dir, lean; // dir 1/-1/0
  final double entry, stop, tp; final double? tpLiq;
  final List<SignalCheck> checks; final String note;
  static OneSignal none(SignalMode m, [String note = '']);
}
class SmartStats { int n = 0, wins = 0, losses = 0, timeouts = 0; double sumR = 0; } // перенесён из main.dart
OneSignal evalStrict({required List<Candle> cs, required Smc smc, required Confirm conf,
    required DateTime atUtc, required bool sessionsApply, required double rr});
OneSignal fromSmart(SmartSignal s, {required int? wins, required int? losses,
    required int threshold, int minTrades = 10});
class TradeResult { final int outcome; final double r; } // 1 цель, -1 стоп, 0 без исхода
TradeResult simulateTrade(List<Candle> all, int i, int dir, double entry, double stop, double tp, double rr, {int maxBars = 48});
```

- [ ] **Step 1: тесты** (`Smc` и `Confirm` собираются вручную, свечи синтетические, n = 100):
  - `strict long: all 4 ok` — hunt `Hunt(n-5, -1, 100, 99, false, 'EQL')`, `conf = Confirm(1, 2, 0, 1)`, `dBias = 1`, `atr = 1`, `atUtc` = вторник 10:00 UTC+3 (Лондон), цена 101 → `dir == 1`, `stop == closeTo(98.9)`, `tp == closeTo(101 + 2.1*1.5)`, все 4 `checks.ok`.
  - `strict: no hunt → dir 0, checks[0].ok false`.
  - `strict: bos before hunt → dir 0` (`Confirm(1, 8, …)`, hunt на n-3).
  - `strict: against daily trend → dir 0`.
  - `strict: Asia session or Saturday → dir 0`; `sessionsApply: false` → check 4 ok.
  - `strict: risk > 3.5 ATR → dir 0, note mentions 3.5 ATR`.
  - `strict short mirrors long` (hunt high, bos -1, dBias -1).
  - `fromSmart: wins null → dir 0, note 'Проверяю историю'`; `9 decided → dir 0 (мало данных)`; `9/10 at 90 → dir == s.dir`; `8/10 at 90 → dir 0`; `grade 1 → dir 0`.
  - `simulateTrade`: long, следующая свеча касается цели → outcome 1, r == rr; свеча касается и стопа, и цели → outcome -1; ни того ни другого за 48 свечей → outcome 0, r в [-1, rr].
- [ ] **Step 2:** `tool/check.sh` — FAIL (нет файла).
- [ ] **Step 3:** Реализовать. Тексты проверок строгого сетапа: «Снятие ликвидности снизу/сверху (Stop Hunt) за последние 12 свечей», «Слом структуры вверх/вниз (bos) после снятия», «Тренд дня вверх/вниз», «Killzone Лондон или Нью-Йорк, не выходной» (или «Killzone не учитывается на ТФ выше 1ч»). `lean` без охоты = `smc.dBias`. `tpLiq` — ближайшая `bsl` выше `price + risk` (long) / `ssl` ниже `price − risk` (short). Фильтр: проверки «Сильный умный сигнал», «История: X% из N сделок (нужно ≥T%, минимум 10)»; уровни берутся из `SmartSignal`. `simulateTrade` — логика из текущего `smartBacktest` (стоп приоритетнее при обоих касаниях; без исхода r = clamp((close−entry)·dir/risk, −1, rr)).
- [ ] **Step 4:** `tool/check.sh` — PASS.
- [ ] **Step 5:** Пересобрать `app.zip`, commit.

### Task 3: Точка анализа, история обоих режимов, живой сигнал и уведомления

**Files:**
- Modify: `lib/main.dart` (smartFor 430-458, SmartStats/SmartBt/smartBacktest 460-532, SignalWatcher 535-651, `analyze`/`backtest`/`Stats` 271-405)
- Modify: `lib/signal_notifier.dart` (`WatchSettings`)
- Modify: `lib/smc_indicators/smc_buysell.dart` (`BsLayer`)
- Test: `test/history_test.dart`

**Interfaces — Consumes:** Task 2. **Produces:**
```dart
class SignalPoint { final SmartSignal smart; final OneSignal strict; }
const histWindow = 900, histDepth = 1500;
SignalPoint evalPoint(List<Candle> all, List<Candle> dCs, String tf, double rr, {DateTime? at}); // all — вкл. формирующуюся свечу, берёт окно histWindow
class SignalHist { final Map<SignalMode, SmartStats> stats; final Map<SignalMode, List<SmartMark>> marks;
  final int evals; final String symbol, tf; final double rr; }
Future<SignalHist> runHistory(List<Candle> all, List<Candle> dCs, String tf, String sym, double rr, void Function(double) progress);
OneSignal pickSignal(SignalPoint p, SignalMode mode, SignalHist? h, int threshold); // filter: wins/losses из h.stats[filter], null если h == null
// WatchSettings: + SignalMode mode = strict; int threshold = 90 (ключи 'watch_mode', 'watch_threshold'); minGrade удалить
// BsLayer({marks, dir, lean, label, liveT})
```
- [ ] **Step 1: тесты:** `evalPoint` на 150 свечах → `smart.dir == 0 && strict.dir == 0` без исключения; `runHistory` на 1200 синтетических свечах (синусоида + шум, фиксированный seed) завершается, `stats` содержит оба режима, `n == marks.length`, в фильтре считаются только сигналы `grade == 2`; `pickSignal(filter, h: null)` → `dir 0`; `WatchSettings.load()` при `SharedPreferences.setMockInitialValues({'watch_min_grade': 1})` → `mode == strict`, `threshold == 90`.
- [ ] **Step 2:** FAIL.
- [ ] **Step 3:** Реализовать. `evalPoint` = нынешний `smartFor` + `evalStrict` с теми же `sm`/`Confirm`/`at`; `sessionsApply = tfMin(tf) <= 60`. `loose` убрать везде (всегда строго). `runHistory`: `startI = max(warmup + 80, n − histDepth)`, шаг 3, у каждого режима свой `skipUntil = i + 8`, вход/стоп/цель из сигнала, `simulateTrade`. Отметки `SmartMark(t, dir, 2, outcome, modeName)`. Удалить `analyze`, `backtest`, `Stats`; `an` в экране — `analyzeLite` по закрытым свечам. Наблюдатель: `limit=1000`, `pickSignal` по `cfg.mode`/`cfg.threshold`, заголовок уведомления `'$name · LONG/SHORT · ТФ'`, текст: режим, вход/стоп/цель, процент истории; повтор — при смене направления или через 6 ч.
- [ ] **Step 4:** PASS. Замерить время `runHistory` на 3000 свечах (в тесте с `print`) — если > 5 с на этой машине, оставить шаг 3 и уменьшить `histDepth` до 1200; записать замер в коммит.
- [ ] **Step 5:** Пересобрать `app.zip`, commit.

### Task 4: Экран — одна карточка «Сигнал», настройки, график-слой

**Files:**
- Modify: `lib/main.dart` (карточки 1345-1722, 1877-1942, 2040-2066; `showSettings` 1263-1304; `showWatchSheet` 1078-1083; `build` 2255-2492; `showHelp`)
- Modify: `lib/smc_indicators/smc_buysell.dart` (бейдж)

- [ ] **Step 1:** Удалить `forecastCard`, старый `signalCard`, `buySellCard`, `smartCard`, старый `historyCard`, `smartShown`, `smartData`. Добавить `Widget signalCard(OneSignal s, double price)`: заголовок «Сигнал», подзаголовок `modeName`, пилюля LONG / SHORT / ЖДАТЬ, чек-лист ✓/✗, строка истории этого режима («По истории ${shortName} ${tfName}: успех X% (W из N решённых)» или «считаю…»), `note`, уровни ВХОД/СТОП/ЦЕЛЬ только при `dir != 0`, в режиме фильтра — до 3 факторов в пользу направления. `Widget historyCard()` — статистика обоих режимов, кнопка «Обновить». Порядок списка: signalCard, historyCard, waveCard, sessionCard, patternCard, smcCard, marketCard, дисклеймер.
- [ ] **Step 2:** Настройки: «Режим сигнала» (две кнопки), «Порог точности по истории» 80/85/90 (только в режиме фильтра), «Цель» как было. Сохранение — `SignalWatcher.cfg.save()` и `SignalWatcher.restart()`. В листе уведомлений убрать выбор «сильные/умеренные», добавить строку «Режим: …» .
- [ ] **Step 3:** График: стоп/цель рисуются по выбранному сигналу (`dir != 0`); `BsLayer` — отметки выбранного режима, бейдж: BUY/SELL/ЖДАТЬ + `label` (имя режима). Справка: абзац про два режима и касание свечи. `appVersion = 'v5.0'`.
- [ ] **Step 4:** `tool/check.sh` — PASS (analyze без ошибок, тесты зелёные).
- [ ] **Step 5:** Пересобрать `app.zip`, commit.

### Task 5: Выбор свечи касанием (`candle_info.dart`)

**Files:**
- Create: `lib/candle_info.dart`
- Modify: `lib/main.dart` (жесты 2392-2425, `ChartPainter` 2605-2812, `start()` — сброс выбора)
- Test: `test/candle_info_test.dart`

**Interfaces — Produces:**
```dart
const chartRightPad = 58.0; // то же значение, что rightPad в ChartPainter
int? candleIndexAt(double x, double width, int len, int visible, int offset);
double candleChangePct(Candle c); // (c − o) / o · 100
double candleRangePct(Candle c);  // (h − l) / l · 100
String candleTimeLabel(int t, String tf); // локальное время: '07.12 14:35'; 'D' → '07.12.2026'; 'W' → 'неделя с 07.12.2026'; 'M' → 'декабрь 2026'
void paintCandleInfo(Canvas canvas, {required Size size, required Candle c, required double x, required double Function(double) y,
    required double cw, required String tf, String? signalLine});
```
- [ ] **Step 1: тесты:** `candleIndexAt` при len 100, visible 70, offset 0, width 758 (cw 700, w 10): x 5 → 30, x 695 → 99, x 740 (зона цен) → 99, x −1 → null, len 0 → null; offset 10: x 5 → 20; len 30 < visible: x 5 → 0. `candleChangePct(Candle(0,100,110,95,105,1)) == 5`, `candleRangePct == closeTo(15.789, 1e-3)`. `candleTimeLabel` для 'D', 'W', 'M' и '5' (локальное время через `DateTime.fromMillisecondsSinceEpoch(t)`).
- [ ] **Step 2:** FAIL.
- [ ] **Step 3:** Реализовать. Состояние `int? selT`; `onTapUp` → индекс → `selT = all[idx].t` (та же свеча → `null`); `onLongPressStart/MoveUpdate` → `selT` без снятия. `start()` обнуляет `selT`. `ChartPainter(selT:, tf:)`: если свеча видна — вертикальная пунктирная линия, метка цены закрытия справа, плашка сверху слева (x = 52, чтобы не закрыть кнопку полноэкранного режима): время, «Изменение +1.23%» (зелёным/красным), «Размах 2.10%», строка сигнала, если на свече есть отметка выбранного режима («Сигнал LONG: цель / стоп / без исхода»). Справка: «Коснитесь свечи — время и % изменения; зажмите и ведите пальцем».
- [ ] **Step 4:** PASS.
- [ ] **Step 5:** Пересобрать `app.zip`, commit.

### Task 6: Монеты и финальная проверка

**Files:**
- Modify: `lib/main.dart` (`coins` 33-64, `about` 66-97, `CoinPicker.build` 2537-2601)

- [ ] **Step 1:** Добавить в `coins`: 1000PEPEUSDT Pepe, WIFUSDT dogwifhat, ENAUSDT Ethena, HYPEUSDT Hyperliquid, WLDUSDT Worldcoin, SEIUSDT Sei, ONDOUSDT Ondo, TIAUSDT Celestia, FETUSDT Artificial Superintelligence Alliance, RENDERUSDT Render, 1000BONKUSDT Bonk, TRUMPUSDT Official Trump, FARTCOINUSDT Fartcoin, VIRTUALUSDT Virtuals Protocol, JUPUSDT Jupiter; по одному предложению в `about` (ключи — `shortName`: PEPE, BONK…; для 1000PEPE/1000BONK как у SHIB — «торгуется как 1000…»).
- [ ] **Step 2:** `CoinPicker`: если тикеры загрузились и не пусты — показывать только символы, которые есть в тикерах.
- [ ] **Step 3:** Тест: `coins` без дублей, все символы оканчиваются на `USDT`, у каждого `shortName` есть описание в `about`.
- [ ] **Step 4:** `tool/check.sh` — PASS; распаковать `app.zip` начисто в новый проект и повторить (проверка, что архив самодостаточен).
- [ ] **Step 5:** Commit, push; запустить workflow `Build APK` на ветке (`workflow_dispatch`) и дождаться сборки APK.
