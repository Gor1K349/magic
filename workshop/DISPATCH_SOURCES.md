# Ещё два конкретных обработчика — без записи навыков

Первый data-path отчёт дал ToolController/MovementController/FXController,
BuilderFX и схемы, но полного Character/Line/Req/Branch в трёх адресных
снимках не было. ToolController и MovementController непосредственно
ссылаются на HandicapController; он уже присутствует в инвентаризации,
но его исходник не входил в первый отбор. DebugController тоже присутствует;
его нужно проверить на регистрацию пользовательских редакторских событий.
Наличие обработчика CustomService в этих двух модулях заранее не утверждается.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Gor1K349/magic/main/workshop/dispatch_sources.luau"))()
```

Нажми «Прочитать и сохранить» и пришли `zero_jjs_dispatch_sources_....json`.
Повторять LOAD, использовать навыки или ждать прекращения ауры не нужно.
Старую запись сначала останови/сохрани. Этот инструмент только декомпилирует
два точных ModuleScript, ничего не require-ит, не перехватывает и не вызывает
игровых функций. Большие исходники не обрезаются. Повтор сохранения после
ошибки диска не выполняет повторную декомпиляцию.

`lua tests/workshop-dispatch.test.lua workshop/dispatch_sources.luau`
проверяет отбор, полный текст, повтор записи и сохранность данных в модели.
