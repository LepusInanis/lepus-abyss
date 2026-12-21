# Как получить APK на Android

Для **0.4.1** выберите codex/gameplay-quality-0.4.1 в branch.txt. В успешном запуске Android APK from branch скачайте lepus-0.4.1-android и распакуйте ZIP. Код версии 5, исходный сертификат, секреты не нужны. SHA-256 APK `92fc4eeb4621df4691bbbee972f01b6251c508ff1f959f364b48971cc1bfcd11`.

Откройте [GitHub Actions](https://github.com/LepusInanis/lepus-abyss/actions?query=branch%3Acodex%2Fandroid-artifacts+is%3Asuccess) в Chrome и войдите в GitHub. Если открывается приложение, вставьте ссылку в адресную строку Chrome. При необходимости выберите ⋮ → «Версия для ПК».

1. Для Living World откройте [проверенный запуск](https://github.com/LepusInanis/lepus-abyss/actions/runs/50800721832). Внизу страницы в **Artifacts** нажмите **lepus-0.4.0-android**. [Прямая ссылка на ZIP](https://github.com/LepusInanis/lepus-abyss/actions/runs/50800721832/artifacts/17436034400) действует до истечения срока хранения.
2. В приложении «Файлы» откройте «Загрузки» и распакуйте ZIP. Внутри находятся lepus-0.4.0.apk и SHA256SUMS. GitHub требует входа даже для артефактов публичного репозитория.
3. Экспортируйте важные миры, если версия игры это поддерживает. Откройте APK и выберите «Обновить». Разрешение установки из этого источника можно отключить сразу после установки. Если Android сообщает о конфликте пакета, сохраните установленную игру и её данные. Удаление приложения стирает локальные миры.

## Если архив истёк

Хранение ZIP ограничено 14 днями. Повторный запуск создаёт новую ссылку. Нужны права записи в репозиторий.

- Для исходной 0.4.0 используйте **Re-run jobs → Re-run all jobs** в проверенном запуске, пока GitHub предлагает повтор. Позже [измените число в restore-request.txt](https://github.com/LepusInanis/lepus-abyss/edit/codex/android-artifacts/.github/android/restore-request.txt) и нажмите **Commit changes** в текущую ветку codex/android-artifacts. Это запускает living-world.yml с закреплённым исходным коммитом 68bf445. Ключ и Secrets не нужны.
- Для выбора исходников [откройте branch.txt](https://github.com/LepusInanis/lepus-abyss/edit/codex/android-artifacts/.github/android/branch.txt). Укажите в первой строке имя ветки этого репозитория, например codex/gameplay-quality-0.4.1. Во второй строке увеличьте число. Нажмите **Commit changes → Commit directly to the codex/android-artifacts branch → Commit changes**. Откройте **Actions → Android APK from branch**. Дождитесь зелёной отметки. Обычные коммиты игры не запускают экспорт.
- Оба процесса поддерживают workflow_dispatch. GitHub показывает **Run workflow** после регистрации файла в ветке по умолчанию. В main этих файлов пока нет. Для работы без изменений main используйте описанный выше способ с файлом. Если кнопка доступна, выберите **Use workflow from → codex/android-artifacts**, в **Source branch** укажите ветку игры и нажмите **Run workflow**.

## Что проверяется

Стандартные GitHub-hosted ubuntu-24.04. Скачиваются Godot 4.7.2 и Android Build Tools 36 с проверкой контрольных сумм. Экспорт проходит без запуска полного набора тестов. Для 0.4.0 используется публичная подпись исходного пакета, с нормализацией порядка ресурсов, ID сцены и времени упаковки. Файл .github/android/0.4.0.signature.json содержит данные для воспроизведения только этой сборки. Проверка SHA-256 обязательна. Для изменённого кода с прежним version/code публикация несовпадающего файла прервётся.

- APK 0.4.0, 58 169 904 байта, SHA-256 `b6e4ea59801ba4bbda56adb26bedb1b8a8a096b539784962c0d87a58303dc552`.
- Единственный сертификат тестовых обновлений, SHA-256 `569b3c7f7749f5367d4bb557c1943280054cb7cf87d9c7445c37572ac5d5a410`.
- Пакет org.lepusinanis.abyss, код 4. Проверяются apksigner, zipalign и отсутствие разрешения INTERNET. Проверка на физическом Android остаётся отдельной задачей.

## Следующая версия с новым кодом

Сначала увеличьте version/code выше 5 и укажите новую version/name. Сохраняйте имя пакета и прежний профиль подписи. По умолчанию приватный ключ хранится локально. Сейчас секреты для новых версий не настроены этой сессией. Без них процесс не опубликует установочный APK обновления. Промежуточный intermediate-do-not-install предназначен только для передачи между заданиями, хранится один день.

Если владелец решит доверить **тестовый** ключ GitHub Actions, однократно выполните следующие действия. Для 0.4.0 и 0.4.1 пропустите этот раздел.

1. В Chrome включите «Версия для ПК». Откройте [Settings → Environments](https://github.com/LepusInanis/lepus-abyss/settings/environments). Создайте **New environment → android-updates → Configure environment** или выберите уже созданное окружение.
2. В **Deployment branches and tags → Selected branches and tags → Add deployment branch or tag rule** разрешите только **Branch → codex/android-artifacts**. В **Required reviewers** добавьте владельца, сохраните правила. Если владелец сам запускает процесс и один проверяет изменения, ему потребуется возможность одобрить свой запуск. Ограничьте запись в ветку доверенными участниками.
3. Только если есть защищённая копия исходного debug.keystore, добавьте через **Environment secrets → Add environment secret** два значения. ANDROID_DEBUG_KEYSTORE_B64 содержит Base64 старого файла одной строкой, ANDROID_KEYSTORE_PASSWORD содержит его пароль. Используется alias androiddebugkey с тем же паролем. Не используйте сайты конвертации, чат, логи или файлы репозитория. Base64 не шифрует ключ. Если копии на Android нет, оставьте поля пустыми. Не создавайте новый ключ для обновления.
4. Вместо буфера обмена предпочтительна загрузка прямо из доверенной среды с профилем Godot и авторизованным GitHub CLI с правом работы с Environment secrets. После настройки правил владелец может выполнить там следующие команды. Команда запроса пароля принимает значение скрыто.

   ```bash
   set -eo pipefail
   key="${XDG_DATA_HOME:-$HOME/.local/share}/godot/keystores/debug.keystore"
   test -s "$key"
   base64 -w0 "$key" | gh secret set ANDROID_DEBUG_KEYSTORE_B64 -R LepusInanis/lepus-abyss --env android-updates
   gh secret set ANDROID_KEYSTORE_PASSWORD -R LepusInanis/lepus-abyss --env android-updates
   ```

5. Выбирайте только проверенные исходники. Перед **Review deployments → android-updates → Approve and deploy** сверьте Game commit в Summary, код выбранной ветки и изменения workflow. Подпись выполняется на отдельной виртуальной машине, без запуска кода из выбранной ветки. Скачивайте только **lepus-update-android**. При неверном сертификате публикация прерывается. Для новых версий этот путь проверен локально на копии APK, проверка с секретами на GitHub ещё не проводилась.

Если ключ остаётся только в закрытом профиле, продолжайте локальную подпись по [инструкции](TESTING.md). Для доставки другой версии без Secrets потребуется подготовить её собственные открытые данные воспроизведения и сверить итоговый SHA-256.

- 0.4.2-dev · код 6 · codex/world-rework-0.4.2 @ 041644d. SHA-256 74e40328336620c4270a3b435d5e70455d88586ba4c6eabae9c6b993c5f271a4. Локально проверены подпись, выравнивание и точное воспроизведение. Проверить export и check-download в Actions. Финальный APK получит отдельный код версии после приёмки.
