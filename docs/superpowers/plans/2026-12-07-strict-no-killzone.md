# Строгий сетап без Killzone + история за 60 дней — план

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** строгий сетап выдаёт сигнал по трём условиям (без Killzone), проверка на истории идёт по последним 60 дням.

**Architecture:** правки в `smc_indicators/one_signal.dart` (`evalStrict`) и `main.dart` (глубина истории, загрузка свечей для истории, тексты). Исходники редактируются в распакованной копии `app.zip`, упаковываются `tool/pack.sh`, проверяются `tool/check.sh`.

**Tech Stack:** Flutter/Dart, flutter_test, Bybit v5 API.

**Spec:** `docs/superpowers/specs/2026-12-07-strict-no-killzone-design.md`

## Global Constraints
- Код приложения живёт только в `app.zip` (файлы в корне архива); править в распакованной копии, паковать `tool/pack.sh SRC_DIR`.
- Проверка: `tool/check.sh` — анализатор без ошибок, все тесты зелёные.
- Тексты для пользователя — по-русски, без жаргона; дефис « - » как в существующих текстах.
- `histDays = 60`; окно точки `histWindow = 900`; цель/стоп/остальные условия не меняются.
- Коммиты — в ветку `claude/brave-cannon-07sgx8`, без идентификаторов модели.

## Review Focus
1. Загрузка истории оборвалась по сети — карточка пишет, что не удалось, кнопка снова активна, прогресс не висит.
2. Пользователь сменил монету/ТФ, пока история грузилась, — результат старой монеты не показывается для новой.
3. Монета моложе 60 дней — история идёт по тому, что есть, без ошибок.
4. Старшие ТФ (4ч, Д, Н) — глубина маленькая, расчёт не падает (или честно «мало свечей»).
5. 5м: ~17 тыс. свечей — интерфейс отзывчив во время расчёта, прогресс виден.

---

### Task 1: Строгий сетап без Killzone

**Files:**
- Modify: `smc_indicators/one_signal.dart` (`evalStrict`), `main.dart` (`evalPoint` вызов, тексты настроек и справки)
- Test: `test/one_signal_test.dart`, `test/history_test.dart`

**Interfaces:**
- Produces: `OneSignal evalStrict({required List<Candle> cs, required Smc smc, required Confirm conf, required double rr})` — параметры `atUtc` и `sessionsApply` убраны; `checks.length == 3`.

- [ ] **Step 1: Failing tests (пока со старой сигнатурой)**
  - history_test: `strict setup is shown on the same scenario at night` — `evalPoint(upToBos, dailyUp(...), '5', 1.5, at: DateTime.utc(2025, 12, 2, 22)).strict.dir == 1`.
  - one_signal_test: `three conditions are enough` — `strict(smc: smcWith(hunts: [lowHunt(n - 5)]))`: `checks.length == 3`, `dir == 1`.
  - one_signal_test: `no signal note counts three conditions` — без hunts: `note` содержит `'из 3'`.
- [ ] **Step 2:** `tool/check.sh` → Expected: эти 3 теста FAIL.
- [ ] **Step 3:** `evalStrict` без Killzone и без параметров `atUtc`/`sessionsApply`; текст «Нужны все 3 условия - пока выполнено k из 3.»; удалить ставший ненужным импорт. Обновить вызов в `evalPoint`, хелпер `strict()` в тесте; удалить тесты про Азию, субботу и «ТФ выше 1ч»; заменить старый ночной тест новым. Тексты: описание режима в настройках, абзац СИГНАЛ в справке, комментарий в начале `one_signal.dart`.
- [ ] **Step 4:** `tool/check.sh` → Expected: всё зелёное.
- [ ] **Step 5:** Commit `Strict setup: three conditions, Killzone no longer required`.

### Task 2: История за 60 дней

**Files:**
- Modify: `main.dart` (`histDepth` → `histDepthFor`, `runHistory`, `runHist`, `SignalWatcher._one`, карточка истории)
- Test: `test/history_test.dart`

**Interfaces:**
- Consumes: `fetchKlines(sym, tf, {pages})` (уже есть).
- Produces: `const histDays = 60`; `int histDepthFor(String tf)` = `(histDays * 1440 / tfMin(tf)).ceil()`; `int histPagesFor(String tf)` = `((histDepthFor(tf) + histWindow) / 1000).ceil()`; `runHistory` начинает с `max(warmup + 80, n - histDepthFor(tf))`.

- [ ] **Step 1: Failing tests**
  - `history depth is 60 days of candles`: `histDepthFor('5') == 17280`, `('15') == 5760`, `('60') == 1440`; `histPagesFor('5') == 19`, `('15') == 7`, `('60') == 3`.
  - `history covers the last 60 days`: `synthCandles(20000)`, tf `'5'`, фейковый `eval` запоминает первый `at`; ожидание: первый `at` == `all[20000 - 17280].t + 300000`.
- [ ] **Step 2:** `tool/check.sh` → Expected: FAIL (нет `histDepthFor`).
- [ ] **Step 3:** Реализация:
  - `histDepthFor`/`histPagesFor`, `runHistory` по ним.
  - Экран `runHist`: свечи для истории — `fetchKlines(symbol, tf, pages: histPagesFor(tf))` в try/catch. Пока грузится — строка «Загружаю свечи за 60 дней...». При ошибке — `btRunning = false` и строка «Не удалось загрузить историю - проверьте связь и нажмите «Запустить».». Если за время загрузки сменились монета/ТФ — результат не показывать.
  - Наблюдатель: `pages: needHist ? histPagesFor(tf) : 1`.
  - Тексты карточки: «за последние 60 дней».
- [ ] **Step 4:** `tool/check.sh` → Expected: всё зелёное.
- [ ] **Step 5:** Проверки вне тестов:
  - Веб-сборка с моком на 19 страниц: «проверено точек» ≈ 5760, время расчёта записать.
  - Замер на реальных свечах Binance: строгий 5м совпадает со строкой «без Killzone» прошлого замера (BTC 47, ETH 62, SOL 58, XRP 53, DOGE 52, PEPE 48, WIF 26).
- [ ] **Step 6:** Commit `History: last 60 days, loaded separately from the chart`.
